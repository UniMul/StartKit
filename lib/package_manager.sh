#!/usr/bin/env bash
module_package_name_for_current_pm() {
  case "${START_KIT_PM}" in
    brew) echo "${MODULE_PACKAGE_BREW:-}" ;;
    winget) echo "${MODULE_PACKAGE_WINGET:-}" ;;
    scoop) echo "${MODULE_PACKAGE_SCOOP:-}" ;;
    *) echo "" ;;
  esac
}
pm_unsupported_message() {
  local supported
  supported="$(supported_package_managers)"
  if [[ -z "${START_KIT_PM}" ]]; then
    echo "no package manager is available on platform '${START_KIT_PLATFORM}'"
  else
    echo "package manager '${START_KIT_PM}' is not supported on platform '${START_KIT_PLATFORM}' (supported: ${supported:-none})"
  fi
}
pm_check_ready() {
  package_manager_supported || return 1
  command_exists "${START_KIT_PM}"
}
pm_install_package() {
  local pkg="$1"
  package_manager_supported || { log_error "$(pm_unsupported_message)"; return 1; }
  case "${START_KIT_PM}" in
    brew) brew install "$pkg" ;;
    winget) winget install --id "$pkg" -e --accept-package-agreements --accept-source-agreements ;;
    scoop) scoop install "$pkg" ;;
  esac
}
pm_install_module_package() {
  local pkg
  package_manager_supported || { log_error "$(pm_unsupported_message)"; return 1; }
  pkg="$(module_package_name_for_current_pm)"
  [[ -n "$pkg" ]] || { log_error "No package mapping for module '${MODULE_NAME}' on package manager '${START_KIT_PM}'"; return 1; }
  pm_install_package "$pkg"
}
