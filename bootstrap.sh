#!/usr/bin/env bash
# Set up a Debian/Ubuntu machine from this repo. Safe to re-run.
#
#   ./bootstrap.sh               packages, dev tools, shell, config links
#   ./bootstrap.sh --tailscale   also install Tailscale
#   ./bootstrap.sh --harden      also key-only SSH and a firewall (only on boxes you own)
#   ./bootstrap.sh --hermes      also install Hermes Agent
#   ./bootstrap.sh --openclaw    also install OpenClaw
#
# Git identity comes from GIT_NAME and GIT_EMAIL on the first run.
set -euo pipefail

DOTFILES="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TAILSCALE=false
HARDEN=false
HERMES=false
OPENCLAW=false
for arg in "$@"; do
  case "$arg" in
    --tailscale) TAILSCALE=true ;;
    --harden) HARDEN=true ;;
    --hermes) HERMES=true ;;
    --openclaw) OPENCLAW=true ;;
    *) echo "Unknown option: $arg" >&2; exit 1 ;;
  esac
done

step() { printf '\n\033[1;32m==> %s\033[0m\n' "$1"; }

. /etc/os-release
ARCH="$(dpkg --print-architecture)"

add_apt_repo() { # name key_url "deb line"
  local key="/etc/apt/keyrings/$1.asc"
  [[ "$2" == *.gpg ]] && key="/etc/apt/keyrings/$1.gpg"
  [[ -f "$key" ]] || sudo curl -fsSL "$2" -o "$key"
  echo "deb [arch=$ARCH signed-by=$key] $3" | sudo tee "/etc/apt/sources.list.d/$1.list" >/dev/null
}

step "System packages"
sudo apt-get update -qq
sudo apt-get install -y -qq ca-certificates curl gnupg
sudo install -m 0755 -d /etc/apt/keyrings
add_apt_repo docker "https://download.docker.com/linux/$ID/gpg" "https://download.docker.com/linux/$ID $VERSION_CODENAME stable"
add_apt_repo github-cli "https://cli.github.com/packages/githubcli-archive-keyring.gpg" "https://cli.github.com/packages stable main"
add_apt_repo 1password "https://downloads.1password.com/linux/keys/1password.asc" "https://downloads.1password.com/linux/debian/$ARCH stable main"
add_apt_repo mise "https://mise.jdx.dev/gpg-key.pub" "https://mise.jdx.dev/deb stable main"
add_apt_repo rex "https://pkgs.superlogical.com/rex/keys/rex-archive-keyring.gpg" "https://pkgs.superlogical.com/rex/apt stable main"
# Debian ships an unrelated Perl tool also called rex; only take rex from Superlogical's repo
printf '%s\n' 'Package: rex' 'Pin: origin pkgs.superlogical.com' 'Pin-Priority: 1001' '' \
  'Package: rex' 'Pin: release *' 'Pin-Priority: -1' | sudo tee /etc/apt/preferences.d/rex >/dev/null
sudo apt-get update -qq
# Distro Docker packages clash with Docker's own (e.g. docker-compose-v2 vs docker-compose-plugin)
conflicts="$(dpkg-query -W -f='${db:Status-Abbrev} ${Package}\n' \
  docker.io docker-doc docker-compose docker-compose-v2 podman-docker containerd runc 2>/dev/null \
  | awk '$1 == "ii" {print $2}' || true)"
[[ -z "$conflicts" ]] || sudo apt-get remove -y -qq $conflicts
sudo apt-get install -y -qq \
  build-essential git unzip zsh tmux mosh htop btop jq ripgrep fd-find bat direnv zoxide \
  unattended-upgrades \
  docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin \
  gh 1password-cli mise rex s3cmd \
  libssl-dev libyaml-dev zlib1g-dev libreadline-dev libffi-dev libgmp-dev
sudo apt-get upgrade -y -qq

