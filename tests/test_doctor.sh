#!/usr/bin/env bash
# Doctor output and exit status: FAIL -> 1, WARN only -> 0, OK -> 0.

make_doctor_module() { # make_doctor_module <name> <doctor exit status>
  mkdir -p "${KIT}/custom/modules/$1"
  cat > "${KIT}/custom/modules/$1/module.sh" <<EOF
check() { return 0; }
plan() { :; }
install() { :; }
post_install() { :; }
doctor() { return $2; }
EOF
}

make_profile() { # make_profile <name> <modules...>
  local name="$1"; shift
  printf 'PROFILE_MODULES=(%s)\nOPTIONAL_MODULES=()\n' "$*" > "${KIT}/custom/profiles/${name}.sh"
}

test_doctor_module_reports_ok() {
  fake_command git
  run_kit doctor module git
  assert_rc 0
  assert_contains "[OK] git doctor passed"
}

test_doctor_module_reports_fail() {
  run_kit doctor module git
  assert_rc 1
  assert_contains "[FAIL] git doctor returned FAIL"
}

test_doctor_module_warn_exits_zero() {
  make_doctor_module warnmod 2
  run_kit doctor module warnmod
  assert_rc 0
  assert_contains "[WARN] warnmod doctor returned WARN"
}

test_doctor_module_other_status_is_fail() {
  make_doctor_module odd 3
  run_kit doctor module odd
  assert_rc 1
  assert_contains "[FAIL] odd doctor returned FAIL"
}

test_doctor_module_skips_unsupported_platform() {
  set_platform MINGW64_NT-10.0
  run_kit doctor module homebrew
  assert_rc 0
  assert_contains "[WARN] homebrew skipped: not supported on platform 'windows'"
}

test_doctor_profile_checks_every_module() {
  make_doctor_module bad 1
  make_doctor_module good 0
  make_doctor_module meh 2
  make_profile mixed bad good meh
  run_kit doctor profile mixed
  assert_rc 1
  assert_contains "[FAIL] bad doctor returned FAIL"
  assert_contains "[OK] good doctor passed"
  assert_contains "[WARN] meh doctor returned WARN"
  assert_contains "doctor summary: 1 ok, 1 warn, 1 fail"
}

test_doctor_profile_with_only_warnings_exits_zero() {
  make_doctor_module good 0
  make_doctor_module meh 2
  make_profile soft good meh
  run_kit doctor profile soft
  assert_rc 0
  assert_contains "doctor summary: 1 ok, 1 warn, 0 fail"
}

test_doctor_profile_mentions_optional_modules() {
  set_platform MINGW64_NT-10.0
  fake_command winget
  run_kit doctor profile windows-bootstrap
  assert_rc 0
  assert_contains "Optional modules (not checked): scoop"
}

test_doctor_core_warns_without_package_manager_command() {
  run_kit doctor
  assert_rc 0
  assert_contains "[WARN] package manager command not available"
}

test_doctor_core_ok_with_package_manager() {
  enable_pm brew
  run_kit doctor
  assert_rc 0
  assert_contains "[OK] platform: macos"
  assert_contains "[OK] package manager: brew"
  assert_contains "[OK] package manager command available"
}

test_doctor_core_fails_on_unsupported_package_manager() {
  KIT_ENV="START_KIT_PM=scoop" run_kit doctor
  assert_rc 1
  assert_contains "[FAIL] package manager 'scoop' is not supported on platform 'macos'"
}

test_doctor_core_warns_on_unknown_platform() {
  set_platform Linux
  run_kit doctor
  assert_rc 0
  assert_contains "[WARN] platform: unknown"
}

test_install_fails_when_doctor_fails_after_install() {
  mkdir -p "${KIT}/custom/modules/broken"
  cat > "${KIT}/custom/modules/broken/module.sh" <<'EOF'
check() { return 1; }
plan() { :; }
install() { :; }
post_install() { :; }
doctor() { return 3; }
EOF
  run_kit install module broken
  assert_rc 1
  assert_contains "[FAIL] broken doctor returned FAIL"
}
