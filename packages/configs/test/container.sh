#!/bin/bash
# Builds the packages for each suite, installs them in a clean container with
# the apps they configure, seeds a home, then checks the shell and git before
# and after removing the package: the copies must keep working on their own.
#
#   test/container.sh            all suites
#   test/container.sh trixie     one suite

set -euo pipefail

package_dir="$(dirname -- "$(dirname -- "$(readlink -f -- "$0")")")"
work_dir="$(mktemp -d)"
trap 'rm -rf "$work_dir"' EXIT

declare -A IMAGE=([noble]=ubuntu:24.04 [resolute]=ubuntu:26.04 [trixie]=debian:trixie)
declare -A PRODUCT=([noble]=omakub [resolute]=omakub [trixie]=omadeb)

suites=("$@")
if ((${#suites[@]} == 0)); then
  suites=(noble resolute trixie)
fi

apps="bash bash-completion git tmux kitty alacritty fastfetch starship btop lazygit neovim xdg-user-dirs"

run_suite() {
  local suite="$1"
  local image="${IMAGE[$suite]}"
  local product="${PRODUCT[$suite]}"
  local debs="$work_dir/debs-$suite"

  docker build -q --build-arg BASE_IMAGE="$image" --build-arg SUITE="$suite" \
    --output "type=local,dest=$debs" "$package_dir" >/dev/null

  docker run --rm -v "$debs:/debs:ro" "$image" bash -c "
    set -e
    export DEBIAN_FRONTEND=noninteractive
    apt-get update -qq >/dev/null
    available=\$(for app in $apps; do apt-cache show \"\$app\" >/dev/null 2>&1 && echo \"\$app\"; done)
    apt-get install -y -qq --no-install-recommends \$available /debs/$product-configs_*.deb >/dev/null 2>&1

    # bash -i without a terminal warns about job control; that is not an error.
    check() {
      local errors
      errors=\$( (TERM=dumb bash -lic true 2>&1; git config -l 2>&1 >/dev/null; tmux -f ~/.config/tmux/tmux.conf start-server \\; kill-server 2>&1) |
        grep -v -e 'cannot set terminal process group' -e 'no job control in this shell' -e 'no server running' || true)
      if [[ -z \$errors ]]; then
        echo '$suite $product' \"\$1: clean\"
      else
        echo '$suite $product' \"\$1: FAILS:\" \$errors
        return 1
      fi
    }

    export HOME=\$(mktemp -d)
    cp /etc/skel/.bashrc \"\$HOME/\"
    /usr/lib/$product/bin/$product-config-seed >/dev/null
    cmp -s \"\$HOME/.bashrc\" /usr/share/$product-configs/home/.bashrc
    check installed

    apt-get remove -y -qq $product-configs >/dev/null 2>&1
    check removed
  "
}

for suite in "${suites[@]}"; do
  run_suite "$suite"
done
