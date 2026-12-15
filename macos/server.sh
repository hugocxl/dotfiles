#!/usr/bin/env bash
# Turn this Mac into an always-on remote host: awake with the lid closed,
# reachable over SSH, Screen Sharing, Tailscale and Tab, and back by itself
# after a restart. Opt-in: run it with `./install.sh server`. Safe to re-run.

set -uo pipefail
# shellcheck source=lib/utils.sh
source "$(dirname "$0")/../lib/utils.sh"

SHARING_PANE="x-apple.systempreferences:com.apple.Sharing-Settings.extension"

listening() { nc -z -G 2 127.0.0.1 "$1" &>/dev/null; }

# start_daemon <label> <plist> — enable a system launch daemon and load it now
start_daemon() {
  sudo launchctl enable "system/$1"
  sudo launchctl bootstrap system "$2" 2>/dev/null || sudo launchctl kickstart "system/$1" 2>/dev/null || true
}

# Open System Settings → Sharing and wait until the user has flipped the switch
open_sharing() {
  open "$SHARING_PANE"
  if [[ -t 0 && ${DOTFILES_YES:-0} != 1 ]]; then
    read -r -p "  Turn on $1 in System Settings → General → Sharing, then press Enter. "
  else
    warn "Turn on $1 in System Settings → General → Sharing"
  fi
}

###############################################################################
# Power                                                                       #
###############################################################################

title "Power"

# On the charger: never sleep, keep the network up, wake for network access
sudo pmset -c sleep 0 displaysleep 2 disksleep 0 powernap 0 standby 0 \
  tcpkeepalive 1 womp 1 ttyskeepawake 1
sudo pmset -a lowpowermode 0 2>/dev/null
ok "Never sleeps on the charger"

if [[ $(pmset -g batt) == *InternalBattery* ]]; then
  # A laptop sleeps when its lid closes, whatever the settings above say
  sudo pmset -a disablesleep 1
  ok "Stays awake with the lid closed"
  info "Cap the battery at 80%: System Settings → Battery → Charging ⓘ → Charge Limit"
  info "Keep it on a hard surface, or standing, so it can shed heat with the lid closed"
fi

###############################################################################
# Remote Login (SSH)                                                          #
###############################################################################

title "Remote Login"

if ! listening 22; then
  # systemsetup needs Full Disk Access for the terminal; launchctl doesn't.
  # The Sharing pane is the last resort.
  sudo systemsetup -setremotelogin on &>/dev/null ||
    start_daemon com.openssh.sshd /System/Library/LaunchDaemons/ssh.plist
  sleep 1
  listening 22 || open_sharing "Remote Login"
fi
if listening 22; then ok "Remote Login"; else warn "Remote Login is still off"; fi

# Let every Mac whose key is on GitHub log in here
if has gh && gh auth status &>/dev/null && ask "Allow SSH logins with your GitHub keys?"; then
  user=$(gh api user --jq .login 2>/dev/null || true)
  keys=$(curl -fsSL "https://github.com/$user.keys" 2>/dev/null || true)
  auth="$HOME/.ssh/authorized_keys"
  mkdir -p "$HOME/.ssh" && chmod 700 "$HOME/.ssh"
  touch "$auth" && chmod 600 "$auth"
  added=0
  while IFS= read -r key; do
    [[ -n $key ]] || continue
    if ! grep -qF "$(echo "$key" | cut -d' ' -f2)" "$auth"; then
      echo "$key" >>"$auth"
      added=$((added + 1))
    fi
  done <<<"$keys"
  ok "GitHub keys of $user can log in ($added added)"
fi

###############################################################################
# Screen Sharing                                                              #
###############################################################################

title "Screen Sharing"

# kickstart can't turn it on since macOS 12.1, but enabling its launch daemon
# still does (checked on macOS 27.3)
if ! listening 5900; then
  start_daemon com.apple.screensharing /System/Library/LaunchDaemons/com.apple.screensharing.plist
  sleep 2
  listening 5900 || open_sharing "Screen Sharing"
fi
if listening 5900; then ok "Screen Sharing"; else warn "Screen Sharing is still off"; fi
info "From an Apple silicon Mac, connect in High Performance mode for a full-size screen"

