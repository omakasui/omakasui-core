#!/bin/bash
# Stages both products and compares the result with the paths each one must
# ship: a renamed or forgotten file fails here before it reaches a system.

set -euo pipefail

package_dir="$(dirname -- "$(dirname -- "$(readlink -f -- "$0")")")"
work_dir="$(mktemp -d)"
trap 'rm -rf "$work_dir"' EXIT
failures=0

expected_paths() {
  local product="$1"

  cat <<EOF
etc/firefox/policies/policies.json
usr/lib/modprobe.d/$product-hid-apple.conf
usr/lib/sysctl.d/90-$product-file-watchers.conf
usr/lib/sysctl.d/90-$product-tcp-mtu-probing.conf
usr/lib/systemd/system.conf.d/10-$product-faster-shutdown.conf
usr/lib/systemd/system.conf.d/99-$product-nofile.conf
usr/lib/systemd/system/user@.service.d/10-$product-faster-shutdown.conf
usr/lib/systemd/user.conf.d/99-$product-nofile.conf
EOF

  if [[ $product == omakub ]]; then
    echo "etc/apt/preferences.d/$product-no-snapd"
  fi
}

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

  if diff <(expected_paths "$product" | sort) <(cd "$root" && find . -type f | sed 's|^\./||' | sort); then
    report "ok  " "$product: staged paths"
  else
    report "FAIL" "$product: staged paths"
  fi

  if grep -rqi omakasui "$root"; then
    report "FAIL" "$product: no omakasui in shipped files"
  else
    report "ok  " "$product: no omakasui in shipped files"
  fi

  # sysctl.d accepts only key=value lines and comments.
  if grep -hvE '^(#.*|[a-z0-9_.]+=[0-9]+)$' "$root"/usr/lib/sysctl.d/*.conf; then
    report "FAIL" "$product: sysctl.d syntax"
  else
    report "ok  " "$product: sysctl.d syntax"
  fi
done

if python3 -c 'import json, sys; json.load(open(sys.argv[1]))' "$package_dir/share/common/firefox/policies.json"; then
  report "ok  " "firefox policies are valid JSON"
else
  report "FAIL" "firefox policies are valid JSON"
fi

if ((failures > 0)); then
  echo "$failures failure(s)" >&2
  exit 1
fi
