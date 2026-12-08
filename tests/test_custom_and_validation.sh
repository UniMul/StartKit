#!/usr/bin/env bash
# custom/paths.txt resolution, list, input validation, --version, manual docs.

label_module() { # label_module <dir> <label>
  mkdir -p "$1"
  cat > "$1/module.sh" <<EOF
MODULE_NAME="tool"
check() { return 0; }
plan() { log_info "resolved: $2"; }
install() { :; }
post_install() { :; }
doctor() { return 0; }
EOF
}

test_resolution_order() {
  label_module "${KIT}/modules/tool" core
  label_module "${KIT}/custom/modules/tool" default-custom
  label_module "${KIT}/custom/company/shared/modules/tool" company
  label_module "${KIT}/custom/personal/modules/tool" personal
  printf '# comment\n\n  personal  \ncompany/shared\n' > "${KIT}/custom/paths.txt"
  run_kit install module tool --dry-run
  assert_contains "resolved: personal"
  printf 'company/shared\npersonal\n' > "${KIT}/custom/paths.txt"
  run_kit install module tool --dry-run
  assert_contains "resolved: company"
  : > "${KIT}/custom/paths.txt"
  run_kit install module tool --dry-run
  assert_contains "resolved: default-custom"
}

test_inline_comment_in_paths_txt() {
  label_module "${KIT}/modules/tool" core
  label_module "${KIT}/custom/personal/modules/tool" personal
  printf 'personal   # my own modules\n' > "${KIT}/custom/paths.txt"
  run_kit install module tool --dry-run
  assert_rc 0
  assert_contains "resolved: personal"
}

test_crlf_and_missing_final_newline_in_paths_txt() {
  label_module "${KIT}/modules/tool" core
  label_module "${KIT}/custom/personal/modules/tool" personal
  printf '# comment\r\npersonal' > "${KIT}/custom/paths.txt"
  run_kit install module tool --dry-run
  assert_contains "resolved: personal"
}

test_invalid_paths_txt_entry_is_ignored_with_warning() {
  mkdir -p "${SB}/outside/modules"
  label_module "${SB}/outside/modules/tool" outside
  label_module "${KIT}/modules/tool" core
  printf '../../outside\n/abs\n' > "${KIT}/custom/paths.txt"
  run_kit install module tool --dry-run
  assert_rc 0
  assert_contains "ignoring invalid entry in custom/paths.txt: '../../outside'"
  assert_contains "ignoring invalid entry in custom/paths.txt: '/abs'"
  assert_contains "resolved: core"
  assert_not_contains "resolved: outside"
}

test_list_includes_registered_custom_roots() {
  label_module "${KIT}/custom/personal/modules/mine" personal
  mkdir -p "${KIT}/custom/personal/profiles"
  printf 'PROFILE_MODULES=()\n' > "${KIT}/custom/personal/profiles/myprofile.sh"
  printf 'personal\n' > "${KIT}/custom/paths.txt"
  run_kit list modules
  assert_rc 0
  assert_contains "mine"
  assert_contains "git"
  run_kit list profiles
  assert_contains "myprofile"
  assert_contains "base"
}

test_list_excludes_unregistered_roots() {
  label_module "${KIT}/custom/other/modules/hidden" other
  : > "${KIT}/custom/paths.txt"
  run_kit list modules
  assert_not_contains "hidden"
}

test_invalid_module_name_is_rejected() {
  run_kit install module ../../etc --dry-run
  assert_rc 1
  assert_contains "invalid module name: '../../etc'"
  run_kit doctor module 'a b'
  assert_rc 1
  assert_contains "invalid module name: 'a b'"
}

test_invalid_profile_name_is_rejected() {
  run_kit install profile ../base
  assert_rc 1
  assert_contains "invalid profile name: '../base'"
}

test_new_rejects_invalid_names() {
  run_kit new module ../../escaped
  assert_rc 1
  assert_contains "invalid module name"
  # shellcheck disable=SC2016  # literal $(...) must not be expanded
  run_kit new module '$(touch pwned)x'
  assert_rc 1
  run_kit new profile 'a"b'
  assert_rc 1
  assert_contains "invalid profile name"
  [[ ! -e "${SB}/escaped" && ! -e "${KIT}/pwned" ]] || _fail "file created outside custom/"
}

test_new_rejects_invalid_custom_root() {
  run_kit new module x --custom ../../escroot
  assert_rc 1
  assert_contains "invalid custom root: '../../escroot'"
  [[ ! -e "${SB}/escroot" ]] || _fail "custom root created outside custom/"
  run_kit new module x --custom company/shared
  assert_rc 0
  assert_contains "custom/company/shared/modules/x"
}

test_version_requires_module_support() {
  run_kit install module git --version 2.0
  assert_rc 1
  assert_contains "module 'git' does not support --version"
}

test_version_is_passed_when_supported() {
  mkdir -p "${KIT}/custom/modules/ver"
  cat > "${KIT}/custom/modules/ver/module.sh" <<'EOF'
MODULE_SUPPORTS_VERSION=true
check() { return 1; }
plan() { :; }
install() { echo "requested=[${START_KIT_VERSION}]"; }
post_install() { :; }
doctor() { return 0; }
EOF
  run_kit install module ver --version 1.2.3
  assert_rc 0
  assert_contains "requested=[1.2.3]"
}

test_manual_docs_are_shown_after_install_and_in_dry_run() {
  enable_pm brew
  run_kit new module foo
  run_kit install module foo --dry-run
  assert_contains "Manual steps for foo:"
  assert_contains "custom/modules/foo/manual/install.md"
  run_kit install module foo
  assert_rc 0
  assert_contains "Manual steps for foo:"
}

test_missing_manual_doc_warns() {
  mkdir -p "${KIT}/custom/modules/nodoc"
  cat > "${KIT}/custom/modules/nodoc/module.sh" <<'EOF'
MODULE_MANUAL_DOCS=("manual/missing.md")
check() { return 1; }
plan() { :; }
install() { :; }
post_install() { :; }
doctor() { return 0; }
EOF
  run_kit install module nodoc
  assert_rc 0
  assert_contains "Manual steps for nodoc not found:"
}
