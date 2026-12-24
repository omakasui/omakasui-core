#!/bin/bash
# Builds the keyring for each suite and installs it in clean containers: alone,
# over the published one, and over the published one moved to the dev channel.
#
#   test/container.sh            all suites
#   test/container.sh noble      one suite

set -euo pipefail

package_dir="$(dirname -- "$(dirname -- "$(readlink -f -- "$0")")")"
work_dir="$(mktemp -d)"
trap 'rm -rf "$work_dir"' EXIT

declare -A IMAGE=([noble]=ubuntu:24.04 [resolute]=ubuntu:26.04 [trixie]=debian:trixie)

suites=("$@")
if ((${#suites[@]} == 0)); then
  suites=(noble resolute trixie)
fi

run_case() {
  local suite="$1"
  local case="$2"

  docker run --rm -i -v "$work_dir/debs-$suite:/debs:ro" -e SUITE="$suite" -e CASE="$case" \
    "${IMAGE[$suite]}" bash <<'CONTAINER'
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive
failures=0
keyring=omakasui-core-archive-keyring
source_file=/etc/apt/sources.list.d/omakasui-core.sources

check() {
  local name="$1"
  shift

  if "$@"; then
    echo "$SUITE | $CASE | $name | ok"
  else
    echo "$SUITE | $CASE | $name | FAIL"
    failures=$((failures + 1))
  fi
}

installs_alone() {
  dpkg -i "/debs/$keyring"_*.deb >/dev/null
}

updates_without_prompt() {
  apt-get install -y -qq "/debs/$keyring"_*.deb </dev/null >/dev/null 2>&1
}

apt_reads_core() {
  local log

  log="$(apt-get update 2>&1)"
  ! grep -qE '^(W|E|Err):?' <<<"$log" && grep -q 'core.omakasui.org' <<<"$log"
}

keeps_extras_keyring() {
  local plan

  plan="$(apt-get autoremove -s)"
  ! grep -q '^Remv omakasui-archive-keyring ' <<<"$plan"
}

apt-get update -qq >/dev/null
apt-get install -y -qq --no-install-recommends ca-certificates curl >/dev/null 2>&1

if [[ $CASE == alone ]]; then
  check "installs without the other keyring" installs_alone
  check "apt reads core.omakasui.org" apt_reads_core
  exit "$((failures > 0))"
fi

curl -fsSL -o /tmp/archive.deb "https://packages.omakasui.org/omakasui-archive-keyring/$SUITE.deb"
curl -fsSL -o /tmp/core.deb "https://core.omakasui.org/$keyring/$SUITE.deb"
dpkg -i /tmp/archive.deb /tmp/core.deb >/dev/null
# As on an installed system, where only the core keyring was asked for.
apt-mark auto omakasui-archive-keyring >/dev/null

if [[ $CASE == dev ]]; then
  sed -i "s/^Suites: .*/Suites: $SUITE-dev/" "$source_file"
fi

before="$(cat "$source_file")"
check "updates without a prompt" updates_without_prompt
check "keeps the source as it was" test "$(cat "$source_file")" = "$before"
check "leaves no other version of the source" test -z "$(find /etc/apt -name '*.dpkg-*' -o -name '*.bak')"
check "keeps the keyring of the extras" keeps_extras_keyring
check "apt reads core.omakasui.org" apt_reads_core

exit "$((failures > 0))"
CONTAINER
}

status=0
for suite in "${suites[@]}"; do
  docker build -q --build-arg BASE_IMAGE="${IMAGE[$suite]}" --build-arg SUITE="$suite" \
    --output "type=local,dest=$work_dir/debs-$suite" "$package_dir" >/dev/null

  for case in alone stable dev; do
    run_case "$suite" "$case" || status=1
  done
done
exit "$status"
