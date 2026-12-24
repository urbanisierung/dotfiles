#!/usr/bin/env zsh
# prompt-test.zsh: tests the "prompt" section of config/.zshrc in a temp HOME (see docs/prompt.md)
emulate -R zsh
setopt extended_glob
export LANG=C.UTF-8 LC_ALL=C.UTF-8
zmodload zsh/datetime zsh/zselect

root=${0:A:h:h}
tmp=$(mktemp -d) || exit 1
sock=prompttest$$
trap 'tmux -L $sock kill-server &>/dev/null; rm -rf $tmp' EXIT INT TERM

export HOME=$tmp/home XDG_CACHE_HOME=$tmp/cache GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@t GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@t
unset SSH_CONNECTION SSH_TTY KUBECONFIG VIRTUAL_ENV CLOUDSDK_CONFIG CLOUDSDK_CORE_PROJECT CLOUDSDK_ACTIVE_CONFIG_NAME
unset GIT_DIR GIT_WORK_TREE PROMPT_PR PROMPT_TRANSIENT PROMPT_SLOW_S PROMPT_GIT_UNTRACKED
mkdir -p $HOME $XDG_CACHE_HOME/zsh $tmp/bin

# fake gh: logs every call, answers with the content of $tmp/gh.out, fails without it
cat >$tmp/bin/gh <<EOS
#!/bin/sh
[ -f $tmp/ghslow ] && sleep 1
echo "\$*" | tr '\\n' ' ' >>$tmp/gh.log; echo >>$tmp/gh.log
[ -f $tmp/gh.out ] && cat $tmp/gh.out || exit 1
EOS
chmod +x $tmp/bin/gh
path=($tmp/bin $path)
: >$tmp/gh.log

sed -n '/^# --- prompt:/,/^# --- autosuggestions/{/^# --- autosuggestions/!p;}' $root/config/.zshrc >$tmp/prompt.zsh
_zc=$XDG_CACHE_HOME/zsh
source $tmp/prompt.zsh || exit 1
PROMPT_GIT_WAIT_MS=5000 PROMPT_GIT_FETCH_MIN=0 _p_priv=

integer fails=0 passes=0
ok() { (( ++passes )) }
ko() { (( ++fails )); print -r -- "FAIL $1"; [[ -n $2 ]] && print -r -- "     got: ${(V)2}" }
has() { [[ $2 == *"$3"* ]] && ok || ko "$1: missing '$3'" "$2" }
hasnt() { [[ $2 != *"$3"* ]] && ok || ko "$1: unexpected '$3'" "$2" }
eq() { [[ $2 == "$3" ]] && ok || ko "$1: want '$3'" "$2" }

