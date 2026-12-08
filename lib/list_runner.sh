#!/usr/bin/env bash
# List the names that `install` can resolve: core, custom/ and every root
# registered in custom/paths.txt.

list_module_dirs() {
  local root
  printf '%s\n' "${START_KIT_ROOT}/modules" "${START_KIT_ROOT}/custom/modules"
  while IFS= read -r root; do
    printf '%s\n' "${START_KIT_ROOT}/custom/${root}/modules"
  done < <(read_custom_roots)
}

list_profile_dirs() {
  local root
  printf '%s\n' "${START_KIT_ROOT}/profiles" "${START_KIT_ROOT}/custom/profiles"
  while IFS= read -r root; do
    printf '%s\n' "${START_KIT_ROOT}/custom/${root}/profiles"
  done < <(read_custom_roots)
}

list_modules() {
  local dir module_file name results=()
  while IFS= read -r dir; do
    [[ -d "$dir" ]] || continue
    while IFS= read -r -d '' module_file; do
      name="$(basename "$(dirname "$module_file")")"
      array_contains "$name" ${results[@]+"${results[@]}"} || results+=("$name")
    done < <(find "$dir" -mindepth 2 -maxdepth 2 -type f -name "module.sh" -print0 2>/dev/null)
  done < <(list_module_dirs)
  [[ ${#results[@]} -gt 0 ]] || return 0
  printf '%s\n' "${results[@]}" | sort
}

list_profiles() {
  local dir profile_file name results=()
  while IFS= read -r dir; do
    [[ -d "$dir" ]] || continue
    while IFS= read -r -d '' profile_file; do
      name="$(basename "$profile_file" .sh)"
      array_contains "$name" ${results[@]+"${results[@]}"} || results+=("$name")
    done < <(find "$dir" -mindepth 1 -maxdepth 1 -type f -name "*.sh" -print0 2>/dev/null)
  done < <(list_profile_dirs)
  [[ ${#results[@]} -gt 0 ]] || return 0
  printf '%s\n' "${results[@]}" | sort
}