# Chrome for headless browser testing. Its package adds Google's apt repo, which keeps it current
if [[ "$ARCH" == amd64 ]] && ! command -v google-chrome >/dev/null; then
  curl -fsSL https://dl.google.com/linux/direct/google-chrome-stable_current_amd64.deb -o /tmp/google-chrome.deb
  sudo apt-get install -y -qq /tmp/google-chrome.deb
  rm -f /tmp/google-chrome.deb
fi

step "Automatic security updates"
echo unattended-upgrades unattended-upgrades/enable_auto_updates boolean true | sudo debconf-set-selections
sudo dpkg-reconfigure -f noninteractive unattended-upgrades

step "Docker without sudo, ports on localhost only"
sudo usermod -aG docker "$USER"
# Docker's own iptables rules bypass ufw, so a published port would be public
if [[ ! -f /etc/docker/daemon.json ]]; then
  echo '{ "ip": "127.0.0.1" }' | sudo tee /etc/docker/daemon.json >/dev/null
  sudo systemctl restart docker || true
fi

mkdir -p "$HOME/.local/bin"
# Debian ships these under different names
ln -sfn /usr/bin/batcat "$HOME/.local/bin/bat"
ln -sfn /usr/bin/fdfind "$HOME/.local/bin/fd"

step "oh-my-zsh"
[[ -d "$HOME/.oh-my-zsh/.git" ]] || git clone -q --depth=1 https://github.com/ohmyzsh/ohmyzsh.git "$HOME/.oh-my-zsh"
git -C "$HOME/.oh-my-zsh" pull -q --ff-only || true
[[ "$(getent passwd "$USER" | cut -d: -f7)" == "$(command -v zsh)" ]] || sudo chsh -s "$(command -v zsh)" "$USER"

step "Linking config files"
cd "$DOTFILES/home"
find . -type f | while read -r file; do
  target="$HOME/${file#./}"
  mkdir -p "$(dirname "$target")"
  if [[ -e "$target" && ! -L "$target" ]]; then
    mv "$target" "$target.bak"
    echo "  kept your old $target as $target.bak"
  fi
  ln -sfn "$DOTFILES/home/${file#./}" "$target"
done
cd "$DOTFILES"
# ControlPath in ~/.ssh/config points here; ssh fails if it is missing
mkdir -p -m 700 "$HOME/.ssh/control"
batcat cache --build >/dev/null

step "Dev tools (mise)"
mise install -y
mise upgrade -y

step "Claude Code"
[[ -x "$HOME/.local/bin/claude" ]] || curl -fsSL https://claude.ai/install.sh | bash

step "NordPass CLI"
# No apt package exists; the installer checks a signed manifest, and np updates itself
if [[ -x "$HOME/.local/bin/np" ]]; then
  "$HOME/.local/bin/np" update || true
else
  curl -fsSL https://downloads.npass.app/cli/install.sh | bash
fi

step "Rex server (reached over SSH, no extra ports)"
# Without linger, logging out ends the user's systemd services and every Rex session
sudo loginctl enable-linger "$USER"
rex server install

step "Git identity"
if [[ -f "$HOME/.gitconfig.user" ]]; then
  echo "  already set in ~/.gitconfig.user"
elif [[ -n "${GIT_NAME:-}" && -n "${GIT_EMAIL:-}" ]]; then
  printf '[user]\n  name = %s\n  email = %s\n' "$GIT_NAME" "$GIT_EMAIL" > "$HOME/.gitconfig.user"
  echo "  wrote ~/.gitconfig.user"
else
  echo "  skipped: re-run with GIT_NAME=... GIT_EMAIL=... to set it"
fi

