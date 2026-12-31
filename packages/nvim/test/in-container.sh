#!/bin/bash
# The steps container.sh runs inside the container, with and without network.

set -euo pipefail
export DEBIAN_FRONTEND=noninteractive

package="$PRODUCT-nvim"
failures=0

check() {
  local name="$1"
  shift

  if "$@"; then
    echo "$SUITE | $PRODUCT | $name | ok"
  else
    echo "$SUITE | $PRODUCT | $name | FAIL"
    failures=$((failures + 1))
  fi
}

installed_version() {
  dpkg-query -W -f='${Version}' "$1" 2>/dev/null
}

removable() {
  local plan

  plan="$(apt-get autoremove -s)"
  grep -q "^Remv $1 " <<<"$plan"
}

compiles_parsers() {
  echo '#include <stdlib.h>' | cc -x c -shared -fPIC -o /tmp/parser.so -
}

sets_up_home() {
  "$PRODUCT-setup-nvim" --yes >/dev/null
}

starts_with_every_plugin() {
  local plugins

  plugins="$(nvim --headless "+luafile /test/plugins.lua" 2>/dev/null)"
  grep -qx "missing: 0" <<<"$plugins"
}

plugins_are_clean() {
  local lock="$HOME/.config/nvim/lazy-lock.json"
  local status=0
  local plugin name

  for plugin in "$HOME"/.local/share/nvim/lazy/*/; do
    name="$(basename "$plugin")"

    if [[ -n $(git -C "$plugin" status --porcelain --untracked-files=no) ]]; then
      echo "$name has changed files" >&2
      status=1
    fi

    if ! grep -q "\"$name\": .*\"$(git -C "$plugin" rev-parse HEAD)\"" "$lock"; then
      echo "$name is not at the locked commit" >&2
      status=1
    fi
  done

  return "$status"
}

case "${1:-}" in
  update)
    apt-get update -qq >/dev/null
    apt-get install -y -qq --no-install-recommends ca-certificates curl >/dev/null 2>&1
    curl -fsSL -o /tmp/archive.deb "https://packages.omakasui.org/omakasui-archive-keyring/$SUITE.deb"
    curl -fsSL -o /tmp/core.deb "https://core.omakasui.org/omakasui-core-archive-keyring/$SUITE.deb"
    apt-get install -y -qq /tmp/archive.deb /tmp/core.deb >/dev/null 2>&1
    apt-get update -qq >/dev/null

    apt-get install -y -qq --no-install-recommends "$package" >/dev/null 2>&1
    published="$(installed_version "$package")"

    apt-get install -y -qq --no-install-recommends "/debs/${package}_"*.deb >/dev/null 2>&1
    check "updates from $published" test "$(installed_version "$package")" != "$published"

    check "can compile the tree-sitter parsers" compiles_parsers

    if [[ -n $(installed_version omakasui-nvim) ]]; then
      check "omakasui-nvim can go" removable omakasui-nvim
      apt-get autoremove -y -qq >/dev/null 2>&1
    fi
    ;;

  offline)
    check "sets up the home" sets_up_home
    check "plugins at the locked commits, no file changed" plugins_are_clean
    check "starts with every plugin installed" starts_with_every_plugin

    apt-get purge -y -qq "$package" >/dev/null 2>&1
    check "leaves nothing behind" test ! -e "/usr/share/$package"
    check "still starts without the package" starts_with_every_plugin
    ;;

  *)
    echo "Usage: in-container.sh <update|offline>" >&2
    exit 2
    ;;
esac

if ((failures > 0)); then
  exit 1
fi
