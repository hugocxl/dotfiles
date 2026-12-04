# Working on dotfiles

Hugo's macOS setup. `bootstrap.sh` clones this repo to `~/repos/dotfiles` and runs `install.sh`,
whose steps (`./install.sh --list`) are idempotent: each checks what is in place and only changes
what is missing. Every Mac Hugo uses runs from this repo, so a change here reaches all of them on
their next `git pull && ./install.sh`.

## Layout

- `install.sh`: the step runner. One `step_<name>` function per step, listed in `STEPS` and
  `describe`. `lib/utils.sh` has the helpers (`ask`, `prompt`, `link`, `backup`).
- `Brewfile`: CLI tools, fonts and apps. Tab and Yab aren't on Homebrew; `install.sh` installs
  them from their own feeds after checking checksum and code signature.
- `zsh/`, `git/`, `mise/`, `yazi/`: config files that `install.sh` symlinks into `~`, so editing
  the linked file in `~` edits the repo.
- `macos/`: `defaults` writes and security hardening.

## Rules

- Scripts run on the stock macOS bash 3.2: no associative arrays, no `mapfile`.
- Keep every step idempotent and safe to rerun. Replace files only through `link`/`backup`, so
  the old file lands in `~/.dotfiles-backup/<date-time>/`.
- Nothing machine-specific or secret in the repo. It belongs in `~/.zshrc.local` or
  `~/.config/git/config.local`, which are never committed.
- With `--yes` or without a terminal, every question takes its default. Defaults must be safe.
- Languages come from mise (`mise/config.toml`), never nvm, pyenv or a Homebrew `node`.
- Update the README tables (steps, questions, layout) with any change to them.

## Check before you commit

```sh
bash -n install.sh bootstrap.sh lib/utils.sh macos/*.sh
shellcheck -x install.sh bootstrap.sh lib/utils.sh macos/*.sh
```

Commit messages are one short sentence in the imperative. The default branch is `master`.
