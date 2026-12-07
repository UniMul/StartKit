#!/usr/bin/env bash

# Print each line of custom/paths.txt as "<status>\t<entry>", where status is
# "ok" or "invalid". Blank lines and comments ("# ..." on its own line or after
# an entry) are skipped; surrounding whitespace and CR (CRLF files) are removed.
read_custom_path_entries() {
  local file="${START_KIT_ROOT}/custom/paths.txt"
  local line

  [[ -f "$file" ]] || return 0

  while IFS= read -r line || [[ -n "$line" ]]; do
    line="$(printf '%s' "$line" | sed 's/#.*$//;s/^[[:space:]]*//;s/[[:space:]]*$//')"
    [[ -z "$line" ]] && continue
    if is_valid_custom_root "$line"; then
      printf 'ok\t%s\n' "$line"
    else
      printf 'invalid\t%s\n' "$line"
    fi
  done < "$file"
}

# Valid custom roots from custom/paths.txt, highest priority first.
read_custom_roots() {
  local status entry
  while IFS=$'\t' read -r status entry; do
    [[ "$status" == "ok" ]] && printf '%s\n' "$entry"
  done < <(read_custom_path_entries)
  return 0
}

# Warn once about entries that are ignored.
warn_invalid_custom_paths() {
  local status entry
  while IFS=$'\t' read -r status entry; do
    [[ "$status" == "invalid" ]] && log_warn "ignoring invalid entry in custom/paths.txt: '${entry}'"
  done < <(read_custom_path_entries)
  return 0
}

resolve_module() {
  local name="$1"
  is_valid_name "$name" || return 1
  local root
  local candidate

  while IFS= read -r root; do
    candidate="${START_KIT_ROOT}/custom/${root}/modules/${name}/module.sh"
    if [[ -f "$candidate" ]]; then
      echo "$candidate"
      return 0
    fi
  done < <(read_custom_roots)

  candidate="${START_KIT_ROOT}/custom/modules/${name}/module.sh"
  if [[ -f "$candidate" ]]; then
    echo "$candidate"
    return 0
  fi

  candidate="${START_KIT_ROOT}/modules/${name}/module.sh"
  if [[ -f "$candidate" ]]; then
    echo "$candidate"
    return 0
  fi

  return 1
}

resolve_profile() {
  local name="$1"
  is_valid_name "$name" || return 1
  local root
  local candidate

  while IFS= read -r root; do
    candidate="${START_KIT_ROOT}/custom/${root}/profiles/${name}.sh"
    if [[ -f "$candidate" ]]; then
      echo "$candidate"
      return 0
    fi
  done < <(read_custom_roots)

  candidate="${START_KIT_ROOT}/custom/profiles/${name}.sh"
  if [[ -f "$candidate" ]]; then
    echo "$candidate"
    return 0
  fi

  candidate="${START_KIT_ROOT}/profiles/${name}.sh"
  if [[ -f "$candidate" ]]; then
    echo "$candidate"
    return 0
  fi

  return 1
}

is_custom_root_registered() {
  local root="$1"
  [[ "$root" == "default" ]] && return 0
  [[ "$root" == "StartKit" ]] && return 0

  local item
  while IFS= read -r item; do
    [[ "$item" == "$root" ]] && return 0
  done < <(read_custom_roots)

  return 1
}
