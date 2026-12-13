# packages

Omakasui's own packages, designed for the ecosystem.

| Folder | Packages | What it is |
| --- | --- | --- |
| [`configs/`](packages/configs/) | `omakub-configs`, `omadeb-configs` | Default configuration copied into home once, the shell defaults and the XDG layer |
| [`settings/`](packages/settings/) | `omakub`, `omadeb`, `omakub-settings`, `omadeb-settings`, transitional `-base` | Metapackages and the system settings as drop-ins |
| [`docker/`](packages/docker/) | `omakub-docker`, `omadeb-docker` | Docker daemon settings |
| [`gnome/`](packages/gnome/) | `omakub-gnome`, `omadeb-gnome` | Desktop module (provisional: dependencies only) |
| [`gdm/`](packages/gdm/) | `omakub-gdm`, `omadeb-gdm` | Login module (provisional: dependencies only) |
| [`plymouth/`](packages/plymouth/) | `omakub-plymouth`, `omadeb-plymouth` | Boot module (provisional: dependencies only) |

Rules every package follows: [PACKAGING.md](PACKAGING.md).

## Build and test

```bash
tools/lint configs                               # packaging rules
packages/configs/test/run.sh                     # unit tests, no extra software
packages/configs/test/container.sh trixie        # build, install and check against the real apps
docker build --build-arg BASE_IMAGE=ubuntu:24.04 --build-arg SUITE=noble \
  --output type=local,dest=out packages/configs  # .deb files for one suite
tools/check-deps noble out/*.deb                 # every Depends and Recommends resolves on the suite
```

CI runs the same steps for every changed package, on noble, resolute and trixie.

## Product drift

Omabuntu and Omadeb live in their own repos. `tools/product-diff` compares two checkouts with the product names made equal and fails on any difference that [`tools/product-diff.allow`](tools/product-diff.allow) does not list with its reason. A workflow runs it daily on the `dev` and `rc` branches of both, and on demand on any branch.

```bash
tools/product-diff ../omabuntu ../omadeb
```

