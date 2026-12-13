# settings

`omakub-settings` and `omadeb-settings`: the system settings of Omabuntu and Omadeb as drop-ins, independent of the desktop. Also builds the `omakub` and `omadeb` metapackages and the transitional `omakub-base` and `omadeb-base`.

## Packages

| Package | Depends | Recommends |
| --- | --- | --- |
| `omakub`, `omadeb` | `-settings`, `-gnome \| -desktop` | `-configs`, `-docker`, `-gdm \| -login`, `-plymouth` |
| `omakub-settings`, `omadeb-settings` | nothing beyond dpkg | nothing |
| `omakub-base`, `omadeb-base` | `-settings`: transitional, can be removed | nothing |

Apps and tools are not dependencies: the product installs them from its own list (`install/<product>-base.packages`), as Omarchy does, so an app removed by the user stays removed.

Recommends install by default and can be removed one by one without removing the product. The GNOME packages live in `-gnome`.

## System files

Drop-ins in `/usr/lib`, so a file of the same name in `/etc` still wins:

| File | Does |
| --- | --- |
| `systemd/system.conf.d/10-<product>-faster-shutdown.conf`, `system/user@.service.d/…` | 5 s stop timeout |
| `systemd/{system,user}.conf.d/99-<product>-nofile.conf` | 65536 open files |
| `sysctl.d/90-<product>-file-watchers.conf` | 524288 inotify watches |
| `sysctl.d/90-<product>-tcp-mtu-probing.conf` | TCP MTU probing, against hanging SSH sessions |
| `modprobe.d/<product>-hid-apple.conf` | Function keys first on Apple-layout keyboards |

Conffiles in `/etc`, because the programs read nothing else:

- `/etc/firefox/policies/policies.json`: Wayland and hardware video decoding defaults;
- `/etc/apt/preferences.d/omakub-no-snapd` (Omabuntu only): keeps apt from installing snapd again.

## Not in this package

- The AI skill: it documents the product's commands, so it ships with them.
- `Prompt=never` for Ubuntu release upgrades: `/etc/update-manager/release-upgrades` is a conffile of `ubuntu-release-upgrader-core`, so the product keeps setting it.
- The sudoers rule for `asdcontrol`: it names the user.

## Tests

```bash
test/run.sh                  # staged paths per product
test/container.sh [suite]    # install, conffile with no prompt, snapd pin, purge
../../tools/check-deps <suite> <debs>   # every Depends and Recommends resolves
```
