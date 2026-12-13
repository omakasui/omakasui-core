#!/bin/bash
# Runs the tests that need no extra software: the staged layout and the seed
# command. test/container.sh installs the packages in clean containers.

set -euo pipefail

test_dir="$(dirname -- "$(readlink -f -- "$0")")"

"$test_dir/structure.sh"
"$test_dir/seed.sh"
