#!/usr/bin/env bash
# Core CLI behaviour that must keep working.

test_version() {
  run_kit version
  assert_rc 0
  assert_contains "start-kit v"
}

test_unknown_command_shows_help_and_fails() {
  run_kit bogus
  assert_rc 1
  assert_contains "Usage:"
}

test_init_is_idempotent() {
  rm -rf "${KIT}/custom"
  run_kit init
  assert_rc 0
  assert_contains "created custom/paths.txt"
  run_kit init
  assert_rc 0
  assert_contains "custom/paths.txt already exists"
}

test_install_git_uses_brew_on_macos() {
  enable_pm brew
  run_kit install module git
  assert_rc 0
  assert_calls_equal "brew install git"
  assert_contains "[OK] git doctor passed"
}

test_install_git_twice_is_idempotent() {
  enable_pm brew
  run_kit install module git
  : > "$CALLS"
  run_kit install module git
  assert_rc 0
  assert_contains "git already installed"
  assert_calls_equal ""
}

test_install_git_uses_winget_on_windows() {
  set_platform MINGW64_NT-10.0
  enable_pm winget
  run_kit install module git
  assert_rc 0
  assert_calls_equal "winget install --id Git.Git -e --accept-package-agreements --accept-source-agreements"
}

test_failed_package_install_fails() {
  enable_pm brew
  KIT_ENV="STUB_PM_RC=1" run_kit install module git
  assert_rc 1
}

test_missing_required_function_fails() {
  mkdir -p "${KIT}/custom/modules/nodoctor"
  printf 'check(){ return 0; }\nplan(){ :; }\ninstall(){ :; }\npost_install(){ :; }\n' \
    > "${KIT}/custom/modules/nodoctor/module.sh"
  run_kit install module nodoctor --dry-run
  assert_rc 1
  assert_contains "module 'nodoctor' is missing doctor()"
}

test_profile_lists_optional_modules_without_installing() {
  set_platform MINGW64_NT-10.0
  enable_pm winget
  run_kit install profile windows-bootstrap --yes
  assert_rc 0
  assert_contains "Optional modules:"
  assert_contains "  - scoop"
  assert_calls_equal ""
}

test_custom_module_overrides_core_module() {
  mkdir -p "${KIT}/custom/modules/git"
  cat > "${KIT}/custom/modules/git/module.sh" <<'EOF'
check() { return 0; }
plan() { log_info "custom git"; }
install() { :; }
post_install() { :; }
doctor() { return 0; }
EOF
  run_kit install module git --dry-run
  assert_rc 0
  assert_contains "custom git"
}
