# configs

`omakub-configs` and `omadeb-configs`: the default configuration of Omabuntu and Omadeb, as a package.

## Copied once, then the user's

The defaults live in `/usr/share/<product>-configs/home`, laid out as they go in home. `<product>-config-seed` copies each one where the file is missing. From then on the copy belongs to the user: updates never touch it, and removing the package leaves it working.

- **Stock files:** a file identical to the distribution's copy in `/etc/skel` (the stock `~/.bashrc`) counts as missing.
- **`--force`:** replaces existing files too, after a backup next to each one. The products use it for "refresh config".
- **New defaults:** a default added later reaches existing installs through a product migration, never by itself.

## Shell defaults, from the package

Bash is the exception, as in Omarchy: the defaults (environment, aliases, functions, prompt, tools) stay in `/usr/share/<product>-configs/bash`, in Omarchy's file layout, and improve with package updates. The copied `~/.bashrc` sources them, then the product's shell additions; the user's own lines go below and override them. With the package removed, `~/.bashrc` skips the missing file.

| Path | Notes |
| --- | --- |
| `.bashrc` | sources `/usr/share/<product>-configs/bash/rc`, then the product's shell additions |
| `.config/alacritty/alacritty.toml`, `.config/kitty/kitty.conf`, `.config/ghostty/config` | import the font and the theme from `~/.local/state/<product>/current` |
| `.config/tmux/tmux.conf`, `.config/git/config`, `.XCompose` | |
| `.config/zellij/config.kdl` | the `ansi` theme takes its colors from the terminal |
| `.config/btop/btop.conf`, `.config/starship.toml`, `.config/lazygit/config.yml`, `.config/fastfetch/config.jsonc` | |
| `.config/imv/config`, `.config/opencode/opencode.json` | |

## XDG layer

Prepended to `XDG_CONFIG_DIRS` and `XDG_DATA_DIRS` by `/usr/lib/environment.d/60-<product>-configs.conf`, and by `/etc/profile.d/<product>-configs.sh` for login shells. Files in home take precedence.

- `xdg/config`: `mimeapps.list` (default applications), `user-dirs.defaults` (no Desktop, Templates or Public folder), `xdg-terminals.list` (Alacritty first);
- `xdg/data`: desktop entries that replace or hide the distribution's ones, and the imv icon.

## Layout

```
bash/     the shell defaults, sourced from the package; compare with Omarchy's default/bash
home/     the defaults copied into home, written for Omabuntu
xdg/      the XDG layer
bin/      config-seed, installed as /usr/lib/<product>/bin/<product>-config-seed
lib/      environment.d and profile.d files
stage     the map from this tree to installed paths; Omadeb gets the same files with its names
```

## Tests

```bash
test/run.sh                                  # staged layout and seed, temporary HOME
test/container.sh [noble|resolute|trixie]    # install, seed, shell and git clean, then the same after removal
```
