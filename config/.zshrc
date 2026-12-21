# ###############################################################################
# ZSHRC: no framework. Was ~470 ms (nvm 300 + 2x compinit 195), now ~30 ms.
# Measure: for i in 1 2 3 4 5; do /usr/bin/time -f %e zsh -i -c exit; done
# Profile: zmodload zsh/zprof as first line, zprof as last line.
# ###############################################################################

# --- path & env ----------------------------------------------------------------
typeset -U path PATH
export OMARCHY_PATH=$HOME/.local/share/omarchy
export PNPM_HOME=$HOME/.local/share/pnpm
export FLYCTL_INSTALL=$HOME/.fly
export NVM_DIR=$HOME/.nvm
path=(
  $HOME/.vite-plus/bin                     # node/npm/bun (vite-plus), as before
  $HOME/.opencode/bin
  $HOME/.cargo/bin
  $FLYCTL_INSTALL/bin
  $HOME/.local/bin
  $OMARCHY_PATH/bin
  $PNPM_HOME/bin
  $NVM_DIR/versions/node/*/bin(Nn[-1])     # global npm CLIs of the newest nvm node, without loading nvm
  $HOME/.atuin/bin
  $path
)
export EDITOR=nano SUDO_EDITOR=nano
export BAT_THEME=ansi MANROFFOPT=-c MANPAGER="sh -c 'col -bx | bat -l man -p'"
export GTK_IM_MODULE=fcitx                 # belongs in the Hyprland env; kept so nothing changes
export MAGIC_EE_KEY_FILE=$HOME/.config/magic/ee.key

# nvm: loaded on first use only (it cost ~300 ms per shell)
nvm() { unfunction nvm; source $NVM_DIR/nvm.sh; nvm "$@" }

# --- cache: _cached <name> <cmd...> sources cmd's output; regenerated when the binary changes
_zc=${XDG_CACHE_HOME:-$HOME/.cache}/zsh
[[ -d $_zc ]] || mkdir -p $_zc
_cached() {
  local f=$_zc/$1.zsh bin=${commands[$2]}
  [[ -n $bin ]] || return 0
  if [[ ! -s $f || $bin -nt $f ]]; then
    "${@:2}" >| $f 2>/dev/null || { rm -f $f; return 0 }
    zcompile $f 2>/dev/null
  fi
  source $f
}

# --- options & history ---------------------------------------------------------
HISTFILE=$HOME/.zsh_history HISTSIZE=50000 SAVEHIST=10000
setopt extended_history hist_expire_dups_first hist_ignore_dups hist_ignore_space hist_verify share_history
setopt auto_cd auto_pushd pushd_ignore_dups pushd_minus complete_in_word always_to_end
setopt interactive_comments long_list_jobs no_flow_control

# --- completion: full check at most once a day, else trust the dump ------------
autoload -Uz compinit
zmodload zsh/complist
() {
  if (( $# )); then compinit -C -d $_zc/zcompdump
  else compinit -d $_zc/zcompdump; { zcompile $_zc/zcompdump } &!
  fi
} $_zc/zcompdump(N.mh-24)
zstyle ':completion:*' matcher-list 'm:{[:lower:][:upper:]}={[:upper:][:lower:]}' 'r:|=*' 'l:|=* r:|=*'
zstyle ':completion:*' menu select
zstyle ':completion:*' special-dirs true
zstyle ':completion:*' use-cache yes
zstyle ':completion:*' cache-path $_zc/compcache
zstyle ':completion:*' list-colors ${(s.:.)LS_COLORS}
zstyle ':completion:*:cd:*' tag-order local-directories directory-stack path-directories
zstyle ':completion:*:*:*:*:processes' command "ps -u $USER -o pid,user,comm -w -w"
zstyle ':completion:*:*:kill:*:processes' list-colors '=(#b) #([0-9]#) ([0-9a-z-]#)*=01;34=0=01'

# --- keys (emacs; atuin rebinds Up and Ctrl-R below) ---------------------------
bindkey -e
autoload -Uz edit-command-line up-line-or-beginning-search down-line-or-beginning-search
zle -N edit-command-line
zle -N up-line-or-beginning-search
zle -N down-line-or-beginning-search
bindkey '^X^E' edit-command-line
bindkey '^[[A' up-line-or-beginning-search
bindkey '^[OA' up-line-or-beginning-search
bindkey '^[[B' down-line-or-beginning-search
bindkey '^[OB' down-line-or-beginning-search
bindkey '^[[1;5C' forward-word
bindkey '^[[1;5D' backward-word
bindkey '^[[3;5~' kill-word
bindkey '^[[3~' delete-char
bindkey '^[[H' beginning-of-line
bindkey '^[OH' beginning-of-line
bindkey '^[[F' end-of-line
bindkey '^[OF' end-of-line
bindkey '^[[Z' reverse-menu-complete
bindkey ' ' magic-space

# --- aliases & functions (only what history shows in use) -----------------------
git_current_branch() { git branch --show-current 2>/dev/null }
git_main_branch() {
  local b
  for b in main trunk mainline default master; do
    git show-ref -q --verify refs/heads/$b && { print $b; return }
  done
  print master
}
alias gl='git pull' gco='git checkout' gcb='git checkout -b' gcm='git checkout $(git_main_branch)'
alias gcam='git commit --all --message' gpsup='git push --set-upstream origin $(git_current_branch)'
alias ls='eza -lh --group-directories-first --icons=auto' lsa='ls -a' ll='ls -lh' l='ls -lah'
alias lt='eza --tree --level=2 --long --icons --git'
alias ..='cd ..' ...='cd ../..' ....='cd ../../..' md='mkdir -p' k=kubectl
alias -- -='cd -'
for _i in {1..9}; do alias $_i="cd -$_i"; done; unset _i
alias grep='grep --color=auto --exclude-dir={.bzr,CVS,.git,.hg,.svn,.idea,.tox,.venv,venv}'
open() { xdg-open "$@" >/dev/null 2>&1 &! }

# cd = zoxide-backed (omarchy's zd)
_cached zoxide zoxide init zsh
zd() {
  if (( ! $# )); then builtin cd ~
  elif [[ -d $1 || $1 == -* || $# -gt 1 ]]; then builtin cd "$@"
  elif z "$@"; then printf '\U000F17A9 '; pwd
  else print -u2 "Error: Directory not found"; return 1
  fi
}
alias cd=zd

# --- personal (was ai.env, aliases.env, completion-for-pnpm.zsh) -------------
export RTK_TELEMETRY_DISABLED=1 CLAUDE_CODE_NO_FLICKER=1
export GITHUB_USER=urbanisierung
export JAVA_HOME=/usr/lib/jvm/java-25-openjdk
export MAGICK_CONFIGURE_PATH=$HOME/.config/ImageMagick.policy.xml

alias pccd='CLAUDE_CONFIG_DIR=~/.claude-personal claude'
alias ppccd='CLAUDE_CONFIG_DIR=~/.claude-personal claude --dangerously-skip-permissions'
alias ggcam='git add -A && git commit -m' ggrev='git reset --mixed HEAD~1' gres='git reset --hard HEAD'
alias backup='(source ~/.config/envvars/backup.env && magic backup run)'  # was homebackup.mjs; subshell keeps ZIP_PASS out of the shell
alias update='sudo dnf upgrade --refresh && hyprpm update && hyprpm enable hyprexpo'
alias update2='sudo dnf upgrade --refresh --exclude="systemd*,java-25-openjdk*" && hyprpm update && hyprpm enable hyprexpo'
alias extmon=arandr
alias fix-portal='xdg-open http://$(ip --oneline route get 1.1.1.1 | awk "{print \$3}")'
alias chrome-insecure="google-chrome --ignore-certificate-errors --disable-web-security --user-data-dir=$HOME/docs/chrome-temp"
alias narro-chrome="google-chrome --new-window --ozone-platform=wayland --remote-debugging-port=9222 --user-data-dir=$HOME/.narro-chrome"
alias narro-rec='npx @getnarro/cli record recording --connect --html demo.html'

# pnpm completion (tabtab: asks pnpm on Tab, costs nothing at startup)
_pnpm_completion() {
  local reply si=$IFS
  IFS=$'\n' reply=($(COMP_CWORD="$((CURRENT-1))" COMP_LINE="$BUFFER" COMP_POINT="$CURSOR" SHELL=zsh pnpm completion-server -- "${words[@]}"))
  IFS=$si
  if [[ $reply == __tabtab_complete_files__ ]]; then _files; else _describe 'values' reply; fi
}
compdef _pnpm_completion pnpm

# work/private bits, not in this public repo (see scripts/zsh-install.sh)
[[ -r ~/.zshrc.local ]] && source ~/.zshrc.local
[[ -r ~/github.com/urbanisierung/ai-kit-personal/dotfiles/.zshrc.ai ]] && source ~/github.com/urbanisierung/ai-kit-personal/dotfiles/.zshrc.ai

# --- tools (cached init scripts) -------------------------------------------------
_cached fzf fzf --zsh                       # Ctrl-T files, Alt-C dirs, ** completion
_cached atuin atuin init zsh                # after fzf: atuin owns Ctrl-R and Up
_cached wt wt config shell init zsh
_cached entire entire completion zsh
_cached kubectl kubectl completion zsh      # `k` completes too (aliases expand)
_cached magic magic init zsh

# --- prompt: agnoster look on two lines, one git call, no prompt_subst ----------
# kubeon/kubeoff toggle the k8s context segment (off by default, as before)
# PROMPT_GIT_UNTRACKED=no skips the scan for untracked files (faster in huge repos)
# git colours: red ± = tracked changes not added, yellow ✚ = all staged, violet ?
# = only new untracked files, orange = clean but behind upstream (pull), green =
# clean. ? also marks untracked files next to ± or ✚. ⇣N behind / ⇡N ahead of the
# last fetch.
# A background `git fetch` keeps ⇣ current: at most every PROMPT_GIT_FETCH_MIN
# minutes (default 5) per repo; 0 turns it off. The result shows on the next prompt.
kubeon() { _p_kube=1 }
kubeoff() { _p_kube= }
zmodload -F zsh/datetime p:EPOCHSECONDS
typeset -gA _p_fetched
_p_seg() {
  if [[ -n $_p_bg && $1 != $_p_bg ]]; then _p+="%K{$1}%F{$_p_bg}"$''"%F{$2}"
  else _p+="%K{$1}%F{$2}"; fi
  _p_bg=$1 _p+=" $3 "
}
_p_ingit() {
  local d=$PWD
  while true; do
    [[ -e $d/.git ]] && { _p_root=$d; return 0 }
    [[ $d == / || -z $d ]] && return 1
    d=${d:h}
  done
}
_p_fetch() {
  local min=${PROMPT_GIT_FETCH_MIN:-5}
  (( min > 0 )) || return
  (( EPOCHSECONDS - ${_p_fetched[$_p_root]:-0} < min * 60 )) && return
  _p_fetched[$_p_root]=$EPOCHSECONDS
  # skip if any shell (or you) fetched recently; worktrees just use the timer
  local recent=( $_p_root/.git/FETCH_HEAD(Nmm-$min) )
  (( $#recent )) && return
  # never prompt for credentials; detached so no job notices
  ( GIT_TERMINAL_PROMPT=0 \
    GIT_SSH_COMMAND="${GIT_SSH_COMMAND:-ssh} -o BatchMode=yes -o ConnectTimeout=5" \
    command git -C $_p_root fetch --quiet --no-auto-maintenance &>/dev/null & )
}
_prompt() {
  local st=$? sym= out b kc ctx
  _p= _p_bg=
  (( st )) && sym+='%F{red}✘'
  (( UID == 0 )) && sym+='%F{yellow}⚡'
  (( ${#jobstates} )) && sym+='%F{cyan}⚙'
  _p_seg black default "${sym:+$sym }%f%n@%m"
  _p_seg blue black '%~'
  if [[ -n $_p_kube ]]; then
    kc=${${KUBECONFIG:-$HOME/.kube/config}%%:*}
    [[ -r $kc ]] && ctx=${${(M)${(f)"$(<$kc)"}:#current-context:*}#current-context: }
    [[ -n $ctx ]] && _p_seg cyan black "⎈ ${ctx//\%/%%}"
  fi
  if _p_ingit && out=$(GIT_OPTIONAL_LOCKS=0 command git status --porcelain=v2 --branch \
      --untracked-files=${PROMPT_GIT_UNTRACKED:-normal} 2>/dev/null); then
    out=$'\n'$out
    b=${${out#*$'\n'\# branch.head }%%$'\n'*}
    [[ $b == '(detached)' ]] && b="➦ ${${${out#*$'\n'\# branch.oid }%%$'\n'*}[1,7]}"
    b=$''" ${b//\%/%%}"
    local staged= dirty= new= ab= ahead=0 behind=0
    [[ $out == *$'\n'[12u]' '[^.]* ]] && staged=' ✚'
    [[ $out == *$'\n'[12u]' '?[^.]* ]] && dirty=' ±'
    [[ $out == *$'\n''? '* ]] && new=' ?'
    if [[ $out == *$'\n''# branch.ab '* ]]; then
      ab=${${out#*$'\n'\# branch.ab }%%$'\n'*}   # "+A -B" vs. last fetched upstream
      ahead=${${ab%% *}#+} behind=${${ab##* }#-}
    fi
    ab=
    (( behind )) && ab+=" ⇣$behind"
    (( ahead )) && ab+=" ⇡$ahead"
    # fixed 256 colours, not the theme's pastel ANSI ones: text/background
    # contrast stays >= 5:1 (WCAG AA) whatever the terminal theme is
    if [[ -n $dirty ]]; then _p_seg 160 231 "%B$b$staged$dirty$new$ab%b"   # not added: red, white text (5.4:1)
    elif [[ -n $staged ]]; then _p_seg 220 16 "%B$b$staged$new$ab%b"      # all added, not committed: yellow (15:1)
    elif [[ -n $new ]]; then _p_seg 141 16 "%B$b$new$ab%b"                # only untracked files: violet (7.7:1)
    elif (( behind )); then _p_seg 208 16 "%B$b$ab%b"                     # clean, pull needed: orange (8.7:1)
    else _p_seg 34 16 "%B$b$ab%b"; fi                                     # clean (maybe ⇡ push): green (7.1:1)
    [[ $out == *$'\n''# branch.upstream '* ]] && _p_fetch
  fi
  # two lines: dir + git above, cursor below (❯ red if the last command failed)
  PROMPT="$_p%k%F{$_p_bg}"$''"%f"$'\n''%F{%(?.34.red)}❯%f '
}
precmd_functions=(_prompt ${precmd_functions:#_prompt})

# --- autosuggestions last (wraps widgets defined above) --------------------------
ZSH_AUTOSUGGEST_MANUAL_REBIND=1 ZSH_AUTOSUGGEST_BUFFER_MAX_SIZE=200
for _f in /usr/share/zsh-autosuggestions/zsh-autosuggestions.zsh \
  $HOME/.oh-my-zsh/custom/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh; do
  [[ -r $_f ]] && { source $_f; break }
done
unset _f

# --- PATH hygiene: drop relative (./bin) and missing entries -------------------
path=(${path:#[^/]*})
path=($^path(N-/))
