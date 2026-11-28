#!/bin/sh

# Usage: extract <file>
# Description: extracts archived files / mounts disk images
# Note: .dmg/hdiutil is Mac OS X-specific.
#
# credit: http://nparikh.org/notes/zshrc.txt
extract () {
  if [ -f $1 ]; then
    case $1 in
      *.tar.bz2)  tar -jxvf $1                        ;;
      *.tar.gz)   tar -zxvf $1                        ;;
      *.bz2)      bunzip2 $1                          ;;
      *.dmg)      hdiutil mount $1                    ;;
      *.gz)       gunzip $1                           ;;
      *.tar)      tar -xvf $1                         ;;
      *.tbz2)     tar -jxvf $1                        ;;
      *.tgz)      tar -zxvf $1                        ;;
      *.zip)      unzip $1                            ;;
      *.ZIP)      unzip $1                            ;;
      *.pax)      cat $1 | pax -r                     ;;
      *.pax.Z)    uncompress $1 --stdout | pax -r     ;;
      *.rar)      unrar x $1                          ;;
      *.Z)        uncompress $1                       ;;
      *)          echo "'$1' cannot be extracted/mounted via extract()" ;;
    esac
  else
    echo "'$1' is not a valid file"
  fi
}

biggest () {
  if [[ `uname` == 'Darwin' ]]; then
    du -hsx * | gsort -rh | head -10
  else
    du -hsx * | sort -rh | head -10
  fi
}

dor () {
  docker-compose \
    -f ~/dev/dotfiles/dockerfiles/docker-compose.yml \
    run $1
}

whatsmyip () {
  myip="$(dig +short myip.opendns.com @resolver1.opendns.com)"
  echo "My WAN/Public IP address: ${myip}"
  # curl ifconfig.me
  # curl icanhazip.com
  # curl ipecho.net/plain
  # curl ifconfig.c
}

gogh () {
  bash -c  "$(wget -qO- https://git.io/vQgMr)"
}

function taocl() {
  curl -s https://raw.githubusercontent.com/jlevy/the-art-of-command-line/master/README.md |
    sed '/cowsay[.]png/d' |
    pandoc -f markdown -t html |
    xmlstarlet fo --html --dropdtd |
    xmlstarlet sel -t -v "(html/body/ul/li[count(p)>0])[$RANDOM mod last()+1]" |
    xmlstarlet unesc | fmt -80 | iconv -t US
}

# @TODO: delete this, we are using `uv` now, or make it work with `uv`
function python_install() {
  CFLAGS="-I$(xcrun --show-sdk-path)/usr/include" pyenv install --skip-existing $1
}

apt_delete_full () {
  sudo apt-get remove --auto-remove $1
  sudo apt-get purge --auto-remove $1
}
