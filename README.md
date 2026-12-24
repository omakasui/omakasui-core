# omakasui-core

Omakasui's own packages, designed for the ecosystem.

| Folder | Packages | What it is |
| --- | --- | --- |
| [`configs/`](packages/configs/) | `omakub-configs`, `omadeb-configs` | Default configuration copied into home once, the shell defaults and the XDG layer |
| [`settings/`](packages/settings/) | `omakub`, `omadeb`, `omakub-settings`, `omadeb-settings`, transitional `-base` | Metapackages and the system settings as drop-ins |
| [`docker/`](packages/docker/) | `omakub-docker`, `omadeb-docker` | Docker daemon settings |
| [`nvim/`](packages/nvim/) | `omakub-nvim`, `omadeb-nvim` | LazyVim with the products' config and the plugins already downloaded |
| [`gnome/`](packages/gnome/) | `omakub-gnome`, `omadeb-gnome` | Desktop module (provisional: dependencies only) |
| [`gdm/`](packages/gdm/) | `omakub-gdm`, `omadeb-gdm` | Login module (provisional: dependencies only) |
| [`plymouth/`](packages/plymouth/) | `omakub-plymouth`, `omadeb-plymouth` | Boot module (provisional: dependencies only) |
| [`walker/`](packages/walker/) | `omakub-walker`, `omadeb-walker` | Launcher module: Walker and its Elephant providers |
| [`devtools/`](packages/devtools/) | `omakub-devtools`, `omadeb-devtools` | Tools for who works on the products |
| [`core-archive-keyring/`](packages/core-archive-keyring/) | `omakasui-core-archive-keyring` | Key and APT source of `core.omakasui.org` |

What belongs here: [PRINCIPLES.md](PRINCIPLES.md). Rules every package follows: [PACKAGING.md](PACKAGING.md).

## Build and test

```bash
tools/lint configs                               # packaging rules
packages/configs/test/run.sh                     # unit tests, no extra software
packages/configs/test/container.sh trixie        # build, install and check against the real apps
docker build --build-arg BASE_IMAGE=ubuntu:24.04 --build-arg SUITE=noble \
  --output type=local,dest=out packages/configs  # .deb files for one suite
tools/check-deps noble out/*.deb                 # every Depends and Recommends resolves on the suite
```

CI runs the same steps for every changed package, on noble, resolute and trixie. A change to the shared tooling checks every package and builds one; `tools/rebuild --all` builds them all in CI, without publishing.

## Archive

The packages reach users through the APT archive of [`archive.yml`](archive.yml), `core.omakasui.org`, with a folder per product (`/omabuntu`, `/omadeb`). Every suite also has a `-dev` twin, which holds the stable packages with the dev ones over them. All of it lives in this repo:

- **The `.deb` files** are assets of the releases, one release per package version.
- **The index and the signed metadata** are the `archive` branch, which GitHub Pages serves. Only CI writes it.
- **[`worker/`](worker/)**, a Cloudflare Worker in front of Pages, redirects the pool paths to the release assets, and `/omakasui-core-archive-keyring/<suite>.deb`, the address installers download first, to the suite's stable keyring. The Worker workflow deploys it, by hand.

How it changes:

- **Publish:** on main, CI releases every new version and puts it on the dev channel.
- **Promote, remove:** the Archive workflow, by hand. A product release promotes its packages from dev to stable.
- **Safe updates:** files are released before the index that lists them. Indexes are also kept by hash (`Acquire-By-Hash`) for two days after they are replaced, so a client that updates during a publication still finds what it read. A version, once published, cannot change content.

`tools/archive` does it on a checkout of the branch, and `tools/test/archive.sh` runs a whole cycle in a local copy, behind the real Worker, with apt in noble, resolute and trixie containers:

```bash
git worktree add ../archive archive
tools/archive add ../archive ubuntu2404 dev configs/v0.4.0 out/*.deb   # assets of that release
tools/archive build ../archive                                         # Packages, by-hash, Release; --sign in CI
```

## Product drift

Omabuntu and Omadeb live in their own repos. `tools/product-diff` compares two checkouts with the product names made equal and fails on any difference that [`tools/product-diff.allow`](tools/product-diff.allow) does not list with its reason. A workflow runs it daily on the `dev` and `rc` branches of both, and on demand on any branch.

```bash
tools/product-diff ../omabuntu ../omadeb
```

## Credits

`nvim/` is built on [LazyVim](https://github.com/LazyVim/LazyVim), under the Apache License 2.0, and ships its plugins, each under its own licence. Many of the defaults in `configs/` come from [Omarchy](https://github.com/omacom/omarchy) and [Omakub](https://github.com/omacom/omakub), under the MIT License.

The `debian/copyright` of every package names the authors, licence and source of what it includes.