if $HARDEN; then
  step "Hardening"
  if [[ ! -s "$HOME/.ssh/authorized_keys" ]]; then
    echo "  skipped: no keys in ~/.ssh/authorized_keys, disabling passwords would lock you out" >&2
  else
    printf '%s\n' \
      'PasswordAuthentication no' \
      'KbdInteractiveAuthentication no' \
      'PermitRootLogin prohibit-password' \
      'X11Forwarding no' \
      'LoginGraceTime 30' \
      | sudo tee /etc/ssh/sshd_config.d/10-dotfiles.conf >/dev/null
    sudo sshd -t
    sudo systemctl reload ssh

    sudo apt-get install -y -qq ufw fail2ban
    sudo ufw allow OpenSSH
    sudo ufw allow 60000:61000/udp comment mosh
    sudo ufw --force enable

    printf '%s\n' '[sshd]' 'enabled = true' 'backend = systemd' 'maxretry = 5' 'bantime = 1h' \
      | sudo tee /etc/fail2ban/jail.d/10-dotfiles.local >/dev/null
    sudo systemctl enable -q --now fail2ban
    sudo systemctl restart fail2ban

    printf '%s\n' \
      'net.ipv4.conf.all.send_redirects = 0' \
      'net.ipv4.conf.default.send_redirects = 0' \
      'net.ipv4.conf.all.accept_redirects = 0' \
      'net.ipv6.conf.all.accept_redirects = 0' \
      | sudo tee /etc/sysctl.d/90-dotfiles.conf >/dev/null
    sudo sysctl -q --system

    # Reboot at 04:00 only when an installed security update needs it (e.g. a new kernel)
    printf '%s\n' \
      'Unattended-Upgrade::Automatic-Reboot "true";' \
      'Unattended-Upgrade::Automatic-Reboot-WithUsers "true";' \
      'Unattended-Upgrade::Automatic-Reboot-Time "04:00";' \
      | sudo tee /etc/apt/apt.conf.d/52dotfiles-reboot >/dev/null
  fi
fi

if $TAILSCALE; then
  step "Tailscale"
  command -v tailscale &>/dev/null || curl -fsSL https://tailscale.com/install.sh | sh
  if ! tailscale status &>/dev/null; then
    echo "  Open the link below to add this server to your tailnet:"
    sudo tailscale up
  fi
  # Traffic from your own devices over Tailscale may reach any port; the internet still may not
  if sudo ufw status | grep -q "Status: active"; then
    sudo ufw allow in on tailscale0 comment tailscale
  fi
  echo "  tailnet address: $(tailscale ip -4) ($(hostname))"

  step "Rex on the tailnet (for pairing phones)"
  dropin="$HOME/.config/systemd/user/rex.service.d/tailscale.conf"
  want="$(printf '%s\n' '[Service]' 'ExecStart=' \
    "ExecStart=/usr/bin/rex server run --log-format text --tailscale --tailscale-hostname $(hostname)-rex")"
  if [[ "$(cat "$dropin" 2>/dev/null)" != "$want" ]]; then
    mkdir -p "$(dirname "$dropin")"
    echo "$want" > "$dropin"
    systemctl --user daemon-reload
    # Restarting ends open Rex sessions, so only do it when the setting changed
    systemctl --user restart rex.service
  fi
  # By default Rex starts on first use; a phone can only reach it if it starts at boot
  systemctl --user enable -q rex.service
  # Tailscale takes a few seconds to produce the sign-in link
  for _ in $(seq 1 10); do
    status="$(rex server tailscale login 2>&1 || true)"
    grep -qE "https://login|running" <<<"$status" && break
    sleep 3
  done
  echo "$status"
  echo "  When signed in, pair a phone with: rex server tailscale pair"
fi

if $HERMES; then
  step "Hermes Agent"
  # The skipped driver controls a desktop, which a server does not have
  [[ -x "$HOME/.local/bin/hermes" ]] || curl -fsSL https://hermesagent.com/install.sh \
    | bash -s -- --non-interactive --skip-computer-use
  echo "  Set it up with: hermes setup. Update it with: hermes update"
fi

if $OPENCLAW; then
  step "OpenClaw"
  # This installer brings its own Node, so `mise upgrade` cannot break the background service
  [[ -x "$HOME/.openclaw/bin/openclaw" ]] || curl -fsSL https://openclaw.ai/install-cli.sh | bash -s -- --no-onboard
  ln -sfn "$HOME/.openclaw/bin/openclaw" "$HOME/.local/bin/openclaw"
  echo "  Set it up with: openclaw onboard. Update it with: openclaw update"
fi

step "Done. Log out and back in to start zsh and use docker without sudo."
