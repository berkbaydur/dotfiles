# dotfiles

Sets up a Debian or Ubuntu server as a dev box in one command, and keeps it
current with the same command.

## Set up a new server from your laptop

Needs root SSH access to the server.

```sh
./provision.sh root@1.2.3.4
```

This creates user `berk` with passwordless sudo and your public key, clones
this repo, and runs `bootstrap.sh` with your laptop's git name and email. Extra flags such
as `--tailscale` are passed on. Finally it gives the server its own GitHub SSH
key: on the first run it shows a sign-in code to approve at
github.com/login/device, then registers the key under the server's hostname.
Re-running it updates the repo and re-runs the bootstrap.

## Or on the server itself

```sh
git clone https://github.com/berkbaydur/dotfiles.git ~/dotfiles
cd ~/dotfiles
GIT_NAME="Your Name" GIT_EMAIL="you@example.com" ./bootstrap.sh
```

Log out and back in afterwards so zsh and docker group membership take effect.

Options:

- `--tailscale` installs Tailscale and, on the first run, prints a link to add
  the server to your tailnet. Your own devices can then reach any port on it.
- `--harden` locks the box down: SSH keys only (root included), a firewall
  allowing only SSH and mosh, fail2ban for repeated login failures, a few
  kernel network settings, and an automatic 04:00 reboot when a security update
  needs one. It refuses to run if `~/.ssh/authorized_keys` is empty.
- `--hermes` installs [Hermes Agent](https://hermesagent.com). Then run
  `hermes setup` on the server to choose a model.
- `--openclaw` installs [OpenClaw](https://openclaw.ai). Then run
  `openclaw onboard` on the server; it can use the server's Claude Code login.

Both agents can run commands as your user. Re-running the bootstrap does not
upgrade them: use `hermes update` and `openclaw update`.

## NordPass CLI

The bootstrap installs the [NordPass CLI](https://nordpass.com/blog/command-line-interface-feature/)
as `np`. Run `np signin` once, then `np-unlock`, which asks for the master password the first time and remembers it. It needs a
NordPass master password; SSO-only accounts cannot use it.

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
- `~/.s3cfg` and `~/.aws/credentials`: storage keys for `s3cmd` and `aws`
- `~/.config/nordpass/master`: NordPass master password, saved by `np-unlock`. Use a separate NordPass account that holds only the logins agents need
- `~/.zshrc.local`: anything else only this machine needs