###############################################################################
# Tailscale                                                                   #
###############################################################################

title "Tailscale"

if [[ ! -d /Applications/Tailscale.app ]]; then
  brew install --cask tailscale-app || warn "Couldn't install Tailscale"
fi
if [[ -d /Applications/Tailscale.app ]]; then
  ts=/Applications/Tailscale.app/Contents/MacOS/Tailscale
  if "$ts" status &>/dev/null; then
    ok "Tailscale connected as $("$ts" status --json 2>/dev/null | plutil -extract Self.HostName raw -o - - 2>/dev/null)"
  else
    open -a Tailscale
    info "Sign in to Tailscale from its menu bar icon"
  fi
  # Start at login, which auto-login turns into "start at boot"
  osascript -e 'tell application "System Events" to if not (exists login item "Tailscale") then make login item at end with properties {path:"/Applications/Tailscale.app", hidden:true}' &>/dev/null ||
    info "Turn on Tailscale → Settings → Launch at login"
  info "Turn off key expiry for this Mac in the Tailscale admin console (Machines → … → Disable key expiry)"
fi

###############################################################################
# Coming back after a restart                                                 #
###############################################################################

title "Restarts"

# With FileVault on, a restart stops at the unlock screen, before Tailscale runs
if [[ $(fdesetup status) == *"is On"* ]]; then
  if ask "Turn off FileVault so this Mac comes back by itself after a restart?" n; then
    sudo fdesetup disable && ok "FileVault is decrypting in the background"
  else
    info "FileVault stays on: after a restart, someone has to unlock this Mac"
  fi
fi

# Auto-login needs both the user name and its encoded password in /etc/kcpassword.
# System Settings writes both when you pick the user there.
autologin_on() {
  [[ $(defaults read /Library/Preferences/com.apple.loginwindow autoLoginUser 2>/dev/null) == "$USER" ]] &&
    sudo test -f /etc/kcpassword
}
if autologin_on; then
  ok "Logs in automatically as $USER"
elif [[ $(fdesetup status) == *"is Off"* ]] && ask "Log in automatically as $USER at startup?" n; then
  # sysadminctl -autologin hangs or fails (SACSetAutoLoginPassword error 22) on
  # macOS 27, so this one is a click in System Settings
  open "x-apple.systempreferences:com.apple.Users-Groups-Settings.extension"
  if [[ -t 0 && ${DOTFILES_YES:-0} != 1 ]]; then
    read -r -p "  In Users & Groups, set \"Automatically log in as\" to $USER, then press Enter. "
  fi
  if autologin_on; then
    ok "Logs in automatically as $USER"
  else
    warn "Auto-login is off. Set it in System Settings → Users & Groups"
  fi
fi

# Download macOS updates but install them by hand, so the Mac doesn't restart
# on its own; security responses still install automatically
sudo defaults write /Library/Preferences/com.apple.SoftwareUpdate AutomaticallyInstallMacOSUpdates -bool false
ok "macOS updates download but wait for you to install them"

###############################################################################
# Tab                                                                         #
###############################################################################

title "Tab"

tab=/Applications/Tab.app/Contents/MacOS/tab
if [[ -x $tab ]]; then
  "$tab" integrations install &>/dev/null || true
  # The server only starts from the desktop, where it can use the keychain, so
  # open the app (this works over SSH too while the user is logged in) and
  # open it at every login
  open -a Tab
  osascript -e 'tell application "System Events" to if not (exists login item "Tab") then make login item at end with properties {path:"/Applications/Tab.app", hidden:true}' &>/dev/null ||
    info "Add Tab to System Settings → General → Login Items"
  for _ in 1 2 3 4 5 6 7 8 9 10; do
    "$tab" server status &>/dev/null && break
    sleep 2
  done
  if "$tab" server status &>/dev/null; then
    ok "Tab server running; add this Mac as a server in Tab's settings on your other Mac"
  else
    warn "Tab's server isn't running yet. Open Tab on this Mac and grant what it asks"
  fi
else
  warn "Tab isn't installed. Run: ./install.sh tab"
fi
