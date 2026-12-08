#!/usr/bin/env bash
# Run StartKit regression tests.
#
#   bash tests/run.sh                 # all test files
#   bash tests/run.sh tests/test_x.sh # selected files
#   TEST_BASH=/bin/bash bash tests/run.sh   # run the CLI with another bash
set -u

# shellcheck source=tests/helpers.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/helpers.sh"

if [[ $# -gt 0 ]]; then
  files=("$@")
else
  files=("${TESTS_ROOT}"/test_*.sh)
fi

# shellcheck disable=SC2016  # $BASH_VERSION is expanded by the CLI bash
echo "StartKit tests (CLI bash: $("$TEST_BASH" -c 'echo $BASH_VERSION'))"

for file in "${files[@]}"; do
  echo "# $(basename "$file")"
  # shellcheck disable=SC1090
  source "$file"
  run_all_tests
  # forget the tests of this file before loading the next one
  for fn in $(declare -F | sed -n 's/^declare -f \(test_[A-Za-z0-9_]*\)$/\1/p'); do
    unset -f "$fn"
  done
done

echo
echo "passed: ${TESTS_PASSED}, failed: ${TESTS_FAILED}"
[[ "$TESTS_FAILED" -eq 0 ]]
