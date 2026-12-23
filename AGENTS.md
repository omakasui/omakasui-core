# Agents

Rules for coding agents working in this repo. Read first [PRINCIPLES.md](PRINCIPLES.md), what belongs here, and [PACKAGING.md](PACKAGING.md), the contract for every package.

## Never

- Commit, push, tag or open pull requests without the maintainer's approval. When a task is done, propose how to split the commits and wait.
- Add `Co-Authored-By` or any other attribution to commits.
- Run a test or a manual try against the real home: use `HOME=$(mktemp -d)` or a container.
- Put `omakasui` in an installed path, a binary package name or a file in home (rule 1).
- Write to `$HOME` from a maintainer script, or overwrite another package's conffile (rule 5).

## Style

- Bash: `#!/bin/bash`, two-space indentation, `[[ ]]` for string and file tests, `(( ))` for numbers.
- Descriptive names, focused functions, blank lines between steps. No dense one-liners.
- Comments say why, not what. No history in comments.
- Docs, commit messages and code are in English.

## Checks before proposing commits

```bash
tools/lint
shellcheck -x <changed scripts>
packages/<pkg>/test/run.sh
packages/<pkg>/test/container.sh <suite>   # when the package has it
tools/check-deps <suite> <debs>            # after building, when Depends or Recommends change
node worker/test.js                        # when worker/ changes
tools/test/archive.sh                      # when tools/archive, archive.yml or worker/ change
```

## Commits

One line, conventional prefix (`feat:`, `fix:`, `upd:`, `ref:`, `chore:`), no scope; name the package in the subject when it is not obvious.
