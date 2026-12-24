# core-archive-keyring

`omakasui-core-archive-keyring`: the key and the APT source of `core.omakasui.org`. The only package here with Omakasui in its name, because both products use it.

| File | Installed as |
| --- | --- |
| `omakasui-core.gpg.key` | `/usr/share/keyrings/omakasui-core.gpg`; the build fails if the fingerprint is not the one in `debian/rules` |
| `debian/omakasui-core.sources.in` | `/etc/apt/sources.list.d/omakasui-core.sources`, with the suite and the product of the system it is built on |

The source is a conffile: whoever moves to the `dev` channel edits it, and updates keep it. Changing the template makes dpkg ask everyone who did.

It recommends `omakasui-archive-keyring`, the keyring of `packages.omakasui.org`: some packages of the products need software from there.

## Tests

```bash
test/container.sh [noble|resolute|trixie]    # new install, update from the published package on stable and dev
```
