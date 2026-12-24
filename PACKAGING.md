# Packaging

How Omakasui builds its own packages for Omabuntu (`omakub`) and Omadeb (`omadeb`). This file is the contract every package in this repo follows. `tools/lint` checks rules 1 to 5. The reasoning behind each rule lives in the Omabuntu/Omadeb 2.0 technical sheet.

## Direction

- **The products become apt-based.** Over the 2.x series the product turns into packages plus a per-user first run, as Omarchy 4.x did. The git checkout stays only for the dev channel.
- **The core does not depend on a desktop.** Modules sit on three separate axes: boot (`-plymouth`), login (`-gdm`) and desktop (`-gnome`, the default). Each is optional and replaceable. The core never calls gsettings, dconf, gdm or plymouth directly, and it works with no module installed.
- **Omakase, never a cage.**
  - Users get the defaults once; from then on their files are theirs.
  - Users who customize always win.
  - Removing a package never breaks the product or the session.
- **Thin products.** Anything both products share lives in a package here, so Omabuntu and Omadeb differ only where the distros do.
- **One user per machine.** System overrides (drop-ins, `XDG_CONFIG_DIRS`, profile.d) are the defaults for every account. A second user works, but has no separate defaults.
- **Package only what the distro lacks or ships too old.** Third-party software goes to apt-packages under its upstream name.

## Rules

### 1. Names

Omakasui appears only in repos and in the Debian `Source:` field. An installed system carries product names only:

- packages `omakub-X` and `omadeb-X`;
- paths `/usr/{lib,share}/<product>-X`;
- in home, `~/.config/<product>` and `~/.local/state/<product>`.

No shared payload is installed: one source builds one binary package per product. The only exception is `omakasui-core-archive-keyring`.

### 2. Commands

Commands live in `/usr/lib/<product>/bin/<product>-X`, the plugin folder that the dispatcher reads and that is on PATH. Their metadata (`# omakub:` or `# omadeb:`) is written in the installed file. Sources use `# omakub:`, and the build rewrites it for Omadeb.

### 3. Versions

- `debian/changelog` is the only source. On main, CI releases every package whose version has no `<pkg>/vX.Y.Z` tag yet:
  - it builds the package for its suites, even when nothing else changed;
  - it creates the tag and a GitHub release with the `.deb` files of each suite's product;
  - it publishes them to the archive on the dev channel, where they wait for promotion to stable (the Archive workflow).
- To ship a change, add a changelog entry: changes under an already released version are built and tested, never published.
- The built `Version` is `X.Y.Z+<suite>`, with no revision, because format 3.0 (native) rejects one. The suite suffix is added at build time and never committed.
- An epoch stays only where one is already published (nvim, zellij).

### 4. Package layout

```
packages/<pkg>/
  bin/ lib/ share/ test/      sources
  debian/                     control, changelog, rules, copyright, source/format
  package.yml                 type, suites to build for
  Dockerfile                  build for one suite: BASE_IMAGE and SUITE arguments
  README.md
```

The distros of `package.yml` are those of [`archive.yml`](archive.yml), which maps each one to a suite of the archive.

- Format 3.0 (native), `debhelper-compat (= 13)`, `dh $@`.
- Maintainer: `Luca Pattocchio <omakasui@lucapattocchio.dev>`.
- Files map to each product either through a `debian/<product>-X.install` or, when files are renamed per product, through a `stage` script called by `debian/rules`. Either way there is one map, and the tests use it.
- CI builds the changed packages for noble, resolute and trixie.

### 5. Home and system

- Maintainer scripts (`postinst` and the rest) never touch `$HOME`.
- System changes use Debian mechanisms:
  - conffiles and drop-ins in `/usr/lib` (`systemd`, `sysctl.d`, `modprobe.d`);
  - XDG system folders;
  - `update-alternatives` without `--set`;
  - dpkg triggers.

  Never overwrite another package's conffile. The one exception is the Omadeb plymouth theme: it is set with `plymouth-set-default-theme` only when the distro theme is active, and restored on removal.
- Per-user setup is idempotent, offers `--yes` and `--dry-run`, and backs files up to `~/.local/state/<product>/backups/`.

### 6. Theme boundary

`~/.local/state/<product>/current/theme/` is the only interface between themes and configs, and its file names are listed. `current/font/` is the same for the font chosen with `<product>-font-set`: one file per terminal. The path is literal because static imports do not expand variables. With a different `XDG_STATE_HOME`, the product creates a symlink. The compatibility link `~/.config/<product>/current` stays for the whole 2.x series.

### 7. Defaults

- **Dotfiles are copied once.** `<product>-config-seed` copies a default into home where the file is missing; the copy is then the user's, and updates never touch it. A default added later reaches existing installs through a product migration. The shell defaults are the exception, as in Omarchy: `~/.bashrc` sources them from the package, so updates improve them.
- **System-wide defaults go through XDG.** Default applications, user directories, the default terminal and desktop entries live in the `XDG_CONFIG_DIRS` and `XDG_DATA_DIRS` layer, which files in home override.
- No other includes of package files from home, no environment generators: a home must keep working with the package removed (`~/.bashrc` skips the missing shell defaults).

### 8. Modules and extension points

- **Single-provider actions:** `<product>-de <action>`, resolved through `XDG_CURRENT_DESKTOP` to `/usr/lib/<product>/de/<desktop>/<action>`.
- **Events:** `<product>-hook <event>` runs `/usr/lib/<product>/hooks/<event>.d/*` (modules) first, then `~/.config/<product>/hooks/<event>.d/*` (the user).
- **Menu:** walker shows `/usr/share/<product>/menu.d/*.jsonc` and `~/.config/<product>/extensions/<product>-menu.jsonc`, keyed by dotted ids. Reusing an id overrides the entry.
- **Virtual packages:** `<product>-desktop` and `<product>-login`.
- Actions and events come from real uses, never invented ahead.

### 9. XDG folders

| Folder | Holds |
| --- | --- |
| `~/.config/<product>/` | Only what the user writes: `themes/`, `themed/`, `hooks/`, `extensions/`, branding overrides |
| `~/.local/state/<product>/` | `current/`, `toggles/`, `migrations/`, `backups/`, logs, markers |
| `~/.cache/<product>/` | Anything that can be regenerated |
| `/usr/share/<product>*` | Product assets, branding included |
| Standard paths | User data, such as web apps in `~/.local/share/applications/` |

## Taking from Omarchy 4.x

Patterns, not files. A pattern is rewritten natively for apt and systemd, with as few lines as possible, and only when it solves a documented risk. Omarchy commands depend on `omarchy-i18n`, the Quickshell shell, `omarchy-security-functions` and pacman, so none is imported as is.

## Bringing a package in

1. Import the old repo's history into the package folder; nothing outside it changes.
2. Once the monorepo publishes the package, the old repo is **moving**: a last commit replaces its README with a notice (where it lives now, what stays valid there, such as packages already published), its GitHub description becomes "Moved to omakasui/omakasui-packages/<dir>", and open issues and pull requests are closed or moved.
3. Once no build, workflow or installer uses it (grep omabuntu, omadeb and the workflows), the repo is **archived**.
