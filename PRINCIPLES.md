# Principles

The rules for developing these packages. How one is written is in [PACKAGING.md](PACKAGING.md).

1. **Only what is ours.** Configuration, settings, themes, metapackages and keyrings. Software by other authors does not belong here.
2. **Neovim is the only exception.** LazyVim ships with its plugins included, so it keeps its own build and package. There will be no others.
3. **Dotfiles go in `configs`.** Never in a package of their own.
4. **Defaults, never impositions.** A package brings default values. What the user configured always wins.
5. **Every package can be removed.** The system and the other packages keep working without it.
6. **Write an app only when nothing else does the job.** If it grows a life of its own, it moves to its own repo and only the recipe stays.
7. **Open source only.** No proprietary code, not even in part.
8. **Credit what you take.** `debian/copyright` names the author and the licence of every file that comes from another project.
9. **Standard tools first.** What debhelper, apt, systemd or GitHub Actions already do is not rewritten here.
10. **Nothing goes out untested.** Every package builds and passes its tests on every suite before it is published.
