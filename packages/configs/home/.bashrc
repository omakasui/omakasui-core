# Omabuntu shell defaults: environment, aliases, functions, prompt and tools.
# They come with the package and improve with its updates: to change one,
# override it below rather than editing the package's files.
if [[ -f /usr/share/omakub-configs/bash/rc ]]; then
  source /usr/share/omakub-configs/bash/rc
fi

# Omabuntu shell additions: the omakub command and its completions.
if [[ -f ${OMAKUB_PATH:-$HOME/.local/share/omakub}/default/bash/rc ]]; then
  source "${OMAKUB_PATH:-$HOME/.local/share/omakub}/default/bash/rc"
fi

# Add your own exports, aliases, and functions here.
