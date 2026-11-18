# The following lines were added by Docker Desktop to add commands to your PATH.
export PATH="$PATH:/Users/hugo/.docker/bin"
# End of Docker Desktop section.

# Login shells only: set up PATH once, before .zshrc runs.

# Homebrew (Apple silicon first, Intel fallback)
if [[ -x /opt/homebrew/bin/brew ]]; then
  eval "$(/opt/homebrew/bin/brew shellenv)"
elif [[ -x /usr/local/bin/brew ]]; then
  eval "$(/usr/local/bin/brew shellenv)"
fi

# Personal and tool-installed binaries. typeset -U drops duplicates.
typeset -U path
path=("$HOME/.local/bin" "$HOME/bin" $path)

export EDITOR="nano"
export VISUAL="$EDITOR"
