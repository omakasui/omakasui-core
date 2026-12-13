#!/bin/bash
# Shape of the staged packages: Omadeb gets the Omabuntu files with its own
# names, and nothing installed carries the organization's name.

set -euo pipefail

# shellcheck source=lib.sh
source "$(dirname -- "$(readlink -f -- "$0")")/lib.sh"

omakub_root="$(stage_product omakub)"
omadeb_root="$(stage_product omadeb)"

test_both_products_get_every_default() {
  local file
  local relative

  while IFS= read -r file; do
    relative="${file#"$package_dir/home/"}"
    assert_file "$omakub_root/usr/share/omakub-configs/home/$relative"
    assert_file "$omadeb_root/usr/share/omadeb-configs/home/$relative"
  done < <(find "$package_dir/home" -type f)
}

test_both_products_get_the_shell_defaults() {
  assert_file "$omakub_root/usr/share/omakub-configs/bash/rc"
  assert_file "$omadeb_root/usr/share/omadeb-configs/bash/rc"
  assert_contains "$omadeb_root/usr/share/omadeb-configs/home/.bashrc" "/usr/share/omadeb-configs/bash/rc"
}

test_omadeb_carries_no_omabuntu_name() {
  assert_equals "$(grep -rlE 'omakub|OMAKUB|Omabuntu' "$omadeb_root" | wc -l)" "0"
}

test_seed_command_and_environment_are_installed() {
  assert_file "$omakub_root/usr/lib/omakub/bin/omakub-config-seed"
  assert_file "$omadeb_root/usr/lib/omadeb/bin/omadeb-config-seed"
  assert_contains "$omadeb_root/usr/lib/environment.d/60-omadeb-configs.conf" "/usr/share/omadeb-configs/xdg/config"
  assert_contains "$omadeb_root/etc/profile.d/omadeb-configs.sh" "/usr/share/omadeb-configs/xdg"
}

test_no_organisation_name_is_installed() {
  assert_equals "$(grep -rli omakasui "$omakub_root" "$omadeb_root" | wc -l)" "0"
  assert_equals "$(find "$omakub_root" "$omadeb_root" -iname '*omakasui*' | wc -l)" "0"
}

run_tests structure
