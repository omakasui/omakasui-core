#!/bin/bash
# Builds the packages for each suite, updates a system that has the published
# ones and generates the images of a small theme.
#
#   test/container.sh            all suites
#   test/container.sh noble      one suite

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

run_suite() {
  local suite="$1"
  local product="${PRODUCT[$suite]}"
  local debs="$work_dir/debs-$suite"

  docker build -q --build-arg BASE_IMAGE="${IMAGE[$suite]}" --build-arg SUITE="$suite" \
    --output "type=local,dest=$debs" "$package_dir" >/dev/null || return 1

  docker run --rm -i -v "$debs:/debs:ro" -e SUITE="$suite" -e PRODUCT="$product" \
    "${IMAGE[$suite]}" bash <<'CONTAINER'
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive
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

apt-get update -qq >/dev/null
apt-get install -y -qq --no-install-recommends ca-certificates curl >/dev/null 2>&1
curl -fsSL -o /tmp/archive.deb "https://packages.omakasui.org/omakasui-archive-keyring/$SUITE.deb"
curl -fsSL -o /tmp/core.deb "https://core.omakasui.org/omakasui-core-archive-keyring/$SUITE.deb"
apt-get install -y -qq /tmp/archive.deb /tmp/core.deb >/dev/null 2>&1
apt-get update -qq >/dev/null

command="$PRODUCT-devtools"
completion="/usr/share/bash-completion/completions/$command"

installed_version() {
  dpkg-query -W -f='${Version}' "$1" 2>/dev/null
}

owned_by() {
  [[ $(dpkg-query -S "$2" | cut -d: -f1) == "$1" ]]
}

removable() {
  local plan

  plan="$(apt-get autoremove -s)"
  grep -q "^Remv $1 " <<<"$plan"
}

apt-get install -y -qq --no-install-recommends "$command" >/dev/null 2>&1
published="$(installed_version "$command")"

apt-get install -y -qq --no-install-recommends "/debs/${command}_"*.deb >/dev/null 2>&1
check "updates from $published" test "$(installed_version "$command")" != "$published"
check "takes over the completion" owned_by "$command" "$completion"
check "omakasui-devtools can go" removable omakasui-devtools

apt-get autoremove -y -qq >/dev/null 2>&1
check "the completion stays" test -f "$completion"
check "the metadata is valid" "$command" commands --check

mkdir -p /themes/sample
printf 'accent = "#88c0d0"\nbackground = "#2e3440"\n' >/themes/sample/colors.toml
convert -size 40x20 xc:white /tmp/logo.png

"$command" theme generate logo /themes /tmp/logo.png >/dev/null
check "generates the logo" test -s /themes/sample/unlock.png

"$command" theme generate bootloader /themes >/dev/null
check "generates the boot screen" test "$(identify -format '%wx%h' /themes/sample/bootloader.png)" = 800x600

apt-get purge -y -qq "$command" >/dev/null 2>&1
check "leaves nothing behind" test -z "$(find /usr -name "*$PRODUCT-devtools*" -not -path '/usr/share/doc/*')"

exit "$((failures > 0))"
CONTAINER
}

status=0
for suite in "${suites[@]}"; do
  run_suite "$suite" || status=1
done
exit "$status"
