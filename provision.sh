#!/usr/bin/env bash
# Run from your laptop to set up a fresh Debian/Ubuntu server you can reach as root.
# Safe to re-run: it updates the repo and re-runs bootstrap.sh.
#
#   ./provision.sh root@1.2.3.4                 user "berk", your laptop's git identity
#   ./provision.sh root@1.2.3.4 --tailscale     extra flags go to bootstrap.sh
#
# Override with USERNAME, GIT_NAME, GIT_EMAIL, PUBKEY (default ~/.ssh/id_ed25519.pub or id_rsa.pub).
# Needs your GitHub SSH key loaded in ssh-agent (check with ssh-add -l); the server
# borrows it to clone this repo and keeps nothing.
set -euo pipefail

ROOT_HOST="${1:?usage: ./provision.sh root@host [bootstrap flags]}"
shift
HOST="${ROOT_HOST#*@}"
USERNAME="${USERNAME:-berk}"
GIT_NAME="${GIT_NAME:-$(git config user.name)}"
GIT_EMAIL="${GIT_EMAIL:-$(git config user.email)}"
REPO="$(git -C "$(dirname "$0")" remote get-url origin)"
if [[ -z "${PUBKEY:-}" ]]; then
  for candidate in ~/.ssh/id_ed25519.pub ~/.ssh/id_rsa.pub; do
    [[ -f "$candidate" ]] && PUBKEY="$candidate" && break
  done
fi
[[ -f "${PUBKEY:-}" ]] || { echo "No public key found; set PUBKEY=path/to/key.pub" >&2; exit 1; }
ssh-add -l >/dev/null || { echo "No keys in ssh-agent; run ssh-add first" >&2; exit 1; }

step() { printf '\n\033[1;34m==> %s\033[0m\n' "$1"; }
SSH=(ssh -o StrictHostKeyChecking=accept-new -o ServerAliveInterval=30)

step "Creating user $USERNAME on $HOST"
"${SSH[@]}" "$ROOT_HOST" "bash -s" -- "$USERNAME" "$(cat "$PUBKEY")" <<'REMOTE'
set -euo pipefail
user="$1"; pubkey="$2"
id "$user" &>/dev/null || useradd -m -s /bin/bash -G sudo "$user"
echo "$user ALL=(ALL) NOPASSWD:ALL" > "/etc/sudoers.d/$user"
chmod 440 "/etc/sudoers.d/$user"
visudo -cf "/etc/sudoers.d/$user" >/dev/null
install -d -m 700 -o "$user" -g "$user" "/home/$user/.ssh"
keys="/home/$user/.ssh/authorized_keys"
touch "$keys"
grep -qxF "$pubkey" "$keys" || echo "$pubkey" >> "$keys"
chown "$user:$user" "$keys"
chmod 600 "$keys"
echo "  ok"
REMOTE

step "Cloning or updating $REPO"
"${SSH[@]}" -A "$USERNAME@$HOST" "bash -s" -- "$REPO" <<'REMOTE'
set -euo pipefail
mkdir -p ~/.ssh
grep -q "^github.com " ~/.ssh/known_hosts 2>/dev/null || ssh-keyscan -t ed25519 github.com >> ~/.ssh/known_hosts 2>/dev/null
if [[ -d ~/dotfiles/.git ]]; then
  git -C ~/dotfiles pull -q --ff-only
else
  git clone -q "$1" ~/dotfiles
fi
git -C ~/dotfiles log --oneline -1
REMOTE

step "Running bootstrap.sh (log: ~/bootstrap.log on the server)"
flags=""
(( $# )) && flags="$(printf '%q ' "$@")"
"${SSH[@]}" "$USERNAME@$HOST" \
  "set -o pipefail; cd ~/dotfiles && GIT_NAME=$(printf %q "$GIT_NAME") GIT_EMAIL=$(printf %q "$GIT_EMAIL") ./bootstrap.sh $flags 2>&1 | tee ~/bootstrap.log"

step "GitHub access (the server gets its own key; you approve a sign-in code once)"
GITHUB_SETUP='set -e
if ! gh auth status &>/dev/null; then
  echo "Open https://github.com/login/device and enter the code below."
  BROWSER=false gh auth login -h github.com -p ssh -w --skip-ssh-key -s admin:public_key
fi
[[ -f ~/.ssh/id_ed25519 ]] || ssh-keygen -q -t ed25519 -N "" -C "$(whoami)@$(hostname)" -f ~/.ssh/id_ed25519
key="$(cut -d" " -f2 ~/.ssh/id_ed25519.pub)"
gh api user/keys --jq ".[].key" | grep -qF "$key" || gh ssh-key add ~/.ssh/id_ed25519.pub --title "$(hostname)"
if ssh -T git@github.com 2>&1 | grep -q "successfully authenticated"; then
  echo "  GitHub accepts this server key"
else
  echo "  GitHub did not accept the key yet; if the org uses SSO, authorize it at https://github.com/settings/keys"
fi'
"${SSH[@]}" -t "$USERNAME@$HOST" "bash -c $(printf %q "$GITHUB_SETUP")"

step "Done. Connect with: ssh $USERNAME@$HOST"
