#!/usr/bin/env bash
START_KIT_PLATFORM=""
# Keep a package manager chosen by the user (environment variable START_KIT_PM).
START_KIT_PM="${START_KIT_PM:-}"
# "env" when START_KIT_PM came from the environment, "default" otherwise.
START_KIT_PM_SOURCE=""

detect_platform() {
  case "$(uname -s)" in
    Darwin) START_KIT_PLATFORM="macos" ;;
    MINGW*|MSYS*|CYGWIN*) START_KIT_PLATFORM="windows" ;;
    *) START_KIT_PLATFORM="unknown" ;;
  esac
  export START_KIT_PLATFORM
}

# Package managers StartKit can drive on the current platform, default first.
supported_package_managers() {
  case "${START_KIT_PLATFORM}" in
    macos) echo "brew" ;;
    windows) echo "winget scoop" ;;
    *) echo "" ;;
  esac
}

# START_KIT_PM_SOURCE is read by doctor_runner.sh.
# shellcheck disable=SC2034
detect_default_package_manager() {
  local supported default_pm
  supported="$(supported_package_managers)"
  default_pm="${supported%% *}"

  if [[ -n "${START_KIT_PM}" ]]; then
    START_KIT_PM_SOURCE="env"
  else
    START_KIT_PM="${default_pm}"
    START_KIT_PM_SOURCE="default"
  fi
  export START_KIT_PM
}

# Succeeds when START_KIT_PM is usable on the current platform.
package_manager_supported() {
  local pm
  [[ -n "${START_KIT_PM}" ]] || return 1
  for pm in $(supported_package_managers); do
    [[ "$pm" == "${START_KIT_PM}" ]] && return 0
  done
  return 1
}

ensure_supported_platform() {
  local supported=("$@")
  array_contains "${START_KIT_PLATFORM}" "${supported[@]}"
}
