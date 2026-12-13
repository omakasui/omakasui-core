# docker

`omakub-docker` and `omadeb-docker`: Docker settings as a package, in place of the `sudo tee` calls of `setup docker`.

| File | Does |
| --- | --- |
| `/etc/docker/daemon.json` | Logs capped at 5 × 10 MB; on Omabuntu, container DNS through the host |
| `/etc/systemd/resolved.conf.d/20-omakub-docker-dns.conf` | Omabuntu only: the resolved stub listener that DNS points at |

On Omabuntu container DNS goes through the host's resolver so that VPNs and split DNS keep working: with only `127.0.0.53` in the host's `resolv.conf`, Docker would fall back to public resolvers. Both files are conffiles: `apt remove` keeps them together, `apt purge` removes both, so containers never point at a listener that is gone.

Debian runs without systemd-resolved by default, so Omadeb leaves container DNS to Docker, which copies the host's `resolv.conf`. From 0.1.1 `omadeb-docker` no longer ships the resolved drop-in and removes it on upgrade.

Depends on `docker-ce`, or `docker.io` when Docker's own archive is not set up.

## Starting and access

- On first install Docker starts on demand: `docker.socket` is enabled and `docker.service` disabled, so the boot no longer waits for `network-online.target`. Containers with a restart policy come back at the first `docker` call. Later changes by the admin are kept.
- Nobody is added to the `docker` group, which is root-equivalent: any process in it can mount `/` into a container. Docker runs through `sudo`, and the product's launchers go through polkit. `<product> setup sudoless-docker` adds the user, behind a warning.
- No rootless daemon: it needs per-user setup and breaks low ports and some tools.

## Tests

```bash
test/run.sh                  # staged paths, daemon.json and the DNS listener agree
test/container.sh [suite]    # dockerd accepts the config, no prompt on 1.x files,
                             # on demand after install and after reinstalling Docker,
                             # remove and purge
```
