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

# --- prompt: agnoster look on two lines, no framework, no prompt_subst (docs/prompt.md)
# git data comes from a background worker, PR/CI from a cached `gh` call; both repaint
# the prompt when they arrive. Nothing from the outside is eval'd, and every external
# string goes through _p_esc (control characters out, % doubled).
# git colours: red = tracked changes not added or conflict, yellow = all staged, violet =
# only untracked, orange = behind upstream (pull), green = clean, grey = not yet updated.
# A background `git fetch` keeps the counts current: at most every PROMPT_GIT_FETCH_MIN
# minutes (default 5) per repo; 0 turns it off.
# Switches (~/.zshrc.local): PROMPT_TRANSIENT=0 PROMPT_PR=0 PROMPT_GIT_WAIT_MS=60
# PROMPT_GIT_UNTRACKED=no PROMPT_SLOW_S=3. kubeon/kubeoff pin the k8s context.
kubeon() { _p_kube=1 }
kubeoff() { _p_kube= }
zmodload -F zsh/datetime p:EPOCHSECONDS p:EPOCHREALTIME b:strftime
zmodload zsh/zselect
zmodload -F zsh/system p:sysparams
export VIRTUAL_ENV_DISABLE_PROMPT=1
typeset -gA _p_fetched _p_gitlast
typeset -g _p_git= _p_gfd= _p_gpid= _p_pfd= _p_pfile= _p_root= _p_show= _p_done= _p_t0= _p_buf=
# user@host is always shown as root or in a container (SSH is checked per prompt)
_p_priv=
[[ $UID == 0 || -e /run/.containerenv || -e /.dockerenv ]] && _p_priv=1

