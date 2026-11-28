export ZSH=$HOME/.oh-my-zsh
ZSH_THEME=""
COMPLETION_WAITING_DOTS="true"
HIST_STAMPS="dd.mm.yyyy"
HISTSIZE=100000
SAVEHIST=100000
DISABLE_AUTO_UPDATE="true"

plugins=(git docker aws vi-mode)

export PATH="$HOME/.local/bin:$PATH"
export LANG=en_US.UTF-8
export LC_ALL=en_US.UTF-8

# Loads oh-my-zsh, which then runs every *.zsh file in ~/.oh-my-zsh/custom/
[[ -f $ZSH/oh-my-zsh.sh ]] && source $ZSH/oh-my-zsh.sh

# Machine-local additions that never live in the repo
[[ -f ~/.zshrc.local ]] && source ~/.zshrc.local
