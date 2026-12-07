#!/usr/bin/env bash
# Test helpers for StartKit.
#
# Each test runs the CLI inside a throw-away copy of the repository with:
#   - a fake `uname` so the platform can be chosen independently of the host
#   - stub package managers (brew / winget / scoop) that only record calls
#   - a restricted PATH so tools installed on the host (git, brew, ...) are hidden
#
# Nothing is installed on the host. Compatible with bash 3.2 (macOS default).

set -u

TESTS_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${TESTS_ROOT}/.." && pwd)"
TEST_BASH="${TEST_BASH:-${BASH}}"
# Each CLI invocation is killed after this many seconds (guards against hangs).
TEST_TIMEOUT="${TEST_TIMEOUT:-20}"
if command -v timeout >/dev/null 2>&1; then
  TIMEOUT_CMD=(timeout -s ALRM "$TEST_TIMEOUT")
elif command -v perl >/dev/null 2>&1; then
  TIMEOUT_CMD=(perl -e 'alarm shift; exec @ARGV' "$TEST_TIMEOUT")
else
  echo "warning: neither timeout nor perl found; hanging tests will not be killed" >&2
  TIMEOUT_CMD=(env)
fi

TESTS_PASSED=0
TESTS_FAILED=0
CURRENT_TEST_FAILED=0

# Commands StartKit (and the test modules) need at runtime.
HOST_TOOLS="bash cat chmod dirname basename find grep head mkdir rm sed sort touch tr"

setup_sandbox() {
  SB="$(mktemp -d "${TMPDIR:-/tmp}/startkit-test.XXXXXX")"
  KIT="${SB}/kit"
  STATE="${SB}/state"
  CALLS="${SB}/calls.log"
  mkdir -p "$KIT" "$STATE" "${SB}/tools" "${SB}/pm" "${SB}/fakebin"
  : > "$CALLS"

  cp -R "${REPO_ROOT}/bin" "${REPO_ROOT}/lib" "${REPO_ROOT}/modules" \
    "${REPO_ROOT}/profiles" "${REPO_ROOT}/package.json" "$KIT/"
  mkdir -p "${KIT}/custom/modules" "${KIT}/custom/profiles"

  local tool path
  for tool in $HOST_TOOLS; do
    path="$(command -v "$tool")" || { echo "missing host tool: $tool" >&2; exit 2; }
    ln -s "$path" "${SB}/tools/${tool}"
  done

  set_platform Darwin
}

teardown_sandbox() {
  [[ -n "${SB:-}" && -d "$SB" ]] && rm -rf "$SB"
  SB=""
}

# set_platform <uname -s output>, e.g. Darwin, MINGW64_NT-10.0, Linux
set_platform() {
  printf '#!/bin/sh\necho %s\n' "$1" > "${SB}/tools/uname"
  chmod +x "${SB}/tools/uname"
}

# enable_pm <brew|winget|scoop>
# The stub records "<pm> <args>" and, for "install", creates a fake command
# named after the package (Git.Git -> git) so that check() succeeds afterwards.
enable_pm() {
  local pm="$1"
  cat > "${SB}/pm/${pm}" <<EOF
#!/bin/sh
echo "${pm} \$*" >> "${CALLS}"
if [ "\$1" = "install" ]; then
  pkg="\$2"
  [ "\$2" = "--id" ] && pkg="\$3"
  [ "\$pkg" = "Git.Git" ] && pkg=git
  printf '#!/bin/sh\necho fake-%s\n' "\$pkg" > "${SB}/fakebin/\$pkg"
  chmod +x "${SB}/fakebin/\$pkg"
fi
exit \${STUB_PM_RC:-0}
EOF
  chmod +x "${SB}/pm/${pm}"
}

# fake_command <name>: make <name> available on PATH
fake_command() {
  printf '#!/bin/sh\necho fake-%s\n' "$1" > "${SB}/fakebin/$1"
  chmod +x "${SB}/fakebin/$1"
}

