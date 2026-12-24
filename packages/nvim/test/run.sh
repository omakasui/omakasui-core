#!/bin/bash
# Stages both products with a small stand-in for the plugins and runs
# setup-nvim in a temporary HOME. gum and xdg-mime are replaced by stubs.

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

make_payload() {
  local payload="$1"
  local plugin="$payload/data/lazy/example.nvim"

  mkdir -p "$payload/config" "$plugin"
  cp -r "$package_dir/config/." "$payload/config/"

  git -C "$plugin" init -q
  printf '#!/bin/sh\n' >"$plugin/script"
  chmod 755 "$plugin/script"
  git -C "$plugin" add script
  git -C "$plugin" -c user.name=test -c user.email=test@localhost -c commit.gpgsign=false \
    commit -q -m "example"
}

make_stubs() {
  local stubs="$1"

  mkdir -p "$stubs"
  # shellcheck disable=SC2016 # expanded by the stub
  printf '#!/bin/sh\nexit "${GUM_ANSWER:-0}"\n' >"$stubs/gum"
  printf '#!/bin/sh\n' >"$stubs/xdg-mime"
  chmod +x "$stubs/gum" "$stubs/xdg-mime"
}

names_only_its_product() {
  local root="$1" other="$2"

  [[ -z $(find "$root" -iname "*$other*" -o -iname '*omakasui*') ]] &&
    ! grep -qi -e "$other" -e omakasui "$root/usr/lib/$product/bin/$product-setup-nvim"
}

command_is_linked() {
  [[ $(readlink "$root/usr/bin/$product-setup-nvim") == "/usr/lib/$product/bin/$product-setup-nvim" ]]
}

run_setup() {
  HOME="$home" PATH="$work_dir/stubs:$PATH" "$work_dir/setup-$product" "$@" >"$work_dir/output" 2>&1
}

mode_restored() {
  [[ -x $home/.local/share/nvim/lazy/example.nvim/script ]]
}

backups() {
  find "$home/.config" -maxdepth 1 -name 'nvim.backup.*' | wc -l
}

config_is_new() {
  [[ -f $home/.config/nvim/lazy-lock.json && ! -e $home/.config/nvim/mine ]]
}

make_payload "$work_dir/payload"
make_stubs "$work_dir/stubs"

for product in omakub omadeb; do
  other=omadeb
  if [[ $product == omadeb ]]; then
    other=omakub
  fi

  root="$work_dir/$product"
  home="$work_dir/home-$product"
  mkdir -p "$home/.config/$product/current/theme"
  "$package_dir/stage" "$product" "$root" "$work_dir/payload"

  check "$product: no other product's name" names_only_its_product "$root" "$other"
  check "$product: the command is also in /usr/bin" command_is_linked

  sed "s|^package_dir=.*|package_dir=$root/usr/share/$product-nvim|" \
    "$root/usr/lib/$product/bin/$product-setup-nvim" >"$work_dir/setup-$product"
  chmod +x "$work_dir/setup-$product"

  run_setup
  check "$product: sets up an empty home" config_is_new
  check "$product: file modes come back from git" mode_restored
  check "$product: links the current theme" test -L "$home/.config/nvim/lua/plugins/theme.lua"

  touch "$home/.config/nvim/mine"
  GUM_ANSWER=1 run_setup
  check "$product: a refusal changes nothing" test -e "$home/.config/nvim/mine"

  run_setup --yes
  check "$product: replaces the config" config_is_new
  check "$product: and backs it up" test "$(backups)" = 1

  touch "$home/.config/nvim/mine"
  run_setup --yes --no-backup
  check "$product: replaces it without a backup" config_is_new
  check "$product: no second backup" test "$(backups)" = 1

  status=0
  run_setup --wrong || status=$?
  check "$product: refuses an unknown option" test "$status" = 2
done

if ((failures > 0)); then
  exit 1
fi
