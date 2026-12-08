#!/usr/bin/env bash
# Doctor: report the health of StartKit itself, a module or a profile.
#
# Every check is reported as [OK], [WARN] or [FAIL].
# Exit status: 1 if any check failed, otherwise 0 (warnings do not fail).
#
# MODULE_NAME / PROFILE_NAME are set by module_load / profile_load.
# shellcheck disable=SC2153

DOCTOR_OK_COUNT=0
DOCTOR_WARN_COUNT=0
DOCTOR_FAIL_COUNT=0

doctor_reset_counts() {
  DOCTOR_OK_COUNT=0
  DOCTOR_WARN_COUNT=0
  DOCTOR_FAIL_COUNT=0
}

doctor_ok() { log_ok "$*"; DOCTOR_OK_COUNT=$((DOCTOR_OK_COUNT + 1)); }
doctor_warn() { log_warn "$*"; DOCTOR_WARN_COUNT=$((DOCTOR_WARN_COUNT + 1)); }
doctor_fail() { log_error "$*"; DOCTOR_FAIL_COUNT=$((DOCTOR_FAIL_COUNT + 1)); }

doctor_exit_status() {
  [[ "$DOCTOR_FAIL_COUNT" -eq 0 ]]
}

doctor_core() {
  doctor_reset_counts

  doctor_ok "start-kit version: $(read_version)"

  if [[ "${START_KIT_PLATFORM}" == "unknown" ]]; then
    doctor_warn "platform: unknown (supported: macos, windows)"
  else
    doctor_ok "platform: ${START_KIT_PLATFORM}"
  fi

  local pm_label="${START_KIT_PM}"
  [[ "${START_KIT_PM_SOURCE}" == "env" ]] && pm_label="${START_KIT_PM} (from START_KIT_PM)"
  if [[ -z "${START_KIT_PM}" ]]; then
    doctor_warn "package manager not selected"
  elif package_manager_supported; then
    doctor_ok "package manager: ${pm_label}"
  else
    doctor_fail "$(pm_unsupported_message)"
  fi

  if pm_check_ready; then
    doctor_ok "package manager command available"
  else
    doctor_warn "package manager command not available"
  fi

  doctor_exit_status
}

# Diagnose one module and add the result to the counters.
doctor_check_module() {
  local module_name="$1"
  module_load "$module_name"

  if ! module_supports_current_platform; then
    doctor_warn "${MODULE_NAME} skipped: not supported on platform '${START_KIT_PLATFORM}'"
    return 0
  fi

  local rc=0
  run_module_doctor || rc=$?
  case "$rc" in
    0) DOCTOR_OK_COUNT=$((DOCTOR_OK_COUNT + 1)) ;;
    2) DOCTOR_WARN_COUNT=$((DOCTOR_WARN_COUNT + 1)) ;;
    *) DOCTOR_FAIL_COUNT=$((DOCTOR_FAIL_COUNT + 1)) ;;
  esac
  return 0
}

doctor_module() {
  local module_name="$1"
  doctor_reset_counts
  doctor_check_module "$module_name"
  doctor_exit_status
}

doctor_profile() {
  local profile_name="$1"
  local module_name

  doctor_reset_counts
  profile_load "$profile_name"
  log_info "Doctor profile: ${PROFILE_NAME}"

  for module_name in ${PROFILE_MODULES[@]+"${PROFILE_MODULES[@]}"}; do
    doctor_check_module "$module_name"
  done

  if [[ ${#OPTIONAL_MODULES[@]} -gt 0 ]]; then
    log_info "Optional modules (not checked): ${OPTIONAL_MODULES[*]}"
  fi

  log_info "doctor summary: ${DOCTOR_OK_COUNT} ok, ${DOCTOR_WARN_COUNT} warn, ${DOCTOR_FAIL_COUNT} fail"
  doctor_exit_status
}
