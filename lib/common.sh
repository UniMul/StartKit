#!/usr/bin/env bash

fail() {
  log_error "$*"
  exit 1
}

command_exists() {
  command -v "$1" >/dev/null 2>&1
}

read_version() {
  if [[ -f "${START_KIT_ROOT}/package.json" ]]; then
    if command -v node >/dev/null 2>&1; then
      node -p "require('${START_KIT_ROOT}/package.json').version" 2>/dev/null || echo "unknown"
    else
      # fallback: grepで抽出
      grep -m1 '"version"' "${START_KIT_ROOT}/package.json" | sed -E 's/.*"version": *"([^"]+)".*/\1/' || echo "unknown"
    fi
  else
    echo "unknown"
  fi
}

array_contains() {
  local needle="$1"
  shift || true
  local item
  for item in "$@"; do
    [[ "$item" == "$needle" ]] && return 0
  done
  return 1
}
# Module and profile names: letters, digits, '.', '_' and '-', starting with a
# letter or digit. Rejects '/', '..', spaces and shell metacharacters, so names
# are safe to use in paths and in generated files.
START_KIT_NAME_PATTERN='^[A-Za-z0-9][A-Za-z0-9._-]*$'
# Custom roots: one or more valid names separated by '/' (e.g. company/shared).
START_KIT_ROOT_PATTERN='^[A-Za-z0-9][A-Za-z0-9._-]*(/[A-Za-z0-9][A-Za-z0-9._-]*)*$'

is_valid_name() {
  [[ "$1" =~ $START_KIT_NAME_PATTERN ]]
}

is_valid_custom_root() {
  [[ "$1" =~ $START_KIT_ROOT_PATTERN ]]
}

require_valid_name() { # require_valid_name <kind> <name>
  is_valid_name "$2" || fail "invalid $1 name: '$2' (use letters, digits, '.', '_' or '-', starting with a letter or digit)"
}
