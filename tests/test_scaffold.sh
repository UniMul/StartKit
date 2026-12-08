#!/usr/bin/env bash
# Generated modules and profiles must work as-is (also on bash 3.2).

test_generated_empty_profile_installs() {
  run_kit new profile empty
  assert_rc 0
  run_kit install profile empty
  assert_rc 0
  assert_contains "Installing profile: empty"
}

test_generated_empty_profile_doctor() {
  run_kit new profile empty
  run_kit doctor profile empty
  assert_rc 0
  assert_contains "doctor summary: 0 ok, 0 warn, 0 fail"
}

test_generated_empty_profile_dry_run() {
  run_kit new profile empty
  run_kit install profile empty --dry-run
  assert_rc 0
}

test_profile_without_arrays_installs() {
  printf 'PROFILE_NAME="bare"\n' > "${KIT}/custom/profiles/bare.sh"
  run_kit install profile bare
  assert_rc 0
}

test_generated_module_installs_and_passes_doctor() {
  enable_pm brew
  run_kit new module foo
  assert_rc 0
  run_kit install module foo
  assert_rc 0
  assert_calls_equal "brew install foo"
  assert_contains "[OK] foo doctor passed"
}

test_generated_module_is_idempotent() {
  enable_pm brew
  run_kit new module foo
  run_kit install module foo
  : > "$CALLS"
  run_kit install module foo
  assert_rc 0
  assert_contains "foo already installed"
  assert_calls_equal ""
}

test_generated_module_doctor_fails_when_missing() {
  run_kit new module foo
  run_kit doctor module foo
  assert_rc 1
  assert_contains "[FAIL] foo doctor returned FAIL"
}

test_generated_module_in_custom_root_is_resolved() {
  enable_pm brew
  printf 'personal\n' > "${KIT}/custom/paths.txt"
  run_kit new module bar --custom personal
  assert_rc 0
  run_kit install module bar --dry-run
  assert_rc 0
  assert_contains "Install bar via brew"
}

test_scaffold_does_not_overwrite_existing() {
  run_kit new module foo
  run_kit new module foo
  assert_rc 1
  assert_contains "module already exists: foo"
  run_kit new profile p
  run_kit new profile p
  assert_rc 1
  assert_contains "profile already exists: p"
}
