# nvim

`omakub-nvim` and `omadeb-nvim`: LazyVim with the products' config and every plugin already downloaded, so Neovim works at the first start, without network too.

`<product>-setup-nvim` copies config and plugins into home. From then on the copy is the user's, updates included.

The tree-sitter parsers are the exception: LazyVim downloads and compiles them at the first start, so the packages depend on a C compiler.

It is the only configuration with a package of its own ([PRINCIPLES.md](../../PRINCIPLES.md)): the plugins are downloaded while building.

## Layout

```
config/          what we add to the LazyVim starter, and lazy-lock.json
build-payload    starter + config + the locked plugins
bin/             setup-nvim, installed as /usr/lib/<product>/bin/<product>-setup-nvim
stage            the map from this tree to installed paths; Omadeb gets the same files with its names
```

## Updating the plugins

`config/lazy-lock.json` decides what goes in: the build installs those commits and fails if one is missing. To update, run `:Lazy update` in a Neovim set up by the package, copy its `~/.config/nvim/lazy-lock.json` here and raise the version. A new plugin also goes in `debian/copyright`, with its author and licence.

## Tests

```bash
test/run.sh                                  # staged layout and setup-nvim, temporary HOME
test/container.sh [noble|resolute|trixie]    # update from the published packages, setup, start without network
```
