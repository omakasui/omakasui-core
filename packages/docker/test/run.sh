#!/bin/bash
# Stages both products and compares the result with the paths each one must
# ship, then checks that daemon.json and the resolved drop-in agree (Omabuntu)
# and that Omadeb's daemon.json leaves container DNS to Docker.

set -euo pipefail

package_dir="$(dirname -- "$(dirname -- "$(readlink -f -- "$0")")")"
work_dir="$(mktemp -d)"
trap 'rm -rf "$work_dir"' EXIT
failures=0

report() {
  local status="$1"
  local name="$2"

  echo "$status $name"
  if [[ $status != ok* ]]; then
    failures=$((failures + 1))
  fi
}

for product in omakub omadeb; do
  root="$work_dir/$product"
  "$package_dir/stage" "$product" "$root"

  expected="etc/docker/daemon.json"
  if [[ $product == omakub ]]; then
    expected="$expected
etc/systemd/resolved.conf.d/20-$product-docker-dns.conf"
  fi

  if diff <(echo "$expected") <(cd "$root" && find . -type f | sed 's|^\./||' | sort); then
    report "ok  " "$product: staged paths"
  else
    report "FAIL" "$product: staged paths"
  fi

  dns="$(python3 -c 'import json, sys; print(json.load(open(sys.argv[1])).get("dns", [""])[0])' "$root/etc/docker/daemon.json")"
  if [[ $product == omadeb ]]; then
    if [[ -z $dns ]]; then
      report "ok  " "$product: containers keep Docker's DNS"
    else
      report "FAIL" "$product: containers keep Docker's DNS"
    fi
  elif grep -qx "DNSStubListenerExtra=$dns" "$root/etc/systemd/resolved.conf.d/20-$product-docker-dns.conf"; then
    report "ok  " "$product: container DNS has a stub listener"
  else
    report "FAIL" "$product: container DNS has a stub listener"
  fi
done

if ((failures > 0)); then
  echo "$failures failure(s)" >&2
  exit 1
fi
