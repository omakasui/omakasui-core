#!/bin/bash
# omakub-config-seed against a staged package: copies what is missing, keeps
# what the user has, replaces only stock /etc/skel copies, backs up on --force.

# run_tests (lib.sh) gives each test_* its own HOME inside a subshell, and the
# tests read that HOME on purpose: older ShellCheck flags every use.
# shellcheck disable=SC2031

set -euo pipefail

# shellcheck source=lib.sh
source "$(dirname -- "$(readlink -f -- "$0")")/lib.sh"

root="$(stage_product omakub)"
defaults="$root/usr/share/omakub-configs/home"
seed="$work_dir/config-seed"
sed "s|^DEFAULTS_DIR=.*|DEFAULTS_DIR=$defaults|" "$root/usr/lib/omakub/bin/omakub-config-seed" >"$seed"
chmod +x "$seed"

test_copies_every_default_into_an_empty_home() {
  "$seed" >/dev/null

  assert_same "$HOME/.bashrc" "$defaults/.bashrc"
  assert_same "$HOME/.config/alacritty/alacritty.toml" "$defaults/.config/alacritty/alacritty.toml"
}

test_keeps_the_users_files() {
  mkdir -p "$HOME/.config/git"
  echo "mine" >"$HOME/.config/git/config"

  "$seed" >/dev/null

  assert_equals "$(<"$HOME/.config/git/config")" "mine"
  assert_equals "$(find "$HOME" -name '*.bak.*' | wc -l)" "0"
}

test_replaces_the_stock_bashrc() {
  if [[ ! -f /etc/skel/.bashrc ]]; then
    skip "no /etc/skel/.bashrc"
    return 0
  fi

  cp /etc/skel/.bashrc "$HOME/.bashrc"

  "$seed" .bashrc >/dev/null

  assert_same "$HOME/.bashrc" "$defaults/.bashrc"
  assert_equals "$(find "$HOME" -name '*.bak.*' | wc -l)" "0"
}

test_force_backs_up_a_changed_file() {
  mkdir -p "$HOME/.config/tmux"
  echo "mine" >"$HOME/.config/tmux/tmux.conf"

  "$seed" --force .config/tmux >/dev/null

  assert_same "$HOME/.config/tmux/tmux.conf" "$defaults/.config/tmux/tmux.conf"
  assert_equals "$(cat "$HOME"/.config/tmux/tmux.conf.bak.*)" "mine"
}

test_rejects_an_unknown_path() {
  assert_fails "$seed" .config/nothing
}

# The seeded ~/.bashrc loads the shell defaults from the package.
test_seeded_shell_loads_the_defaults_cleanly() {
  local errors
  local output

  "$seed" >/dev/null
  sed -i "s|/usr/share/omakub-configs/|$root/usr/share/omakub-configs/|g" "$HOME/.bashrc"

  # bash -i without a terminal warns about job control; that is not an error.
  # The seeded shell expands $OMAKUB_BASH_DEFAULTS, not this one.
  # shellcheck disable=SC2016
  output=$(env -i HOME="$HOME" PATH=/usr/bin:/bin TERM=dumb bash -ic 'alias g; type -t iso2sd; echo "$OMAKUB_BASH_DEFAULTS"' 2>&1)
  errors=$(grep -v -e 'cannot set terminal process group' -e 'no job control in this shell' -e "^alias g='git'$" -e '^function$' -e '^1$' <<<"$output" || true)

  assert_equals "$errors" ""
  assert_equals "$(grep -c -e "^alias g='git'$" -e '^function$' -e '^1$' <<<"$output")" "3"
}

run_tests seed
