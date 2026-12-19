if [[ $- = *i* ]]; then
  bind 'set editing-mode vi'
  bind 'set show-mode-in-prompt on'
  bind 'set keyseq-timeout 50'
  bind 'set vi-ins-mode-string "\1\e[6 q\2"'
  bind 'set vi-cmd-mode-string "\1\e[2 q\2"'

  bind 'set completion-ignore-case on'
  bind 'set show-all-if-ambiguous on'

  bind '"\e[A": history-search-backward'
  bind '"\e[B": history-search-forward'
fi

shopt -s histappend
HISTCONTROL=ignoreboth
PROMPT_COMMAND="history -a; history -c; history -r; $PROMPT_COMMAND"

alias gh='history|grep'
alias less='less -R --mouse'
alias zless='zless -R --mouse'
alias lsa='ls -l -v --all --human-readable --group-directories-first --color=auto'
alias vim='vim -p'

alias d='docker'
alias dc='docker compose'
alias dcud='docker compose up -d'
alias dcul='docker compose up -d && docker compose logs -f'

function dupdate() { docker compose build --pull && docker compose pull && docker compose up -d; }
function dprune() { docker system prune --all --volumes --force; }

function dlogs() { docker logs $1 2>&1; }
function ddebug() { docker run --rm -it --entrypoint "/bin/$2" "$1"; }
function dbash() { docker exec -it "$1" /bin/bash; }
function dsh() { docker exec -it "$1" /bin/sh; }

function dname() { docker ps -af "id=$1" --format '{{.Image}}' | tail -n -1; }
function dtop() { docker top $1 axo user:30,pid,pcpu,pmem,vsz,rss,tty,stat,start,time,comm; }
function dtopall() { for c in $(docker ps -q); do docker inspect $c -f "{{ .Name }}:"; docker top $c axo user:30,pid,comm | tail -n +2; echo "--------------"; done; }
function dsubnets() { docker network inspect $(docker network ls | awk '$3 == "bridge" { print $1 }') | jq -r '.[] | .Name + " " + .IPAM.Config[0].Subnet' -; }
function dmemlimit() { docker stats --no-stream --format "{{.MemUsage}}" | awk '{print $3}' | sort | sed 's/.$//' | numfmt --from=iec-i | awk '{s+=$1} END {printf "%.0f\n", s}' | numfmt --to=iec --format="%.3f"; }

function ssh() {
  if [ -n "${TMUX_PANE}" ]; then
    tmux rename-window -t"${TMUX_PANE}" "$*"
    command ssh "$@"
    tmux set-window-option automatic-rename "on"
    vim +q # Fix terminal
  else
    command ssh "$@"
  fi
}

function borgsize() {
  printf 'Archive\t\t\tOrig\tComp\tDedup\n'
  printf '%-16.16s\t%s\t%s\t%s\n' $(borg info --json --sort-by name --glob-archives '*' "$1" | jq '.archives[] | "\(.name) \(.stats.original_size) \(.stats.compressed_size) \(.stats.deduplicated_size)"' | sed --expression='s/^"//;s/"$//' | numfmt --field='2-4' --to=iec)
}

function convflac() {(
  set -e
  for f in *."$1"; do
    n="${f%.*}"
    ffmpeg -i "$n.$1" -compression_level 12 "$n.flac"
    exiftool -TagsFromFile "$n.$1" "-all:all>all:all" "$n.flac"
  done
)}

export EDITOR=vim

if [ -x /usr/bin/tput ] && tput setaf 1 >&/dev/null; then
  PS1='${debian_chroot:+($debian_chroot)}\[\e[01;32m\]\u@\h \[\e[01;33m\]\w \[\e[01;35m\]\$ \[\e[00m\]'
else
  PS1='${debian_chroot:+($debian_chroot)}\u@\h:\w\$ '
fi

if [ -x /usr/bin/tmux ] && [[ $- =~ i ]] && [[ -z "$TMUX" ]] && [[ -n "$SSH_TTY" ]]; then
  tmux new -A
fi
