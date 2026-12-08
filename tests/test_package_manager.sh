#!/usr/bin/env bash
# Package manager selection (START_KIT_PM) and platform validation.

test_windows_defaults_to_winget() {
  set_platform MINGW64_NT-10.0
  enable_pm winget
  enable_pm scoop
  run_kit install module git
  assert_rc 0
  assert_calls_equal "winget install --id Git.Git -e --accept-package-agreements --accept-source-agreements"
}

test_windows_can_select_scoop() {
  set_platform MINGW64_NT-10.0
  enable_pm winget
  enable_pm scoop
  KIT_ENV="START_KIT_PM=scoop" run_kit install module git
  assert_rc 0
  assert_contains "Install git via scoop"
  assert_calls_equal "scoop install git"
}

test_doctor_shows_selected_package_manager() {
  set_platform MSYS_NT-10.0
  enable_pm scoop
  KIT_ENV="START_KIT_PM=scoop" run_kit doctor
  assert_contains "[OK] package manager: scoop (from START_KIT_PM)"
  assert_contains "[OK] package manager command available"
}

test_macos_rejects_windows_package_manager() {
  enable_pm scoop
  KIT_ENV="START_KIT_PM=scoop" run_kit install module git
  assert_rc 1
  assert_contains "package manager 'scoop' is not supported on platform 'macos' (supported: brew)"
  assert_calls_equal ""
}

test_unknown_package_manager_is_rejected() {
  set_platform MINGW64_NT-10.0
  KIT_ENV="START_KIT_PM=apt" run_kit install module git
  assert_rc 1
  assert_contains "package manager 'apt' is not supported on platform 'windows' (supported: winget scoop)"
}

test_doctor_reports_unsupported_package_manager() {
  KIT_ENV="START_KIT_PM=winget" run_kit doctor
  assert_contains "[FAIL] package manager 'winget' is not supported on platform 'macos'"
}

test_missing_mapping_for_selected_package_manager_fails() {
  set_platform MINGW64_NT-10.0
  enable_pm scoop
  mkdir -p "${KIT}/custom/modules/wingetonly"
  cat > "${KIT}/custom/modules/wingetonly/module.sh" <<'EOF'
MODULE_PACKAGE_WINGET="Vendor.Tool"
check() { return 1; }
plan() { :; }
install() { pm_install_module_package; }
post_install() { :; }
doctor() { return 0; }
EOF
  KIT_ENV="START_KIT_PM=scoop" run_kit install module wingetonly
  assert_rc 1
  assert_contains "No package mapping for module 'wingetonly' on package manager 'scoop'"
  assert_calls_equal ""
}

test_unknown_platform_has_no_package_manager() {
  set_platform Linux
  run_kit doctor
  assert_contains "platform: unknown"
  assert_contains "package manager not selected"
}
