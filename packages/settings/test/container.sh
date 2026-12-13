#!/bin/bash
# Builds the packages for each suite and installs the product's settings in a
# clean container with the Omakasui archives: the drop-ins land, a 1.x system
# with the same Firefox policies gets no conffile prompt, removal and purge
# leave nothing behind.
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
    --output "type=local,dest=$debs" "$package_dir" >/dev/null

  docker run --rm -i -v "$debs:/debs:ro" -v "$package_dir/share:/share:ro" \
    -e SUITE="$suite" -e PRODUCT="$product" "${IMAGE[$suite]}" bash <<'EOF'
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

# An identical unowned copy, as a hand-made setup leaves, must not prompt.
install -D -m 0644 /share/common/firefox/policies.json /etc/firefox/policies/policies.json

apt-get install -y -qq --no-install-recommends "/debs/$PRODUCT-settings_"*.deb >/dev/null 2>&1

installed() {
  dpkg -s "$1" >/dev/null 2>&1
}

check "installs with its Depends" installed "$PRODUCT-settings"
check "sysctl drop-ins in /usr/lib" test -f "/usr/lib/sysctl.d/90-$PRODUCT-file-watchers.conf"
check "systemd manager drop-ins in /usr/lib" test -f "/usr/lib/systemd/system.conf.d/99-$PRODUCT-nofile.conf"
check "same Firefox policies take no prompt" bash -c '! ls /etc/firefox/policies/*.dpkg-* 2>/dev/null'
check "Firefox policies are a conffile" grep -q /etc/firefox/policies/policies.json "/var/lib/dpkg/info/$PRODUCT-settings.conffiles"

if [[ $PRODUCT == omakub ]]; then
  policy="$(apt-cache policy snapd)"
  check "snapd has no candidate" grep -q 'Candidate: (none)' <<<"$policy"
fi

apt-get purge -y -qq "$PRODUCT-settings" >/dev/null 2>&1
leftovers="$(find /usr/lib /etc -name "*$PRODUCT*" 2>/dev/null | grep -v -e omakasui -e /var/lib/dpkg || true)"
check "purge leaves nothing" test -z "$leftovers"

exit "$failures"
EOF
}

status=0
for suite in "${suites[@]}"; do
  run_suite "$suite" || status=1
done
exit "$status"
