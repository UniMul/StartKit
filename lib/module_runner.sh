#!/usr/bin/env bash

# Modules are loaded into one shared global context (MODULE_* variables and the
# check/plan/install/post_install/doctor functions). Loading any other module,
# including a dependency, replaces that context. Code that loads dependencies
# must therefore copy what it needs first and reload its own module afterwards.
#
# Arrays are expanded with the ${arr[@]+"${arr[@]}"} form so that empty or unset
# arrays work under `set -u` on bash 3.2 (the macOS default).

# Modules currently being resolved, outermost first. Used to detect cycles.
START_KIT_DEPENDENCY_STACK=()

module_reset_context() {
  unset MODULE_NAME MODULE_DESCRIPTION MODULE_SUPPORTS_VERSION
  unset MODULE_DEPENDS MODULE_MANUAL_DOCS MODULE_SUPPORTED_PLATFORMS
  unset MODULE_PACKAGE_BREW MODULE_PACKAGE_WINGET MODULE_PACKAGE_SCOOP
  unset -f check plan install post_install doctor 2>/dev/null || true
  START_KIT_MODULE_DIR=""
}

# Print MODULE_MANUAL_DOCS of the loaded module (paths relative to the module).
module_print_manual_docs() {
  local doc path
  for doc in ${MODULE_MANUAL_DOCS[@]+"${MODULE_MANUAL_DOCS[@]}"}; do
    path="${START_KIT_MODULE_DIR}/${doc}"
    if [[ -f "$path" ]]; then
      log_info "Manual steps for ${MODULE_NAME}: ${path}"
    else
      log_warn "Manual steps for ${MODULE_NAME} not found: ${path}"
    fi
  done
  return 0
}

module_load() {
  local module_name="$1"
  local module_path
  require_valid_name module "$module_name"
  module_path="$(resolve_module "$module_name")" || fail "module not found: ${module_name}"

  module_reset_context
  START_KIT_MODULE_DIR="$(dirname "$module_path")"

  # shellcheck disable=SC1090
  source "$module_path"

  MODULE_NAME="${MODULE_NAME:-$module_name}"
  MODULE_DESCRIPTION="${MODULE_DESCRIPTION:-}"
  MODULE_SUPPORTS_VERSION="${MODULE_SUPPORTS_VERSION:-false}"

  declare -f check >/dev/null || fail "module '${module_name}' is missing check()"
  declare -f plan >/dev/null || fail "module '${module_name}' is missing plan()"
  declare -f install >/dev/null || fail "module '${module_name}' is missing install()"
  declare -f post_install >/dev/null || fail "module '${module_name}' is missing post_install()"
  declare -f doctor >/dev/null || fail "module '${module_name}' is missing doctor()"
}

# Load <module> and copy its dependencies into the global DEPENDENCY_LIST array.
# Callers copy DEPENDENCY_LIST into a local array before loading anything else.
read_module_depends() {
  local module_name="$1"
  local dep
  module_load "$module_name"
  DEPENDENCY_LIST=()
  for dep in ${MODULE_DEPENDS[@]+"${MODULE_DEPENDS[@]}"}; do
    DEPENDENCY_LIST+=("$dep")
  done
}

