#!/usr/bin/env bash
# Dependency resolution: install order, parent context, cycles, confirmation.

test_chain_installs_parent_and_dependencies() {
  make_module A B
  make_module B C
  make_module C
  run_kit install module A --yes
  assert_rc 0
  assert_installed A
  assert_installed B
  assert_installed C
  assert_calls_equal "install:C
install:B
install:A"
}

test_diamond_installs_shared_dependency_once() {
  make_module A B C
  make_module B D
  make_module C D
  make_module D
  run_kit install module A --yes
  assert_rc 0
  assert_installed A
  assert_installed B
  assert_installed C
  assert_installed D
  assert_calls_equal "install:D
install:B
install:C
install:A"
}

test_parent_hooks_run_in_parent_context() {
  make_module A B
  make_module B
  run_kit install module A --yes
  assert_rc 0
  assert_contains "plan A"
  assert_contains "[OK] A doctor passed"
}

test_already_installed_dependency_is_not_reinstalled() {
  make_module A B
  make_module B
  mark_installed B
  run_kit install module A --yes
  assert_rc 0
  assert_installed A
  assert_calls_equal "install:A"
}

test_parent_platform_is_checked_not_dependency_platform() {
  make_module B
  MODULE_PLATFORMS='"windows"' make_module P B
  run_kit install module P --yes
  assert_rc 1
  assert_contains "module 'P' does not support platform 'macos'"
  assert_not_installed P
  assert_not_installed B
}

test_direct_cycle_is_detected() {
  make_module A B
  make_module B A
  run_kit install module A --yes
  assert_rc 1
  assert_contains "circular dependency detected: A -> B -> A"
  assert_not_installed A
  assert_not_installed B
}

test_cycle_is_detected_when_modules_are_installed() {
  make_module A B
  make_module B A
  mark_installed A
  mark_installed B
  run_kit install module A --yes
  assert_rc 1
  assert_contains "circular dependency detected: A -> B -> A"
}

test_indirect_cycle_is_detected() {
  make_module A B
  make_module B C
  make_module C B
  run_kit install module A --yes
  assert_rc 1
  assert_contains "circular dependency detected: A -> B -> C -> B"
}

test_self_dependency_is_detected() {
  make_module A A
  run_kit install module A --yes
  assert_rc 1
  assert_contains "circular dependency detected: A -> A"
}

test_cycle_is_detected_in_dry_run() {
  make_module A B
  make_module B A
  run_kit install module A --dry-run
  assert_rc 1
  assert_contains "circular dependency detected"
}

test_missing_dependency_fails() {
  make_module A ghost
  run_kit install module A --yes
  assert_rc 1
  assert_contains "module not found: ghost"
  assert_not_installed A
}

test_confirmation_is_asked_once_for_nested_dependencies() {
  make_module A B
  make_module B C
  make_module C
  KIT_STDIN='y\n' run_kit install module A
  assert_rc 0
  assert_count 1 "Proceed?"
  assert_contains " - B"
  assert_contains " - C"
  assert_installed A
  assert_installed B
  assert_installed C
}

test_confirmation_declined_installs_nothing() {
  make_module A B
  make_module B
  KIT_STDIN='n\n' run_kit install module A
  assert_rc 1
  assert_contains "installation cancelled"
  assert_not_installed A
  assert_not_installed B
}

test_confirmation_without_stdin_cancels() {
  make_module A B
  make_module B
  run_kit install module A
  assert_rc 1
  assert_contains "installation cancelled"
  assert_not_installed B
}

test_dry_run_lists_missing_dependencies_without_installing() {
  make_module A B
  make_module B C
  make_module C
  run_kit install module A --dry-run
  assert_rc 0
  assert_contains "Missing dependencies:"
  assert_contains "  - B"
  assert_contains "  - C"
  assert_contains "plan A"
  assert_calls_equal ""
}

test_profile_installs_modules_with_shared_dependencies_once() {
  make_module A C
  make_module B C
  make_module C
  printf 'PROFILE_MODULES=(A B)\nOPTIONAL_MODULES=()\n' > "${KIT}/custom/profiles/p.sh"
  run_kit install profile p --yes
  assert_rc 0
  assert_installed A
  assert_installed B
  assert_calls_equal "install:C
install:A
install:B"
}