_p_esc() { REPLY=${${1//[[:cntrl:]]/}//\%/%%} }
_p_seg() {
  if [[ -n $_p_bg && $1 != $_p_bg ]]; then _p+="%K{$1}%F{$_p_bg}"$''"%F{$2}"
  else _p+="%K{$1}%F{$2}"; fi
  _p_bg=$1 _p+=" $3 "
}
_p_ingit() {
  local d=$PWD
  while true; do
    [[ -e $d/.git ]] && { _p_root=$d; return 0 }
    [[ $d == / || -z $d ]] && break
    d=${d:h}
  done
  _p_root=
  return 1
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

# directory: org/repo/sub below ~/github.com, repo name bold, deep paths cut
_p_dirname() {
  local r=$_p_root base rel head parts
  if [[ -z $r ]]; then
    base=${(D)PWD}
    [[ $PWD == $HOME/github.com/* ]] && base=${PWD#$HOME/github.com/}
    _p_esc $base; _p_dir=$REPLY _p_name=${REPLY:t}
    return
  fi
  base=${(D)r}
  [[ $r == $HOME/github.com/* ]] && base=${r#$HOME/github.com/}
  [[ $base == */* ]] && head=${base%/*}/
  _p_esc ${base##*/}; _p_name=$REPLY
  _p_esc $head; _p_dir="$REPLY%B$_p_name%b"
  parts=( ${(s:/:)${PWD#$r}} )
  (( $#parts > 3 )) && parts=( … $parts[-2,-1] )
  (( $#parts )) && { _p_esc ${(j:/:)parts}; _p_dir+=/$REPLY }
}

# git worker, runs in a subshell: one line of \x1f separated fields
_p_gitjob() {
  setopt localoptions extendedglob
  trap '' INT
  local out l k gd br= oid= up=0 ahead=0 behind=0 conf=0 staged=0 changed=0 new=0 stash=0
  local op= main= miss=0 remote=0 gh=0 ref
  local -x GIT_OPTIONAL_LOCKS=0
  out=$(exec git -C $_p_root status --porcelain=v2 --branch --show-stash \
    --untracked-files=${PROMPT_GIT_UNTRACKED:-normal} 2>/dev/null) || return
  for l in ${(f)out}; do
    case $l in
      ('# branch.oid '*) oid=${l#\# branch.oid } ;;
      ('# branch.head '*) br=${l#\# branch.head } ;;
      ('# branch.upstream '*) up=1 ;;
      ('# branch.ab '*) k=${l#\# branch.ab +}; ahead=${k%% *} behind=${k##*-} ;;
      ('# stash '*) stash=${l#\# stash } ;;
      ('u '*) (( ++conf )) ;;
      ('? '*) (( ++new )) ;;
      ([12]' '*) [[ $l[3] != . ]] && (( ++staged )); [[ $l[4] != . ]] && (( ++changed )) ;;
    esac
  done
  [[ $br == '(detached)' ]] && br=
  # the real git dir (a file in linked worktrees and submodules), found without a fork
  gd=$_p_root/.git
  if [[ -f $gd ]]; then
    gd=${"$(<$gd)"#gitdir: }
    [[ $gd == /* ]] || gd=$_p_root/$gd
  fi
  if [[ -d $gd/rebase-merge ]]; then
    op=REBASE                         # no numbers yet while the todo list is open
    [[ -r $gd/rebase-merge/msgnum && -r $gd/rebase-merge/end ]] &&
      op+=" $(<$gd/rebase-merge/msgnum)/$(<$gd/rebase-merge/end)"
    ref=$(<$gd/rebase-merge/head-name)
  elif [[ -d $gd/rebase-apply ]]; then
    op=REBASE; [[ -e $gd/rebase-apply/applying ]] && op=AM
    op+=" $(<$gd/rebase-apply/next)/$(<$gd/rebase-apply/last)"
    [[ -r $gd/rebase-apply/head-name ]] && ref=$(<$gd/rebase-apply/head-name)
  elif [[ -e $gd/MERGE_HEAD ]]; then op=MERGE
  elif [[ -e $gd/CHERRY_PICK_HEAD ]]; then op=CHERRY-PICK
  elif [[ -e $gd/REVERT_HEAD ]]; then op=REVERT
  elif [[ -e $gd/BISECT_LOG ]]; then op=BISECT
  fi
  [[ $ref == refs/heads/* ]] && br=${ref#refs/heads/}
  # commits of origin's default branch that are missing here (origin/HEAD, main, master)
  local -A refs
  for l in ${(f)"$(command git -C $_p_root for-each-ref --format='%(refname:lstrip=3) %(symref)' \
      refs/remotes/origin/HEAD refs/remotes/origin/main refs/remotes/origin/master)"}; do
    refs[${l%% *}]=${l#* }
  done
  if [[ -n $refs[HEAD] ]]; then main=${refs[HEAD]#refs/remotes/origin/}
  elif (( ${+refs[main]} )); then main=main
  elif (( ${+refs[master]} )); then main=master
  fi
  [[ -n $main && $main != "$br" && $oid != '(initial)' ]] &&
    miss=$(command git -C $_p_root rev-list --count HEAD..refs/remotes/origin/$main 2>/dev/null)
  # remotes, straight from the config file (worktrees share the main one)
  [[ -r $gd/commondir ]] && { k=$(<$gd/commondir); [[ $k == /* ]] && gd=$k || gd=$gd/$k }
  k=
  [[ -r $gd/config ]] && k=$(<$gd/config)
  [[ $k == *'[remote '* ]] && remote=1
  [[ $k == *url[[:blank:]]#=[^$'\n']#github.com* ]] && gh=1
  local f=( "$_p_root" "$br" "$oid" $up $ahead $behind $conf $staged $changed $new $stash
    "$op" "$main" "${miss:-0}" $remote $gh )
  f[2,-1]=( "${(@)f[2,-1]//[[:cntrl:]]/}" )   # file-sourced values must not shift fields
  print -rn -- ${(pj:\x1f:)f}
}

# read the worker's answer; _p_gitlast keeps it per repo for slow prompts
_p_gitread() {
  local data= f
  IFS= read -r -u $_p_gfd -d '' data
  exec {_p_gfd}<&-
  _p_gfd=
  f=( "${(@ps:\x1f:)data}" )
  if (( $#f == 16 )); then _p_gitlast[$f[1]]=$data
  else unset "_p_gitlast[$_p_root]"; fi
}
_p_gitdrop() {
  [[ -n $_p_gfd ]] || return 0
  [[ -o zle ]] && zle -F $_p_gfd 2>/dev/null
  # a result that is already there is still worth caching
  if zselect -t 0 -r $_p_gfd 2>/dev/null; then _p_gitread
  else
    # still running: stop it and its git, or quick Enters pile them up in a slow repo
    (( _p_gpid > 1 )) && { pkill -P $_p_gpid; kill $_p_gpid } 2>/dev/null
    exec {_p_gfd}<&-; _p_gfd=
  fi
}
# fresh data for the current repo: fetch and PR/CI
_p_fresh() {
  _p_git=$_p_gitlast[$_p_root] _p_gstale=
  local f=( "${(@ps:\x1f:)_p_git}" )
  (( $#f == 16 )) || return 0
  (( f[4] || f[15] )) && _p_fetch
  _p_prcheck "$f[@]"
}
_p_gitdone() {
  [[ $1 == $_p_gfd ]] || { zle -F $1; return }
  zle -F $1
  _p_gitread
  _p_fresh
  _p_repaint
}

# --- PR / CI: cache file per repo+branch: time oid ahead ok|err number draft review state
_p_prpath() { # root branch -> REPLY
  local s="$1"$'\n'"$2" c h=5381
  for c in ${(s::)s}; do (( h = (h * 33 + #c) & 0xffffffffff )); done
  REPLY=$_zc/pr/$h-${${2//[^A-Za-z0-9._-]/_}[1,40]}
}
_p_prjob() { # file oid ahead branch
  trap '' INT HUP PIPE
  local line res=err t=()
  (( $+commands[timeout] )) && t=(timeout 20)
  line=$(cd -q $_p_root && GH_PROMPT_DISABLED=1 GH_NO_UPDATE_NOTIFIER=1 command $t gh api graphql \
    -F owner='{owner}' -F name='{repo}' -f ref="refs/heads/$4" -f query='
      query($owner:String!,$name:String!,$ref:String!){repository(owner:$owner,name:$name){
        ref(qualifiedName:$ref){target{... on Commit{statusCheckRollup{state}}}
          associatedPullRequests(first:1,states:OPEN){nodes{number isDraft reviewDecision}}}}}' \
    --jq '.data.repository.ref | .associatedPullRequests.nodes[0] as $p |
      "\($p.number // "-") \($p.isDraft // false) \($p.reviewDecision // "-") \(.target.statusCheckRollup.state // "-")"' \
    </dev/null 2>/dev/null) && res=ok
  [[ $res == ok ]] || line=
  print -r -- "$EPOCHSECONDS $2 $3 $res ${line%%$'\n'*}" >| $1.$$.tmp && mv -f $1.$$.tmp $1
  rm -f $1.lock
  print done 2>/dev/null             # nobody may be listening any more
}
_p_prcheck() { # the git fields
  [[ ${PROMPT_PR:-1} != 0 && $16 == 1 && -n $2 && $3 != '(initial)' ]] || return 0
  (( $+commands[gh] )) || return 0
  local f c age want=300 l
  _p_prpath "$1" "$2"; f=$REPLY
  if [[ -r $f ]]; then
    c=( ${=$(<$f)} )
    [[ $c[1] == <-> ]] || c[1]=0        # never feed file content to arithmetic
    (( age = EPOCHSECONDS - c[1] ))
    [[ $c[8] == (PENDING|EXPECTED) ]] && want=60
    # new HEAD or pushed: ask now, unless the last call failed
    [[ $c[4] == ok && ( $c[2] != $3 || $c[3] != $5 ) ]] && want=0
    (( age >= want )) || return 0
  fi
  [[ -d $_zc/pr ]] || mkdir -p $_zc/pr
  l=( $f.lock(Nms-30) )            # another shell is asking right now
  (( $#l )) && return 0
  : >| $f.lock
  _p_prdrop
  _p_pfile=$f
  exec {_p_pfd}< <(_p_prjob $f $3 $5 $2)
  [[ -o zle ]] && zle -F $_p_pfd _p_prdone
  return 0
}
_p_prdrop() { # the job itself goes on and still writes its cache file
  [[ -n $_p_pfd ]] || return 0
  [[ -o zle ]] && zle -F $_p_pfd 2>/dev/null
  exec {_p_pfd}<&-
  _p_pfd=
}
_p_prdone() {
  zle -F $1
  [[ $1 == $_p_pfd ]] || return
  _p_prdrop
  _p_repaint
}
_p_prseg() { # from the cache; every field is checked, nothing is printed verbatim
  local f=( "${(@ps:\x1f:)_p_git}" ) c s=
  [[ ${PROMPT_PR:-1} != 0 && $#f == 16 && $f[16] == 1 && -n $f[2] ]] || return 0
  _p_prpath "$f[1]" "$f[2]"
  [[ -r $REPLY ]] || return 0
  c=( ${=$(<$REPLY)} )
  [[ $c[4] == ok ]] || return 0
  if [[ $c[5] == <-> ]]; then
    s="#$c[5]"
    [[ $c[6] == true ]] && s+=' draft'
  fi
  # a result for an older HEAD says nothing about this one
  [[ $c[2] != $f[3] || $c[3] != $f[5] ]] && [[ $c[8] == (SUCCESS|FAILURE|ERROR) ]] && c[8]=PENDING
  case $c[8] in
    (SUCCESS) s+=' %F{46}✓%F{255}' ;;
    (FAILURE|ERROR) s+=' %B%F{196}✗%b%F{255}' ;;
    (PENDING|EXPECTED) s+=' %F{220}●%F{255}' ;;
  esac
  if [[ $c[5] == <-> ]]; then
    case $c[7] in
      (APPROVED) s+=' %F{46}✔%F{255}' ;;
      (CHANGES_REQUESTED) s+=' %F{214}±%F{255}' ;;
    esac
  fi
  [[ -n $s ]] && _p_seg 236 255 "${s# }"
}

_p_gitseg() {
  local f=( "${(@ps:\x1f:)_p_git}" ) t
  (( $#f == 16 )) || return 0
  local br=$f[2] oid=$f[3] up=$f[4] ahead=$f[5] behind=$f[6] conf=$f[7] staged=$f[8]
  local changed=$f[9] new=$f[10] stash=$f[11] op=$f[12] main=$f[13] miss=$f[14]
  _p_esc "${br:-➦ ${oid[1,7]}}"; t=$''" $REPLY"
  [[ -n $op ]] && { _p_esc $op; t+=" $REPLY" }
  (( conf )) && t+=" ✖$conf"
  (( staged )) && t+=" ✚$staged"
  (( changed )) && t+=" ±$changed"
  (( new )) && t+=" ?$new"
  (( stash )) && t+=" ⚑$stash"
  (( behind )) && t+=" ⇣$behind"
  (( ahead )) && t+=" ⇡$ahead"
  [[ $up == 0 && -n $br ]] && t+=' ⇡?'
  (( miss )) && { _p_esc $main; t+=" $REPLY⇣$miss" }
  t="%B$t%b"
  # fixed 256 colours, not the theme's pastel ANSI ones: text/background
  # contrast stays >= 5:1 (WCAG AA) whatever the terminal theme is
  if [[ -n $_p_gstale ]]; then _p_seg 240 231 $t        # last known, being updated
  elif (( changed || conf )); then _p_seg 160 231 $t    # not added: red, white text (5.4:1)
  elif (( staged )); then _p_seg 220 16 $t              # all added, not committed: yellow (15:1)
  elif (( new )); then _p_seg 141 16 $t                 # only untracked files: violet (7.7:1)
  elif (( behind )); then _p_seg 208 16 $t              # clean, pull needed: orange (8.7:1)
  else _p_seg 34 16 $t; fi                              # clean (maybe ⇡ push): green (7.1:1)
}

# --- right prompt: k8s/gcloud context, duration, clock. No forks: files are read directly
_p_kctx() { # -> REPLY = context[/namespace] of the current kube context
  setopt localoptions extendedglob
  local kc l cur= name= ns= found= in=
  local -a lines
  REPLY=
  for kc in ${(s.:.)${KUBECONFIG:-$HOME/.kube/config}}; do
    [[ -r $kc ]] && lines+=( "${(@f)$(<$kc)}" )
  done
  l=${lines[(r)current-context:*]}
  cur=${(Q)${${l#current-context:}##[[:space:]]#}%%[[:space:]]#}
  [[ -n $cur ]] || return 0
  for l in $lines 'end:'; do
    if [[ $l == [[:space:]]#-\ * || $l == [^[:space:]-]* ]]; then   # next item or section
      [[ -n $in && $name == "$cur" ]] && { found=$ns; break }
      name= ns=
      [[ $l == [^[:space:]-]* ]] && { in=; [[ $l == contexts:* ]] && in=1; continue }
    fi
    [[ -n $in ]] || continue
    l=${l##[[:space:]-]#}
    case $l in
      (name:*) name=${(Q)${l##name:[[:space:]]#}} ;;
      (namespace:*) ns=${(Q)${l##namespace:[[:space:]]#}} ;;
    esac
  done
  REPLY=$cur${found:+/$found}
}
_p_gproj() { # -> REPLY = gcloud project
  setopt localoptions extendedglob
  local d=${CLOUDSDK_CONFIG:-$HOME/.config/gcloud} c=$CLOUDSDK_ACTIVE_CONFIG_NAME l in=
  REPLY=$CLOUDSDK_CORE_PROJECT
  [[ -n $REPLY ]] && return
  [[ -z $c && -r $d/active_config ]] && c=$(<$d/active_config)
  [[ -r $d/configurations/config_${c:-default} ]] || return 0
  for l in "${(@f)$(<$d/configurations/config_${c:-default})}"; do
    [[ $l == \[* ]] && in=$l
    [[ $in == '[core]' && $l == project[[:space:]]#=* ]] && REPLY=${${l#*=}##[[:space:]]#}
  done
}
_p_cloud() { # icon name -> adds to _p_r, red for prod
  local c=39
  [[ ${2:l} == *prod* ]] && c=196
  _p_esc $2
  [[ -n $REPLY ]] && _p_r+=( "%F{$c}$1 $REPLY%f" )
}
_p_fmt() { # seconds -> REPLY
  local s=$1
  if (( s < 60 )); then REPLY=${s}s
  elif (( s < 3600 )); then REPLY=$(( s / 60 ))m$(( s % 60 ))s
  else REPLY=$(( s / 3600 ))h${(l:2::0:)$(( s % 3600 / 60 ))}m; fi
}
_p_rrender() {
  local -a _p_r
  if [[ -n $_p_kube || $_p_show == k ]]; then _p_kctx; _p_cloud ⎈ "$REPLY"; fi
  if [[ $_p_show == g ]]; then _p_gproj; _p_cloud ☁ "$REPLY"; fi
  [[ -n $_p_dur ]] && _p_r+=( "%F{220}$_p_dur%f" )
  _p_r+=( "%F{244}$_p_time%f" )
  RPROMPT=${(j:  :)_p_r}
}

# which cloud does the command being typed talk to? first word of the last list/pipeline part
_p_cmd() { # buffer -> REPLY = k | g | ''
  local x
  local -a w
  REPLY=
  for x in ${(z)1}; do
    case $x in
      (';'|'|'|'||'|'&&'|'&'|'|&'|'('|')'|'{'|'&!'|'&|') w=() ;;
      (*) w+=( "$x" ) ;;
    esac
  done
  while (( $#w )); do
    case $w[1] in
      (-u|-g) w=( "${(@)w[3,-1]}" ) ;;
      (sudo|env|command|nocorrect|noglob|time|then|do|else|if|while|-*|*=*) shift w ;;
      (*) break ;;
    esac
  done
  case ${w[1]:t} in
    (kubectl|k|helm|k9s|kubectx|kubens|stern) REPLY=k ;;
    (gcloud|gsutil|bq) REPLY=g ;;
  esac
}

# --- drawing
# ghostty adds OSC 133 marks to PROMPT after our precmd: keep them on later assignments
_p_setprompt() {
  setopt localoptions extendedglob
  local new=$1 s=$'\e]133;' e=$'\a'
  [[ $PROMPT == (#b)*('%{'$s'P'[^$e]#$e'%}')* ]] && new=${new//$'\n'/$'\n'$match[1]}
  [[ $PROMPT == (#b)*('%{'$s'A'[^$e]#$e'%}')* ]] && new=$match[1]$new
  [[ $PROMPT == (#b)*('%{'$s'B'[^$e]#$e'%}')* ]] && new+=$match[1]
  PROMPT=$new
}
_p_render() { # builds _p_new from the collected state
  local -a sym
  _p= _p_bg=
  (( _p_st )) && sym+=( "%F{red}✘ $_p_st${_p_sig:+ $_p_sig}" )
  (( _p_jobs )) && sym+=( "%F{cyan}⚙$_p_jobs" )
  [[ -n $_p_priv$SSH_CONNECTION$SSH_TTY ]] && sym+=( '%f%n@%m' )
  (( $#sym )) && _p_seg black default "${(j:  :)sym}%f"
  _p_seg blue black $_p_dir
  [[ -n $VIRTUAL_ENV ]] && { _p_esc ${VIRTUAL_ENV:t}; _p_seg 238 255 "($REPLY)" }
  if [[ -n $_p_root ]]; then _p_gitseg; _p_prseg; fi
  # two lines: dir + git above, cursor below (❯ red if the last command failed)
  _p_new="$_p%k%F{$_p_bg}"$''"%f"$'\n'"%F{$_p_col}❯%f "
}
_p_repaint() {
  [[ -z $_p_done ]] || return 0      # the line is already accepted
  _p_render
  _p_setprompt $_p_new
  zle reset-prompt
}

_p_preexec() { _p_t0=$EPOCHREALTIME }
_prompt() {
  local st=$? jobs=${#jobstates} d
  # status and duration belong to a command; an empty Enter has neither
  _p_st=0 _p_sig= _p_dur= _p_done= _p_show= _p_buf=
  if [[ -n $_p_t0 ]]; then
    _p_st=$st
    (( st > 128 && st < 160 )) && _p_sig=$signals[st-127]
    (( d = EPOCHREALTIME - _p_t0 ))
    (( d >= ${PROMPT_SLOW_S:-3} )) && { _p_fmt ${d%.*}; _p_dur=$REPLY }
  fi
  _p_t0= _p_jobs=$jobs _p_col=34
  (( _p_st )) && _p_col=red
  strftime -s _p_time %H:%M $EPOCHSECONDS

  _p_gitdrop
  _p_git= _p_gstale=
  if _p_ingit; then
    exec {_p_gfd}< <(_p_gitjob 2>/dev/null)
    _p_gpid=$sysparams[procsubstpid]     # $! is 0 here
    if zselect -t $(( ${PROMPT_GIT_WAIT_MS:-60} / 10 )) -r $_p_gfd; then
      _p_gitread
      _p_fresh
    else
      _p_git=$_p_gitlast[$_p_root] _p_gstale=1
      [[ -o zle ]] && zle -F $_p_gfd _p_gitdone
    fi
  fi
  _p_dirname
  _p_render
  PROMPT=$_p_new
  _p_rrender
}

# show ⎈ / ☁ while typing a command that needs it
_p_typing() {
  [[ -z $_p_done && $BUFFER != "$_p_buf" ]] || return 0
  _p_buf=$BUFFER
  _p_cmd $BUFFER
  [[ $REPLY != $_p_show ]] || return 0
  _p_show=$REPLY
  _p_rrender
  zle reset-prompt
}
# transient prompt: the accepted line keeps only time (of Enter), name and ❯
_p_finish() {
  _p_done=1
  [[ ${PROMPT_TRANSIENT:-1} != 0 && $CONTEXT == start ]] || return 0
  local t
  strftime -s t %H:%M $EPOCHSECONDS
  _p_setprompt "%F{244}$t%f $_p_name %F{$_p_col}❯%f "
  RPROMPT=
  zle reset-prompt
}
if [[ -o zle ]]; then
  autoload -Uz add-zle-hook-widget
  zle -N _p_typing
  zle -N _p_finish
  add-zle-hook-widget line-pre-redraw _p_typing
  add-zle-hook-widget line-finish _p_finish
fi
precmd_functions=(_prompt ${precmd_functions:#_prompt})
preexec_functions=(_p_preexec ${preexec_functions:#_p_preexec})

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