module_supports_current_platform() {
  local platforms=()
  local platform
  for platform in ${MODULE_SUPPORTED_PLATFORMS[@]+"${MODULE_SUPPORTED_PLATFORMS[@]}"}; do
    platforms+=("$platform")
  done
  [[ ${#platforms[@]} -eq 0 ]] && return 0
  ensure_supported_platform "${platforms[@]}"
}

module_is_installed() {
  local module_name="$1"
  module_load "$module_name"
  check
}

dependency_stack_push() {
  START_KIT_DEPENDENCY_STACK+=("$1")
}

dependency_stack_pop() {
  local size=${#START_KIT_DEPENDENCY_STACK[@]}
  if [[ "$size" -gt 0 ]]; then
    unset "START_KIT_DEPENDENCY_STACK[$((size - 1))]"
  fi
}

# Fail if <module> is already being resolved further up the chain.
dependency_guard_cycle() {
  local module_name="$1"
  local item path=""

  array_contains "$module_name" ${START_KIT_DEPENDENCY_STACK[@]+"${START_KIT_DEPENDENCY_STACK[@]}"} || return 0

  for item in ${START_KIT_DEPENDENCY_STACK[@]+"${START_KIT_DEPENDENCY_STACK[@]}"}; do
    path="${path}${item} -> "
  done
  fail "circular dependency detected: ${path}${module_name}"
}

# Append the missing (not yet installed) transitive dependencies of <module> to
# the array named <out_name>, in discovery order. Fails on circular dependencies.
collect_missing_dependencies() {
  local module_name="$1"
  local out_name="$2"
  local deps=()
  local dep

  dependency_guard_cycle "$module_name"
  read_module_depends "$module_name"
  deps=(${DEPENDENCY_LIST[@]+"${DEPENDENCY_LIST[@]}"})
  [[ ${#deps[@]} -eq 0 ]] && return 0

  dependency_stack_push "$module_name"
  for dep in "${deps[@]}"; do
    dependency_guard_cycle "$dep"
    if eval 'array_contains "$dep" ${'"$out_name"'[@]+"${'"$out_name"'[@]}"}'; then
      continue
    fi
    if ! module_is_installed "$dep"; then
      eval "${out_name}+=(\"\$dep\")"
    fi
    collect_missing_dependencies "$dep" "$out_name"
  done
  dependency_stack_pop
}

confirm_dependency_install() {
  local missing=("$@")

  [[ ${#missing[@]} -eq 0 ]] && return 0

  printf 'The following dependencies will be installed:\n'
  printf ' - %s\n' "${missing[@]}"
  printf 'Proceed? [y/N]: '
  local answer=""
  read -r answer || true
  [[ "$answer" == "y" || "$answer" == "Y" ]]
}

# print_dependency_status <display name> <dep>...
# Loads each dependency, so the caller's context is replaced.
print_dependency_status() {
  local display_name="$1"
  shift
  local dep

  [[ $# -eq 0 ]] && return 0

  log_info "Dependencies for ${display_name}:"
  for dep in "$@"; do
    if module_is_installed "$dep"; then
      printf "  [OK] %s\n" "$dep"
    else
      printf "  [MISSING] %s\n" "$dep"
    fi
  done
}

run_module_install() {
  local module_name="$1"
  local requested_version="${2:-}"
  local installed_ref_name="$3"
  local assume_yes="${4:-false}"
  local dry_run="${5:-false}"

  if eval 'array_contains "$module_name" ${'"$installed_ref_name"'[@]+"${'"$installed_ref_name"'[@]}"}'; then
    return 0
  fi

  dependency_guard_cycle "$module_name"

  # Load this module first: its own platform restriction applies before any
  # dependency is touched.
  local deps=()
  read_module_depends "$module_name"
  deps=(${DEPENDENCY_LIST[@]+"${DEPENDENCY_LIST[@]}"})
  local display_name="$MODULE_NAME"

  if ! module_supports_current_platform; then
    log_error "module '${display_name}' does not support platform '${START_KIT_PLATFORM}'"
    return 1
  fi

  if [[ -n "$requested_version" && "${MODULE_SUPPORTS_VERSION}" != "true" ]]; then
    fail "module '${display_name}' does not support --version"
  fi

  local missing_deps=()
  collect_missing_dependencies "$module_name" missing_deps

  if [[ "$dry_run" == "true" ]]; then
    log_info "Dry-run: module ${module_name}"
    if [[ ${#missing_deps[@]} -gt 0 ]]; then
      log_info "Missing dependencies:"
      printf '  - %s\n' "${missing_deps[@]}"
    fi
    module_load "$module_name"
    plan
    module_print_manual_docs
    return 0
  fi

  if [[ ${#missing_deps[@]} -gt 0 && "$assume_yes" != "true" ]]; then
    confirm_dependency_install "${missing_deps[@]}" || fail "installation cancelled"
    # The full transitive list was confirmed; do not ask again for nested deps.
    assume_yes="true"
  fi

  local dep
  if [[ ${#deps[@]} -gt 0 ]]; then
    dependency_stack_push "$module_name"
    for dep in "${deps[@]}"; do
      run_module_install "$dep" "" "$installed_ref_name" "$assume_yes" "$dry_run"
    done
    dependency_stack_pop
    print_dependency_status "$display_name" "${deps[@]}"
  fi

  # Dependencies replaced the shared context: reload this module.
  module_load "$module_name"

  export START_KIT_VERSION="$requested_version"

  if check; then
    log_ok "${MODULE_NAME} already installed"
  else
    plan
    install
    post_install
    module_print_manual_docs
  fi

  local rc=0
  run_module_doctor || rc=$?
  if [[ "$rc" -ne 0 && "$rc" -ne 2 ]]; then
    return 1
  fi

  eval "${installed_ref_name}+=(\"\$module_name\")"
}

# Run doctor() of the currently loaded module and report the result.
# Returns 0 (OK), 2 (WARN) or 1 (FAIL; any other doctor() status).
run_module_doctor() {
  local rc=0
  doctor || rc=$?
  case "$rc" in
    0)
      log_ok "${MODULE_NAME} doctor passed"
      return 0
      ;;
    2)
      log_warn "${MODULE_NAME} doctor returned WARN"
      return 2
      ;;
    *)
      log_error "${MODULE_NAME} doctor returned FAIL"
      return 1
      ;;
  esac
}
