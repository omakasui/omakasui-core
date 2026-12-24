# devtools

`omakub-devtools` and `omadeb-devtools`: tools for who works on the products. They generate and format the images of the themes.

```bash
omakub-devtools                                         # the commands
omakub-devtools theme generate background <themes>      # one for each theme in the folder
omakub-devtools theme format previews <themes>
```

## Layout

```
commands/      devtools finds and runs the others; installed in /usr/lib/<product>-devtools
completions/   bash and zsh
stage          the map from this tree to installed paths; Omadeb gets the same files with its names
```

A new command is a new file in `commands/`, with its `# omakub:summary=`: `theme-generate-logo` becomes `theme generate logo`.

## Tests

```bash
test/run.sh                                  # both products: commands, metadata, names
test/container.sh [noble|resolute|trixie]    # update from the published packages, images for a small theme
```

The dispatcher comes from Omarchy's `bin/omarchy`.
