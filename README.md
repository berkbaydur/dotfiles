# dotfiles

Sets up a Debian or Ubuntu server as a dev box in one command, and keeps it
current with the same command.

## Set up a new server

```sh
sudo apt-get install -y git
git clone https://github.com/berkbaydur/dotfiles.git ~/dotfiles   # private: sign in with a token, or copy it over with rsync
cd ~/dotfiles
GIT_NAME="Your Name" GIT_EMAIL="you@example.com" ./bootstrap.sh
```

Log out and back in afterwards so zsh and docker group membership take effect.

Options:

- `--tailscale` installs Tailscale. Finish with `sudo tailscale up --ssh`.
- `--harden` turns off SSH passwords and root login and enables a firewall
  allowing only SSH and mosh. Use it only on boxes you own; it refuses to run
  if `~/.ssh/authorized_keys` is empty.

## Keep it up to date

Security updates install themselves daily (`unattended-upgrades`). For
everything else, re-run:

```sh
cd ~/dotfiles && git pull && ./bootstrap.sh
```

## What lives where

| Path | What it is |
|---|---|
| `bootstrap.sh` | System packages (apt), official apt repos for Docker, GitHub CLI, 1Password and mise, shell setup, config links |
| `home/.config/mise/config.toml` | Dev tools and their versions. Add one line to add a tool. Projects like MA override them via `.ruby-version` and `package.json` |
| `home/` | Config files. Each file is symlinked to the same path under `$HOME` |
| `home/.oh-my-zsh/custom/*.zsh` | Shell snippets, loaded automatically by oh-my-zsh |

A real file already at a target path is moved to `<name>.bak` before linking.

## Per-machine settings (never in the repo)

- `~/.gitconfig.user`: git name and email, written on the first run from `GIT_NAME` and `GIT_EMAIL`
- `~/.zshrc.local`: anything else only this machine needs
