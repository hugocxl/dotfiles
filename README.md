# dotfiles

My macOS setup: one command turns a fresh Mac into a ready-to-work machine,
and the same command keeps an existing one in sync. Tested on macOS 27 (Apple silicon).

- [Set up a new Mac](#set-up-a-new-mac)
- [Use on a Mac that's already set up](#use-on-a-mac-thats-already-set-up)
- [What it asks you](#what-it-asks-you)
- [After installing](#after-installing)
- [Day to day](#day-to-day)
- [Customizing](#customizing)
- [Undoing changes](#undoing-changes)
- [Troubleshooting](#troubleshooting)
- [Remote host](#remote-host)

## Set up a new Mac

1. Finish the macOS setup assistant, sign in with your Apple ID and connect to the internet.
2. Open **Terminal** (⌘Space, type "Terminal") and run:

   ```sh
   curl -fsSL https://raw.githubusercontent.com/hugocxl/dotfiles/master/bootstrap.sh | bash
   ```

3. Enter your Mac password when asked. It's asked once and kept for the whole run.
4. Answer the questions as they come up (see [What it asks you](#what-it-asks-you)).
   The whole run takes roughly 15–30 minutes, mostly downloading apps.
5. When it prints **Done**, log out and back in (or restart).

`bootstrap.sh` does three things:

1. Installs the Xcode Command Line Tools, which provide `git`, without the GUI popup.
2. Clones this repo to `~/repos/dotfiles`, or pulls it if it's already there.
3. Runs `install.sh`, passing on any arguments you gave it.

To accept every default without being asked anything:

```sh
curl -fsSL https://raw.githubusercontent.com/hugocxl/dotfiles/master/bootstrap.sh | bash -s -- --yes
```

With `--yes`, a brand-new Mac gets no git email (there's nothing to default to).
Set it afterwards with `./install.sh git`.

To clone somewhere else, set `DOTFILES_DIR` (and `DOTFILES_REPO` for a fork):

```sh
curl -fsSL https://raw.githubusercontent.com/hugocxl/dotfiles/master/bootstrap.sh | DOTFILES_DIR=~/code/dotfiles bash
```

## Use on a Mac that's already set up

### Before the first run

The installer replaces some files in your home folder with links into this repo.
Nothing is deleted: every file it replaces is moved to
`~/.dotfiles-backup/<date-time>/` first. Still, check these:

| Existing file | What happens | What to do first |
| --- | --- | --- |
| `~/.zshrc` | Replaced | Copy anything machine-specific (extra `PATH`s, gcloud, Java, tokens) into `~/.zshrc.local`. |
| `~/.zprofile` | Replaced | Same as above. |
| `~/.gitconfig` | Moved away; your name and email are carried over | Copy any custom settings you want to keep into `~/.config/git/config.local`. |
| `~/.ssh/config` | A `Host *` keychain block is added at the end if missing | Nothing. |

Oh My Zsh isn't used any more but isn't removed either. Once you're happy, delete it
with `rm -rf ~/.oh-my-zsh`. The same goes for nvm (`brew uninstall nvm && rm -rf ~/.nvm`),
which mise replaces.

### Running it

```sh
cd ~/repos/dotfiles
./install.sh --list       # see the steps
./install.sh              # run everything
./install.sh git ssh      # run only some steps, in the order given
./install.sh --yes        # accept every default
./install.sh --help
```

Every step checks what's already in place and only changes what's missing, so
running it again is safe.

| Step | What it does |
| --- | --- |
| `xcode` | Installs the Xcode Command Line Tools, without the GUI prompt |
| `homebrew` | Installs Homebrew, turns its analytics off, updates it |
| `packages` | Installs everything in [`Brewfile`](Brewfile) with `brew bundle`. It tries to take over apps you installed by hand, so Homebrew keeps them updated. Then downloads the Yab browser, which isn't on Homebrew, after checking its checksum and signature |
| `tab` | Installs [Tab](https://github.com/hugocxl/tab), the terminal and agent workspace, from its latest release after checking its checksum and signature. Tab updates itself from then on |
| `dotfiles` | Links `~/.zshrc`, `~/.zprofile`, `~/.config/mise/config.toml` and `~/.config/yazi/theme.toml`; makes zsh your shell |
| `git` | Links `~/.config/git/config` and `~/.config/git/ignore`, saves your name and email, logs into GitHub |
| `ssh` | Creates `~/.ssh/id_ed25519`, stores its passphrase in the keychain, sets git to sign commits with it, uploads it to GitHub for both login and signing |
| `languages` | Installs Node LTS, pnpm and bun with mise |
| `macos` | Applies [`macos/defaults.sh`](macos/defaults.sh) and [`macos/security.sh`](macos/security.sh), offers pending macOS updates |
| `server` | Opt-in, never part of a plain `./install.sh`. Applies [`macos/server.sh`](macos/server.sh): makes this Mac an always-on remote host. See [Remote host](#remote-host) |

## What it asks you

The Default column is the answer used with `--yes` or when you just press Enter.

| Step | Question | Default | Notes |
| --- | --- | --- | --- |
| start | Mac password | — | Needed for Homebrew, system settings and Touch ID setup |
| `git` | Git name / email | Your current values | Skipped once `~/.config/git/config.local` has an email |
| `git` | Log in to GitHub now? | Y | Opens the browser; uses SSH for git |
| `ssh` | Create an SSH key? | Y | Only if `~/.ssh/id_ed25519` doesn't exist. `ssh-keygen` asks for a passphrase: use one, the keychain remembers it |
| `ssh` | Sign your commits with this SSH key? | Y | Only asked until a signing key is set |
| `ssh` | Add this key to your GitHub account? | Y | Only when logged into GitHub and the key isn't there yet |
| `macos` | Apply the macOS defaults? | Y | Answer no to skip all of `defaults.sh` |
| `macos` | Computer name | Current name | Also sets the network host name |
| `macos` | Clear all apps pinned to the Dock? | N | Say yes on a new Mac for an empty Dock |
| `macos` | Use Touch ID for sudo? | Y | Also works inside Tab and tmux |
| `macos` | Turn on the firewall? | Y | Includes stealth mode |
| `macos` | Require your password immediately after the screen locks? | Y | Asks your login password again. Skipped with `--yes` |
| `macos` | Install pending macOS updates now? | N | Can restart the Mac. Run it last, or later |
| `server` | Allow SSH logins with your GitHub keys? | Y | Adds the keys at `github.com/<you>.keys` to `~/.ssh/authorized_keys` |
| `server` | Turn off FileVault so this Mac comes back by itself after a restart? | N | Only if FileVault is on. Decrypts in the background |
| `server` | Log in automatically at startup? | N | Only once FileVault is off. Opens Users & Groups, where you pick yourself under "Automatically log in as" (macOS 27 doesn't let a script set it) |

## After installing

A few things can't be scripted:

1. **Log out and back in** so the keyboard, trackpad and Dock settings apply.
2. **Open a new terminal** to get the new shell (or run `exec zsh -l`).
3. **1Password**: sign in. If you want, turn on its SSH agent in Settings → Developer.
4. **Raycast**: open it and set its hotkey to ⌘Space. The installer already freed
   that shortcut from Spotlight.
5. **Docker Desktop**, **Google Drive**, **Spotify**: open each once to sign in
   and grant permissions.
6. **Yab**: open it, then make it the default browser in
   System Settings → Desktop & Dock → Default web browser. macOS doesn't let a script do this.
7. **Tab**: open it once and grant the permissions it asks for. To reach this Mac from
   another one, add it as a server in Tab's settings.
8. **Claude Code** and **Codex**: run `claude` and `codex` once to sign in.
9. **FileVault**: if the installer warned it's off, turn it on in
   System Settings → Privacy & Security. Save the recovery key in 1Password.

## Day to day

| Command | What it does |
| --- | --- |
| `update` | Upgrades Homebrew packages and mise tools |
| `dotfiles` | `cd` into this repo |
| `reload` | Restarts the shell after editing the config |
| `zshconfig` | Opens `~/.zshrc` in your editor (`$EDITOR`, nano by default) |
| `git pull && ./install.sh` | Applies the latest version of the repo to this Mac |

Because the config files are symlinks, editing `~/.zshrc`, `~/.config/git/config` or
`~/.config/mise/config.toml` edits the files in this repo. Commit them like any other change.

## Customizing

### Apps and CLI tools

Edit [`Brewfile`](Brewfile), then run `./install.sh packages`.

- Add an app: `cask "figma"`. Add a CLI tool: `brew "shellcheck"`. Search names with `brew search <name>`.
- Removing a line doesn't uninstall anything. To see what's installed but not in
  the Brewfile: `brew bundle cleanup --file=Brewfile`.
- **Careful with `brew bundle cleanup --force`**: it uninstalls everything in that
  list, including apps you installed by hand and still use. Add what you want to
  keep to the Brewfile first.
- Taps other than Homebrew's own must be trusted, or Homebrew 7 refuses to install
  from them. Add `trusted: true` to the line.
- Save everything currently installed to the Brewfile:
  `brew bundle dump --file=Brewfile --force`. This loses the comments and grouping.

### Node, pnpm, bun

Global versions are in [`mise/config.toml`](mise/config.toml). Per project, add a
`mise.toml`, `.nvmrc` or `.node-version` and mise switches automatically when you `cd` in.

```sh
mise use node@22        # pin a version in the current project
mise use -g node@24     # change the global version (edits mise/config.toml)
mise ls                 # what's installed
```

### Shell

- Shared config: [`zsh/.zshrc`](zsh/.zshrc) (interactive) and [`zsh/.zprofile`](zsh/.zprofile) (PATH).
- Machine-only config and secrets: `~/.zshrc.local`. It's loaded last and never committed.

### Git identity

Your name and email live in `~/.config/git/config.local`, which isn't committed.
To commit with a different email in some folders (for example, work repos), add this
to that file:

```ini
[includeIf "gitdir:~/repos/work/"]
path = ~/.config/git/work
```

and put a `[user]` section with the work email in `~/.config/git/work`.

### macOS settings

Edit [`macos/defaults.sh`](macos/defaults.sh), then run `./install.sh macos`.
To find the key for a setting:

```sh
defaults read > /tmp/before.txt
# change the setting in System Settings
defaults read > /tmp/after.txt
diff /tmp/before.txt /tmp/after.txt
```

## Undoing changes

- **A replaced file**: it's in `~/.dotfiles-backup/<date-time>/` at the same path
  relative to your home folder. Put it back with, for example:

  ```sh
  rm ~/.zshrc && mv ~/.dotfiles-backup/<date-time>/.zshrc ~/.zshrc
  ```

- **A macOS setting**: `defaults delete <domain> <key>` returns it to the system
  default, for example `defaults delete com.apple.dock autohide && killall Dock`.
- **Touch ID for sudo**: `sudo rm /etc/pam.d/sudo_local`.
- **Firewall**: System Settings → Network → Firewall.

## Troubleshooting

- **"Some packages failed"**: usually an app that's open or was installed in an
  unusual way. Quit it (or delete it from /Applications) and run `./install.sh packages`.
- **`git` shows raw diffs or complains about `delta`**: the `packages` step didn't
  finish. Run `./install.sh packages`.
- **`command not found` right after installing**: open a new terminal; the current
  one still has the old PATH.
- **Key repeat isn't faster**: it needs a logout.
- **Command Line Tools won't install**: run `xcode-select --install`, finish the
  popup, then run `./install.sh` again.
- **Running it twice**: always safe. Steps that are already done print ✓ and move on.

## Remote host

`./install.sh server` turns a Mac into a host you use from another one, over
Tailscale, SSH, Screen Sharing and Tab, including a MacBook with its lid closed:

- **Power**: never sleeps on the charger, wakes for network access, no Low Power
  Mode. On a laptop, `pmset -a disablesleep 1` keeps it awake with the lid closed
  (undo with `sudo pmset -a disablesleep 0`).
- **Remote Login and Screen Sharing**: turned on through their launch daemons (the
  Sharing pane opens only if that fails). Optionally lets your GitHub SSH keys log in.
- **Tailscale**: installs the app, opens it to sign in and launches it at login.
- **Restarts**: offers to turn FileVault off and log in automatically, so the Mac
  comes back with Tailscale running after a power cut or an update. macOS updates
  download but wait for you to install them.
- **Tab**: starts its server, so another Mac can add this one in Tab's settings.

By hand afterwards:

1. **Charge limit** (laptops): System Settings → Battery → Charging ⓘ → 80%.
   Third-party limiters (AlDente, batt) don't work on macOS 27.
2. **Tailscale key expiry**: turn it off for this Mac in the admin console.
3. **Screen Sharing**: from an Apple silicon Mac, connect in High Performance mode to
   get a full-size virtual screen with no display attached.
4. Keep a closed laptop on a hard surface or standing, so it can shed heat. A
   fanless MacBook Air slows down under long heavy loads.

## Layout

```
bootstrap.sh        curl | bash entry point
install.sh          step runner
Brewfile            CLI tools, fonts and apps (Tab and Yab are installed by install.sh)
zsh/                .zshrc and .zprofile
git/                config and global ignore → ~/.config/git/
mise/               global Node/pnpm/bun versions → ~/.config/mise/
yazi/               yazi theme (icons off) → ~/.config/yazi/
macos/              system defaults, security hardening, remote host (server.sh)
lib/utils.sh        logging, prompts, symlink-with-backup
```