# draw [status]: one command finished with status, then precmd. P/R = visible text
draw() {
  _p_preexec
  () { return $1 } ${1:-0}
  _prompt
  plain
}
plain() {
  P=${(%%)PROMPT} R=${(%%)RPROMPT}
  P=${${P//$'\e'\[[0-9;]#m/}//$'\x0f'/} R=${${R//$'\e'\[[0-9;]#m/}//$'\x0f'/}
}
mkrepo() { git init -q -b main $1 && cd $1 && print f >f && git add f && git commit -qm a }

# --- status segment, user@host, dir, venv
mkdir -p $tmp/plain; cd $tmp/plain
draw
hasnt "local: no user@host" $PROMPT '%n@%m'
[[ $PROMPT == '%K{blue}%F{black} '* ]] && ok || ko "empty first segment omitted" $PROMPT
has "green cursor" $PROMPT '%F{34}❯'
SSH_CONNECTION=x draw; has "ssh: user@host" $PROMPT '%n@%m'
_p_priv=1; draw; has "root/container: user@host" $PROMPT '%n@%m'; _p_priv=
draw 1; has "exit code" $P '✘ 1 '; has "red cursor" $PROMPT '%F{red}❯'
draw 130; has "signal name" $P '✘ 130 INT'
_prompt; plain; hasnt "empty enter: no old status" $P '✘'
sleep 5 & draw; has "job count" $P '⚙1'; kill %1; wait 2>/dev/null

mkdir -p $HOME/github.com/org/repo/a/b/c/d $HOME/docs/x
cd $HOME/docs/x; draw; has "home dir" $P '~/docs/x'
cd $HOME/github.com/org; draw; has "github dir" $P ' org '; hasnt "github prefix" $P 'github.com'
mkrepo $HOME/github.com/org/repo; mkdir -p a/b/c/d
draw; has "repo dir" $P ' org/repo '; has "repo bold" $PROMPT 'org/%Brepo%b'
cd a/b/c; draw; has "3 levels" $P 'org/repo/a/b/c '
cd d; draw; has "4 levels" $P 'org/repo/…/c/d '
mkdir -p $tmp/'100%dir'; cd $tmp/'100%dir'; draw; has "percent in dir" $P '100%dir'
VIRTUAL_ENV=/x/my%venv draw; has "venv" $P '(my%venv)'

# --- git colours and counts
mkrepo $tmp/g
draw; has "clean green" $PROMPT '%K{34}'; has "branch" $P 'main'; has "no upstream" $P '⇡?'
print n >n; draw; has "untracked violet" $PROMPT '%K{141}'; has "untracked count" $P '?1'
git add n; draw; has "staged yellow" $PROMPT '%K{220}'; has "staged count" $P '✚1'
print x >>f; draw; has "changed red" $PROMPT '%K{160}'; has "changed count" $P '±1'; has "both" $P '✚1 ±1'
git stash -q; draw; has "stash" $P '⚑1'; git stash pop -q; git add -A; git commit -qm b
git checkout -q --detach; draw; has "detached" $P "➦ $(git rev-parse HEAD | cut -c1-7)"; hasnt "detached upstream" $P '⇡?'
git checkout -q main

# upstream, behind, main⇣
git init -q --bare -b main $tmp/origin.git
git remote add origin $tmp/origin.git; git push -qu origin main
draw; hasnt "with upstream" $P '⇡?'; hasnt "clean counts" $P '⇣'
print 2 >f; git commit -qam c; draw; has "ahead" $P '⇡1'; has "ahead green" $PROMPT '%K{34}'
git push -q; git reset -q --hard HEAD~1
draw; has "behind" $P '⇣1'; has "behind orange" $PROMPT '%K{208}'; hasnt "no main⇣ on main" $P 'main⇣'
git checkout -qb 'feat/100%x'; draw; has "main behind" $P 'main⇣1'; has "percent in branch" $P 'feat/100%x'
git checkout -qb 'f%F{red}y'; draw; has "no prompt injection" $P 'f%F{red}y'
_p_esc $'a\e]0;x\a\rb%'; eq "control chars stripped" $REPLY 'a]0;xb%%'
git worktree add -q $tmp/wt -b wt; cd $tmp/wt; draw; has "worktree" $P 'wt'

# conflict, merge, rebase, other operations
mkrepo $tmp/c
git checkout -qb side; print s >f; git commit -qam s; git checkout -q main; print m >f; git commit -qam m
git merge side &>/dev/null; draw; has "merge" $P 'MERGE'; has "conflict" $P '✖1'; has "conflict red" $PROMPT '%K{160}'
git merge --abort
git checkout -q side; print s2 >b; git add b; git commit -qm s2
git rebase main &>/dev/null; draw; has "rebase progress" $P 'REBASE 1/2'; has "rebased branch" $P 'side'
git rebase --abort
git rebase --apply main &>/dev/null; draw; has "rebase-apply" $P 'REBASE 1/2'; git rebase --abort
git cherry-pick main &>/dev/null; draw; has "cherry-pick" $P 'CHERRY-PICK'; git cherry-pick --abort
git bisect start &>/dev/null; draw; has "bisect" $P 'BISECT'; git bisect reset &>/dev/null
git revert --no-commit HEAD; draw; has "revert" $P 'REVERT'; git revert --abort

# --- PR / CI
mkrepo $tmp/pr
git remote add origin https://github.com/o/r.git
integer calls=0
ncalls() { calls=$(grep -c graphql $tmp/gh.log) }
prwait() { local l; repeat 200; do l=($_zc/pr/*.lock(N)); (( $#l )) || return 0; zselect -t 2; done; return 1 }
pr() { print -r -- "$1" >$tmp/gh.out; rm -rf $_zc/pr; draw; prwait; draw }
pr '12 false APPROVED SUCCESS'; has "pr ok" $P '#12 ✓ ✔'
pr '12 false CHANGES_REQUESTED FAILURE'; has "pr fail" $P '#12 ✗ ±'; has "fail is red" $PROMPT '%F{196}✗'
pr '12 false - ERROR'; has "pr error" $P '#12 ✗'
pr '12 true REVIEW_REQUIRED PENDING'; has "pr draft pending" $P '#12 draft ●'
pr '- false - SUCCESS'; has "ci without pr" $P ' ✓ '; hasnt "no pr number" $P '#'
pr '- false - -'; hasnt "nothing: no segment" $PROMPT '%K{236}'
pr '12%n false x y%F'; hasnt "garbage ignored" $PROMPT '%K{236}'
rm $tmp/gh.out; rm -rf $_zc/pr; : >$tmp/gh.log; draw; prwait; draw; draw; ncalls; eq "failure cached" $calls 1
: >$tmp/gh.log; pr '12 false - SUCCESS'; draw; prwait; ncalls; eq "cached" $calls 1
has "branch is a variable" "$(<$tmp/gh.log)" 'ref=refs/heads/main'
print n >n; git add n; git commit -qm n; print -r -- '' >$tmp/gh.out; rm $tmp/gh.out
_prompt; plain; has "older oid renders ●" $P '#12 ●'; prwait; ncalls; eq "new HEAD asks again" $calls 2
age() { local f=($_zc/pr/^*.lock(N)) w; w=(${=$(<$f[1])}); w[1]=$(( EPOCHSECONDS - $1 )); print -r -- $w >$f[1] }
pr '12 false - PENDING'; : >$tmp/gh.log; age 30; draw; prwait; ncalls; eq "pending <60s" $calls 0
age 61; draw; prwait; ncalls; eq "pending refresh" $calls 1
pr '12 false - SUCCESS'; : >$tmp/gh.log; age 200; draw; prwait; ncalls; eq "green <5m" $calls 0
age 301; draw; prwait; ncalls; eq "green refresh" $calls 1
: >$tmp/gh.log; rm -rf $_zc/pr; PROMPT_PR=0 draw; prwait; ncalls; eq "PROMPT_PR=0" $calls 0
git remote set-url origin https://example.com/o/r.git; draw; prwait; ncalls; eq "not github" $calls 0

# --- right prompt: duration, clock, k8s/gcloud
cd $tmp/plain
_p_fmt 3; eq "3s" $REPLY 3s; _p_fmt 72; eq "1m12s" $REPLY 1m12s; _p_fmt 3720; eq "1h02m" $REPLY 1h02m
draw; hasnt "fast: no duration" $R '0s'
_p_preexec; (( _p_t0 -= 72 )); _prompt; plain; has "duration" $R 1m12s
_prompt; plain; hasnt "empty enter: no old duration" $R 1m12s
[[ $R == *[0-2][0-9]:[0-5][0-9]* ]] && ok || ko "clock" $R
cmdis() { _p_cmd "$1"; eq "cmd '$1'" "$REPLY" "$2" }
cmdis 'k get pods' k; cmdis 'sudo -u root KUBECONFIG=x kubectl' k; cmdis 'ls && helm ls' k
cmdis 'gcloud compute' g; cmdis 'echo x | bq query' g; cmdis 'kubectl get | grep x' ''; cmdis 'echo "; k"' ''
cmdis $'ls\nstern x' k; cmdis '' ''; cmdis 'env A=1 k9s' k; cmdis 'sudo' ''
mkdir -p $HOME/.kube
cat >$HOME/.kube/config <<'EOS'
apiVersion: v1
contexts:
- context:
    cluster: c
    namespace: shop
    user: u
  name: dev-1
- context:
    cluster: c
  name: "PROD-eu"
current-context: dev-1
kind: Config
EOS
_p_kctx; eq "ctx/ns" $REPLY dev-1/shop
kubeon; draw; has "kubeon pins" $R '⎈ dev-1/shop'; kubeoff; draw; hasnt "kubeoff" $R '⎈'
sed -i 's/^current-context: dev-1/current-context: PROD-eu/' $HOME/.kube/config
_p_kctx; eq "ctx without ns" $REPLY PROD-eu
kubeon; draw; has "prod red" $RPROMPT '%F{196}⎈'; kubeoff
KUBECONFIG=$tmp/nope _p_kctx; eq "missing kubeconfig" "$REPLY" ''
mkdir -p $HOME/.config/gcloud/configurations
print work >$HOME/.config/gcloud/active_config
print -l '[core]' 'account = a@b' 'project = my-proj' >$HOME/.config/gcloud/configurations/config_work
_p_gproj; eq "gcloud project" $REPLY my-proj
CLOUDSDK_CONFIG=$tmp/nope _p_gproj; eq "missing gcloud" "$REPLY" ''

# --- OSC 133 marks survive repaints
a=$'%{\e]133;A;cl=line\a%}' b=$'%{\e]133;B\a%}' s=$'%{\e]133;P;k=s\a%}'
PROMPT="${a}old"$'\n'"${s}x$b"; _p_setprompt $'new\ny'; eq "marks kept" $PROMPT "${a}new"$'\n'"${s}y$b"
PROMPT=old; _p_setprompt new; eq "no marks added" $PROMPT new

# --- regressions
_p_prpath /a/b main; k1=$REPLY; _p_prpath /a/c main; k2=$REPLY; _p_prpath /c/b main
[[ $k1 != $k2 && $k1 != $REPLY ]] && ok || ko "PR cache key differs per repo" "$k1 $k2 $REPLY"
mkrepo $tmp/todo >/dev/null 2>&1; mkdir .git/rebase-merge; print refs/heads/main >.git/rebase-merge/head-name
draw 2>$tmp/err; has "rebase todo still open" $P REBASE; hasnt "no half progress" $P 'REBASE /'
eq "rebase todo: no error text" "$(<$tmp/err)" ''
# a dropped worker stops together with its git
mkdir $tmp/slow; print -l '#!/bin/sh' 'exec sleep 31.7' >$tmp/slow/git; chmod +x $tmp/slow/git
() { local -a op=($path); path=($tmp/slow $path); rehash; PROMPT_GIT_WAIT_MS=20; repeat 4 draw; _p_gitdrop; PROMPT_GIT_WAIT_MS=5000; path=($op); rehash }
zselect -t 10
eq "no piled up git workers" "$(pgrep -fc 'sleep 31.7')" 0

# --- interactive (tmux)
if (( $+commands[tmux] )); then
  i=$tmp/i; mkdir -p $i/zdot $i/bin
  real=$commands[git]
  cat >$i/bin/git <<EOS
#!/bin/sh
[ -f $i/slow ] && case " \$* " in *" status "*) sleep 1.5;; esac
exec $real "\$@"
EOS
  chmod +x $i/bin/git
  cat >$i/zdot/.zshrc <<EOS
path=($i/bin \$path)
_zc=$_zc
source $tmp/prompt.zsh
PROMPT_GIT_FETCH_MIN=0
EOS
  print -l 'contexts: []' 'current-context: tmux-ctx' >$i/kube
  mkrepo $i/repo
  T() { tmux -L $sock "$@" }
  T -f /dev/null new-session -d -x 120 -y 40 -c $i/repo \
    "env ZDOTDIR=$i/zdot KUBECONFIG=$i/kube LANG=C.UTF-8 zsh -d -i"
  screen() { S=$(T capture-pane -p) }
  # until_ <pattern>: poll the screen for up to 8 s
  until_() { repeat 160; do screen; [[ $S == ${~1} ]] && return 0; zselect -t 5; done; return 1 }
  typ() { T send-keys -l -- "$1" }
  key() { T send-keys "$@" }
  until_ '*❯*' && ok || ko "tmux: first prompt" $S
  typ 'echo hi'; key Enter
  until_ '*[0-9][0-9]:[0-9][0-9] repo ❯ echo hi'$'\n''hi'$'\n''*❯*' && ok || ko "tmux: transient" $S
  lines=( "${(@f)S}" )
  hasnt "tmux: no rprompt residue" "${(@M)lines:#*❯ echo hi*}" '  '
  typ 'k '; until_ '*⎈ tmux-ctx*' && ok || ko "tmux: ⎈ shown while typing" $S
  key C-u; until_ '^*⎈*' && ok || ko "tmux: ⎈ hidden again" $S
  key C-l; typ 'for x in 1'; key Enter; typ 'do echo m$x'; key Enter; typ 'done'; key Enter
  until_ '*repo ❯ for x in 1*m1*❯*' && ok || ko "tmux: multi-line" $S
  : >$i/slow; print dirty >>$i/repo/f
  key C-l; typ 'true'; key Enter
  until_ '*true*❯*' && hasnt "tmux: slow git not awaited" "${S##*true}" '±1' || ko "tmux: slow prompt" $S
  until_ '*±1*' && ok || ko "tmux: repaint on its own" $S
  rm $i/slow
  key C-l; typ 'false'; key Enter; until_ '*✘ 1 *' && ok || ko "tmux: error shown" $S
  key Enter; key C-l; until_ '*❯*' ; screen; hasnt "tmux: error gone after empty Enter" $S '✘'
  typ 'abc'; key C-c; typ 'sleep 1 &'; key Enter
  until_ '*⚙1*' && ok || ko "tmux: job segment" $S
  until_ '*done*sleep 1*'; key Enter; zselect -t 30; screen
  hasnt "tmux: no stray errors" $S '_p_'
  hasnt "tmux: no zle errors" $S 'zle'
  lines=( "${(@f)S}" ); lines=( ${(M)lines:#\[[0-9]##\]*} )
  lines=( "${(@f)S}" ); lines=( ${(M)lines:#\[[0-9]##\]*} )
  eq "tmux: one job notice pair only" $#lines 2
  git -C $i/repo remote add origin https://github.com/o/r.git
  print '7 false - SUCCESS' >$tmp/gh.out; : >$tmp/ghslow; rm -rf $_zc/pr
  key C-l; key Enter; until_ '*\#7 ✓*' && ok || ko "tmux: PR repaints on its own" $S
  T kill-server
else
  print "skip: tmux not installed"
fi

print "$passes passed, $fails failed"
(( fails == 0 ))
