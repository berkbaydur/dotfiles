#!/usr/bin/env bash
# Set up a Debian/Ubuntu machine from this repo. Safe to re-run.
#
#   ./bootstrap.sh               packages, dev tools, shell, config links
#   ./bootstrap.sh --tailscale   also install Tailscale
#   ./bootstrap.sh --harden      also key-only SSH and a firewall (only on boxes you own)
#
# Git identity comes from GIT_NAME and GIT_EMAIL on the first run.
set -euo pipefail

DOTFILES="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TAILSCALE=false
HARDEN=false
for arg in "$@"; do
  case "$arg" in
    --tailscale) TAILSCALE=true ;;
    --harden) HARDEN=true ;;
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
sudo apt-get update -qq
sudo apt-get install -y -qq \
  build-essential git unzip zsh tmux mosh htop btop jq ripgrep fd-find bat direnv zoxide \
  unattended-upgrades \
  docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin \
  gh 1password-cli mise \
  libssl-dev libyaml-dev zlib1g-dev libreadline-dev libffi-dev libgmp-dev
sudo apt-get upgrade -y -qq

step "Automatic security updates"
echo unattended-upgrades unattended-upgrades/enable_auto_updates boolean true | sudo debconf-set-selections
sudo dpkg-reconfigure -f noninteractive unattended-upgrades

step "Docker without sudo"
sudo usermod -aG docker "$USER"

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
command -v claude &>/dev/null || curl -fsSL https://claude.ai/install.sh | bash

step "Git identity"
if [[ -f "$HOME/.gitconfig.user" ]]; then
  echo "  already set in ~/.gitconfig.user"
elif [[ -n "${GIT_NAME:-}" && -n "${GIT_EMAIL:-}" ]]; then
  printf '[user]\n  name = %s\n  email = %s\n' "$GIT_NAME" "$GIT_EMAIL" > "$HOME/.gitconfig.user"
  echo "  wrote ~/.gitconfig.user"
else
  echo "  skipped: re-run with GIT_NAME=... GIT_EMAIL=... to set it"
fi

if $TAILSCALE; then
  step "Tailscale"
  command -v tailscale &>/dev/null || curl -fsSL https://tailscale.com/install.sh | sh
  tailscale status &>/dev/null || echo "  run: sudo tailscale up --ssh"
fi

if $HARDEN; then
  step "Hardening"
  if [[ ! -s "$HOME/.ssh/authorized_keys" ]]; then
    echo "  skipped: no keys in ~/.ssh/authorized_keys, disabling passwords would lock you out" >&2
  else
    printf 'PasswordAuthentication no\nKbdInteractiveAuthentication no\nPermitRootLogin no\n' \
      | sudo tee /etc/ssh/sshd_config.d/10-dotfiles.conf >/dev/null
    sudo systemctl reload ssh
    sudo apt-get install -y -qq ufw
    sudo ufw allow OpenSSH
    sudo ufw allow 60000:61000/udp comment mosh
    sudo ufw --force enable
  fi
fi

step "Done. Log out and back in to start zsh and use docker without sudo."
