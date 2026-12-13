#!/bin/bash
# Builds the packages for each suite and installs the product's Docker
# settings in a clean container with the Omakasui archives: dockerd accepts
# daemon.json, a 1.x system with the same file gets no conffile prompt,
# removal keeps the conffiles together and purge removes them.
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

installed() {
  dpkg -s "$1" >/dev/null 2>&1
}

valid_daemon_json() {
  dockerd --validate --config-file /etc/docker/daemon.json >/dev/null 2>&1
}

no_prompt_leftovers() {
  ! ls /etc/docker/*.dpkg-* /etc/systemd/resolved.conf.d/*.dpkg-* >/dev/null 2>&1
}

starts_at_boot() {
  test -e /etc/systemd/system/multi-user.target.wants/docker.service
}

starts_on_demand() {
  test -e /etc/systemd/system/sockets.target.wants/docker.socket && ! starts_at_boot
}

docker_package() {
  dpkg-query -W -f='${Package}\n' docker-ce docker.io 2>/dev/null | head -n 1
}

# The Docker package's own maintainer scripts must not turn the service back on.
reinstall_keeps_on_demand() {
  apt-get install -y -qq --reinstall "$(docker_package)" >/dev/null 2>&1
  starts_on_demand
}

apt-get update -qq >/dev/null
apt-get install -y -qq --no-install-recommends ca-certificates curl >/dev/null 2>&1
curl -fsSL -o /tmp/archive.deb "https://packages.omakasui.org/omakasui-archive-keyring/$SUITE.deb"
curl -fsSL -o /tmp/core.deb "https://core.omakasui.org/omakasui-core-archive-keyring/$SUITE.deb"
apt-get install -y -qq /tmp/archive.deb /tmp/core.deb >/dev/null 2>&1
apt-get update -qq >/dev/null

# A 1.x system: Docker installed first, and setup docker wrote the same
# daemon.json (on Omadeb since 1.5.6 without dns where resolved is missing).
apt-get install -y -qq --no-install-recommends docker.io >/dev/null 2>&1
if [[ $PRODUCT == omadeb ]]; then
  install -D -m 0644 /share/daemon-default-dns.json /etc/docker/daemon.json
else
  install -D -m 0644 /share/daemon.json /etc/docker/daemon.json
fi
check "Docker's own package starts it at boot" starts_at_boot

apt-get install -y -qq --no-install-recommends "/debs/$PRODUCT-docker_"*.deb >/dev/null 2>&1

check "installs with Docker from the distro" installed "$PRODUCT-docker"
check "same daemon.json takes no prompt" no_prompt_leftovers
check "dockerd accepts daemon.json" valid_daemon_json
check "starts on demand, not at boot" starts_on_demand
check "reinstalling Docker keeps it on demand" reinstall_keeps_on_demand

dns_dropin="/etc/systemd/resolved.conf.d/20-$PRODUCT-docker-dns.conf"

dropin_as_expected() {
  if [[ $PRODUCT == omadeb ]]; then
    test ! -e "$dns_dropin"
  else
    test -f "$dns_dropin"
  fi
}

apt-get remove -y -qq "$PRODUCT-docker" >/dev/null 2>&1
check "remove keeps daemon.json" test -f /etc/docker/daemon.json
check "remove keeps the DNS listener where it ships" dropin_as_expected

apt-get purge -y -qq "$PRODUCT-docker" >/dev/null 2>&1
check "purge removes the conffiles" test ! -e /etc/docker/daemon.json -a ! -e "$dns_dropin"

exit "$failures"
EOF
}

status=0
for suite in "${suites[@]}"; do
  run_suite "$suite" || status=1
done
exit "$status"