# run_kit [args...]  -> sets OUT (stdout+stderr) and RC
# Set KIT_STDIN to feed standard input (default: empty / closed).
# Set KIT_ENV to "VAR=value ..." for extra environment variables.
run_kit() {
  local path="${SB}/pm:${SB}/fakebin:${SB}/tools"
  set +e
  # shellcheck disable=SC2086
  OUT="$(cd "$KIT" && printf '%b' "${KIT_STDIN:-}" | "${TIMEOUT_CMD[@]}" \
    env -i HOME="$SB" PATH="$path" ${KIT_ENV:-} "$TEST_BASH" bin/start-kit "$@" 2>&1)"
  RC=$?
  set -e
  [[ "$RC" -ne 142 && "$RC" -ne 124 ]] || OUT="${OUT}
[test] killed after ${TEST_TIMEOUT}s timeout"
  return 0
}

calls() { cat "$CALLS"; }

# make_module <name> [deps...]
# Creates custom/modules/<name> whose installed state is a marker file.
# Set MODULE_PLATFORMS to override supported platforms (default: macos windows).
make_module() {
  local name="$1"; shift
  local deps="" dep
  for dep in "$@"; do deps="${deps}\"${dep}\" "; done
  local platforms="${MODULE_PLATFORMS:-\"macos\" \"windows\"}"
  mkdir -p "${KIT}/custom/modules/${name}"
  cat > "${KIT}/custom/modules/${name}/module.sh" <<EOF
#!/usr/bin/env bash
MODULE_NAME="${name}"
MODULE_DEPENDS=(${deps})
MODULE_SUPPORTED_PLATFORMS=(${platforms})
check() { [ -f "${STATE}/${name}" ]; }
plan() { log_info "plan ${name}"; }
install() { echo "install:${name}" >> "${CALLS}"; touch "${STATE}/${name}"; }
post_install() { :; }
doctor() { check; }
EOF
}

mark_installed() { touch "${STATE}/$1"; }
is_installed() { [[ -f "${STATE}/$1" ]]; }

# --- assertions -----------------------------------------------------------

_fail() {
  CURRENT_TEST_FAILED=1
  printf '    assertion failed: %s\n' "$*"
}

assert_rc() {
  [[ "$RC" -eq "$1" ]] || _fail "expected exit $1, got $RC"
}

assert_contains() {
  case "$OUT" in
    *"$1"*) ;;
    *) _fail "output does not contain: $1" ;;
  esac
}

assert_not_contains() {
  case "$OUT" in
    *"$1"*) _fail "output unexpectedly contains: $1" ;;
    *) ;;
  esac
}

assert_installed() { is_installed "$1" || _fail "module not installed: $1"; }
assert_not_installed() { ! is_installed "$1" || _fail "module unexpectedly installed: $1"; }

assert_calls_equal() {
  local actual
  actual="$(calls)"
  [[ "$actual" == "$1" ]] || _fail "package manager calls differ
      expected: $(printf '%s' "$1" | tr '\n' '|')
      actual:   $(printf '%s' "$actual" | tr '\n' '|')"
}

assert_count() { # assert_count <expected> <pattern>  (counts lines in OUT)
  local n
  n="$(printf '%s\n' "$OUT" | grep -c -- "$2" || true)"
  [[ "$n" -eq "$1" ]] || _fail "expected $1 line(s) matching '$2', got $n"
}

# --- runner ---------------------------------------------------------------

run_test() {
  local fn="$1"
  CURRENT_TEST_FAILED=0
  setup_sandbox
  set -e
  "$fn"
  set +e
  if [[ "$CURRENT_TEST_FAILED" -eq 0 ]]; then
    TESTS_PASSED=$((TESTS_PASSED + 1))
    printf 'ok   %s\n' "$fn"
  else
    TESTS_FAILED=$((TESTS_FAILED + 1))
    printf 'FAIL %s\n' "$fn"
    printf '    --- output ---\n%s\n    --------------\n' "$OUT" | sed 's/^/    /'
  fi
  teardown_sandbox
}

run_all_tests() {
  local fn
  for fn in $(declare -F | sed -n 's/^declare -f \(test_[A-Za-z0-9_]*\)$/\1/p'); do
    run_test "$fn"
  done
}
