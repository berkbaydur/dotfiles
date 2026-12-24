# CLAUDE.md

Sets up Debian/Ubuntu dev boxes. `README.md` covers usage; this file covers what the scripts cannot say.

## Principles

- Simple, deterministic, low maintenance. The scripts must work without an agent.
- Every change to a server goes through `bootstrap.sh` or `provision.sh`, then gets applied by re-running them. Never fix a box by hand.
- Both scripts are safe to re-run. Keep them that way: check before writing, and restart a service only when its config changed.
- Install from apt or an official apt repo so `apt upgrade` keeps it current. Dev tools go in `home/.config/mise/config.toml`. No hand-written download scripts.
- No keys, tokens, emails or IPs in this repo. Identity is per machine (`~/.gitconfig.user`, `~/.zshrc.local`).

## Decisions and why

- **One GitHub SSH key per server**, made on the box and registered by `provision.sh`. A shared key would leak from any one compromised box.
- **Public SSH stays open, keys only**, even with Tailscale. Tailscale is for reaching dev web apps and for Rex on a phone, not the only way in.
- **`--harden` keeps root key login** (`prohibit-password`). `provision.sh` and other admins on work boxes log in as root.
- **Docker publishes ports on 127.0.0.1 only.** Docker's iptables rules bypass ufw, so a published port would otherwise be public.
- **Rex over SSH by default**; `--tailscale` adds Rex's own tailnet node (`<hostname>-rex`, owner only) for pairing phones.

## Gotchas

- `bootstrap.sh` runs under bash, where `~/.local/bin` is not on `PATH`. Check for files, not `command -v`, for tools installed there.
- Debian ships an unrelated Perl package named `rex`. The apt pin in `bootstrap.sh` must stay.
- Restarting `rex.service` ends every open Rex session. Only restart it when its drop-in changed.
- Rex shells have no SSH session, so `home/.config/starship.toml` forces the user and host to show.
- `~/.ssh/config` uses `ControlPath ~/.ssh/control/`; ssh fails if that directory is missing.
- The server shell is zsh. In `ssh host '...'` one-liners, wrap bash-specific syntax in `bash -c`.
- Tailscale's install order matters: the ufw rule for `tailscale0` needs ufw active, so Tailscale runs after hardening.

## Sign-ins that need a person

Each one prints a link or code that the person approves in a browser. An agent can start the command, read the link from the output or `~/bootstrap.log`, and relay it.

- **GitHub**: device code from `provision.sh`. If the org uses SSO, the new key may need authorizing at github.com/settings/keys.
- **Tailscale**: link from `sudo tailscale up`. Afterwards disable key expiry for the server in the admin console.
- **Rex on the tailnet**: link from `rex server tailscale login`, then `rex server tailscale pair` for the QR code. Needs MagicDNS and HTTPS on the tailnet.
- **NordPass**: a person runs `np signin` (browser), then `np-unlock` once in a terminal, which saves the master password in `~/.config/nordpass/master`. After that, agents may run `np-unlock` and use every `np` command freely. Never print, log or copy that file or any password, and never ask for the master password in chat. The vault locks again after 15 idle minutes.
- **Claude Code**: run `claude` inside tmux on the server, send the URL, then type the returned code with `tmux send-keys`.

## Testing a change

- Syntax: `bash -n bootstrap.sh provision.sh`.
- Full run without a server: a `debian:12` or `ubuntu:24.04` container with a sudo-enabled user. Containers cannot test services (Docker, ufw, fail2ban, Tailscale, Rex).
- On a real box: re-run `./provision.sh root@<host> --harden --tailscale`, then check a fresh `ssh` login as both the user and root before closing the old session.
