#!/bin/bash
# Stages both products and runs the dispatcher of each: every command must be
# listed with its product's name and valid metadata.

set -euo pipefail

package_dir="$(dirname -- "$(dirname -- "$(readlink -f -- "$0")")")"
work_dir="$(mktemp -d)"
trap 'rm -rf "$work_dir"' EXIT
failures=0

check() {
  local description="$1"
  shift

  if "$@"; then
    echo "ok   $description"
  else
    echo "FAIL $description"
    failures=$((failures + 1))
  fi
}

lists_every_command() {
  local program="$1" command listed

  listed="$("$program" commands --all)"

  for command in "$package_dir"/commands/theme-*; do
    if [[ $listed != *"$(basename "$program") $(basename "$command" | tr '-' ' ')"* ]]; then
      echo "missing: $(basename "$command")" >&2
      return 1
    fi
  done
}

names_only_its_product() {
  local root="$1" other="$2"

  ! grep -rqi -e "$other" -e omakasui "$root" && [[ -z $(find "$root" -iname "*$other*" -o -iname '*omakasui*') ]]
}

for product in omakub omadeb; do
  other=omadeb
  if [[ $product == omadeb ]]; then
    other=omakub
  fi

  root="$work_dir/$product"
  "$package_dir/stage" "$product" "$root"

  # /usr/bin holds a link with an absolute path: here it needs a relative one.
  program="$work_dir/$product-devtools"
  ln -s "$root/usr/lib/$product-devtools/devtools" "$program"

  check "$product: command metadata" "$program" commands --check
  check "$product: every command is listed" lists_every_command "$program"
  check "$product: no other product's name" names_only_its_product "$root" "$other"
  check "$product: bash completion parses" bash -n "$root/usr/share/bash-completion/completions/$product-devtools"
done

if ((failures > 0)); then
  exit 1
fi
