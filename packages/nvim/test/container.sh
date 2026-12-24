#!/bin/bash
# Builds the packages for each suite and updates a system that has the
# published ones. Then sets Neovim up in home and starts it without network:
# every plugin must be there, clean and at the locked commit.
#
#   test/container.sh            all suites
#   test/container.sh noble      one suite

set -euo pipefail

test_dir="$(dirname -- "$(readlink -f -- "$0")")"
package_dir="$(dirname -- "$test_dir")"
work_dir="$(mktemp -d)"
containers=()

cleanup() {
  if ((${#containers[@]} > 0)); then
    docker rm -f "${containers[@]}" >/dev/null
  fi
  rm -rf "$work_dir"
}
trap cleanup EXIT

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
  local container="omakasui-nvim-test-$suite-$$"

  docker build -q --build-arg BASE_IMAGE="${IMAGE[$suite]}" --build-arg SUITE="$suite" \
    --output "type=local,dest=$debs" "$package_dir" >/dev/null || return 1

  docker run -d --name "$container" -v "$debs:/debs:ro" -v "$test_dir:/test:ro" \
    -e SUITE="$suite" -e PRODUCT="$product" "${IMAGE[$suite]}" sleep infinity >/dev/null
  containers+=("$container")

  docker exec "$container" bash /test/in-container.sh update || return 1
  docker network disconnect bridge "$container"
  docker exec "$container" bash /test/in-container.sh offline
}

status=0
for suite in "${suites[@]}"; do
  run_suite "$suite" || status=1
done

if ((status > 0)); then
  exit 1
fi
