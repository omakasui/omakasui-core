# shellcheck shell=bash
# Minimal test helpers. Each test_* function runs in a subshell with a fresh,
# empty HOME and XDG variables cleared, so cases cannot leak into each other.

package_dir="$(dirname -- "$(dirname -- "$(readlink -f -- "${BASH_SOURCE[0]}")")")"
work_dir="$(mktemp -d)"
trap 'rm -rf "$work_dir"' EXIT

failures=0

stage_product() {
  local product="$1"
  local root="$work_dir/root-$product"

  "$package_dir/stage" "$product" "$root"
  echo "$root"
}

fail() {
  echo "    $*" >&2
  return 1
}

skip() {
  echo "    skipped: $*"
}

assert_equals() {
  [[ $1 == "$2" ]] || fail "expected '$2', got '$1'"
}

assert_file() {
  [[ -f $1 ]] || fail "missing file $1"
}

assert_missing() {
  [[ ! -e $1 ]] || fail "unexpected $1"
}

assert_contains() {
  grep -qF -- "$2" "$1" || fail "$1 does not contain '$2'"
}

assert_same() {
  cmp -s "$1" "$2" || fail "$1 differs from $2"
}

assert_succeeds() {
  "$@" >/dev/null 2>&1 || fail "command failed: $*"
}

assert_fails() {
  if "$@" >/dev/null 2>&1; then
    fail "command succeeded: $*"
  fi
}

assert_output_contains() {
  local expected="$1"
  shift
  local output

  output="$("$@" 2>&1)" || true
  grep -qF -- "$expected" <<<"$output" || fail "output of '$*' lacks '$expected': $output"
}

assert_output_lacks() {
  local unexpected="$1"
  shift
  local output

  output="$("$@" 2>&1)" || true
  if grep -qF -- "$unexpected" <<<"$output"; then
    fail "output of '$*' contains '$unexpected'"
  fi
}

run_tests() {
  local label="$1"
  local test_name

  local status

  for test_name in $(declare -F | awk '{print $3}' | grep '^test_'); do
    # Not inside an if: bash ignores set -e in a condition, even in a subshell.
    set +e
    (
      set -e
      HOME="$(mktemp -d "$work_dir/home.XXXX")"
      export HOME
      unset XDG_CONFIG_HOME XDG_STATE_HOME XDG_CONFIG_DIRS XDG_DATA_DIRS
      "$test_name"
    )
    status=$?
    set -e

    if ((status == 0)); then
      echo "ok   $label $test_name"
    else
      echo "FAIL $label $test_name"
      failures=$((failures + 1))
    fi
  done

  if ((failures > 0)); then
    echo "$failures failed"
    exit 1
  fi
}
