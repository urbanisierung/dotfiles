#!/usr/bin/env bash
# shell-audit.sh: collect what is needed to trim .zshrc and configure msh.
# Read-only. Writes one report: ${1:-$HOME/shell-audit.txt}.
# Privacy: env values, secrets-looking strings and full history lines are NOT included.
# Only command names / first two words, counts, alias names and shapes. Review before sharing.
set -u
OUT="${1:-$HOME/shell-audit.txt}"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
exec 3>"$OUT"

h() { printf '\n## %s\n' "$*" >&3; }
say() { printf '%s\n' "$*" >&3; }
have() { command -v "$1" >/dev/null 2>&1; }
# mask long tokens and key=value secrets
redact() {
  sed -E \
    -e 's/((key|token|secret|pass(word)?|pwd|auth|bearer|cred)[A-Za-z_]*[[:space:]]*[=:][[:space:]]*)[^[:space:]]+/\1***/Ig' \
    -e 's/[A-Za-z0-9_+\/=]{32,}/***/g' \
    -e 's/(xox[abpr]-|ghp_|gho_|github_pat_|sk-|AKIA)[A-Za-z0-9_-]+/***/g'
}
ms() { date +%s%N | cut -c1-13; }
timeit() { # label, cmd...  -> median of 5 runs in ms
  local label="$1"; shift; local t=() a b
  for _ in 1 2 3 4 5; do a=$(ms); "$@" >/dev/null 2>&1 </dev/null; b=$(ms); t+=($((b - a))); done
  say "$(printf '%-34s %5s ms  (runs: %s)' "$label" "$(printf '%s\n' "${t[@]}" | sort -n | sed -n 3p)" "${t[*]}")"
}

say "# shell audit $(date -Iseconds)"

h "system"
say "os: $(uname -srm)"
[ -r /etc/os-release ] && say "distro: $(. /etc/os-release; echo "$PRETTY_NAME")"
say "login shell: ${SHELL:-?}  zsh: $(zsh --version 2>/dev/null)"
say "TERM=${TERM:-} TERM_PROGRAM=${TERM_PROGRAM:-} COLORTERM=${COLORTERM:-} tmux=${TMUX:+yes} ssh=${SSH_CONNECTION:+yes}"
say "cpu: $(nproc 2>/dev/null) cores"

h "tools (path + version)"
for t in zsh bash fish nu atuin starship fx fzf zoxide direnv mise asdf node npm pnpm bun deno \
  kubectl krew kubectx helm k9s gcloud flyctl fly go cargo rustc nvim nano git gh glab docker podman \
  carapace eza bat rg fd jq yq magic msh; do
  if have "$t"; then
    v="$("$t" --version 2>/dev/null | head -1)"
    [ -z "$v" ] && v="$("$t" version 2>/dev/null | head -1)"
    say "$(printf '%-9s %-45s %s' "$t" "$(command -v "$t")" "$v" | redact)"
  else say "$(printf '%-9s -' "$t")"; fi
done
say "nvm dir: $([ -s "${NVM_DIR:-$HOME/.nvm}/nvm.sh" ] && echo present || echo absent)"
[ -d "$HOME/.nvm/versions/node" ] && say "nvm node versions: $(ls "$HOME/.nvm/versions/node" | tr '\n' ' ')"
have asdf && say "asdf plugins: $(asdf plugin list 2>/dev/null | tr '\n' ' ')"
have asdf && { say "asdf current:"; asdf current 2>/dev/null | sed 's/^/  /' >&3; }
[ -f "$HOME/.tool-versions" ] && { say "~/.tool-versions:"; sed 's/^/  /' "$HOME/.tool-versions" >&3; }
say ".nvmrc / .tool-versions / mise.toml files under ~ (depth 4): $(find "$HOME" -maxdepth 4 \( -name .nvmrc -o -name .tool-versions -o -name mise.toml -o -name .node-version \) -not -path '*/node_modules/*' 2>/dev/null | wc -l)"

h "startup timing (median of 5, ms)"
timeit "zsh -f (no rc, baseline)" zsh -f -c exit
timeit "zsh -i (your full rc)" zsh -i -c exit
timeit "bash --norc" bash --norc -c exit
[ -f "$HOME/.oh-my-zsh/oh-my-zsh.sh" ] && timeit "omz alone (git plugin)" zsh -f -c 'export ZSH=$HOME/.oh-my-zsh; plugins=(git); source $ZSH/oh-my-zsh.sh'
[ -s "$HOME/.nvm/nvm.sh" ] && timeit "nvm.sh" zsh -f -c 'source $HOME/.nvm/nvm.sh'
[ -s "$HOME/.asdf/asdf.sh" ] && timeit "asdf.sh" zsh -f -c 'source $HOME/.asdf/asdf.sh'
[ -f "$HOME/.local/share/zinit/zinit.git/zinit.zsh" ] && timeit "zinit.zsh" zsh -f -c 'source $HOME/.local/share/zinit/zinit.git/zinit.zsh'
have atuin && timeit "atuin init zsh (process)" atuin init zsh
have starship && timeit "starship init zsh (process)" starship init zsh
have starship && timeit "starship prompt (per prompt!)" starship prompt
have fx && timeit "fx --comp zsh (process)" fx --comp zsh
have kubectl && timeit "kubectl completion zsh" kubectl completion zsh
timeit "compinit (no -C)" zsh -f -c 'autoload -Uz compinit; compinit -d $TMPDIR/zcd.$$ ; rm -f $TMPDIR/zcd.$$'
timeit "compinit -C (cached dump)" zsh -f -c 'autoload -Uz compinit; compinit -C'
if have git; then timeit "git status (cwd=~)" git -C "$HOME" status --porcelain; fi

h "zprof (top 30 of full rc)"
mkdir -p "$TMP/zd"
cat >"$TMP/zd/.zshrc" <<'EOF'
zmodload zsh/zprof
ZDOTDIR=$HOME
source $HOME/.zshrc
zprof | head -45
EOF
ZDOTDIR="$TMP/zd" zsh -i -c exit 2>/dev/null </dev/null | redact >&3

h "interactive shell state (from zsh -i)"
cat >"$TMP/state.zsh" <<'EOF'
print -r -- "aliases: ${#aliases}  functions: ${#functions}  completions(_comps): ${#_comps}"
print -r -- "--- options set (setopt)"; setopt
print -r -- "--- zstyles"; zstyle -L
print -r -- "--- non-default bindkeys (emacs map)"; bindkey -L | grep -v self-insert | head -150
print -r -- "--- hooks"; print -r -- "precmd: $precmd_functions"; print -r -- "preexec: $preexec_functions"; print -r -- "chpwd: $chpwd_functions"; print -r -- "zshaddhistory: $zshaddhistory_functions"
print -r -- "--- HIST"; print -r -- "HISTFILE=$HISTFILE HISTSIZE=$HISTSIZE SAVEHIST=$SAVEHIST"
print -r -- "--- PATH entries (in order, dupes marked)"; typeset -A seen; for p in $path; do [[ -n ${seen[$p]} ]] && print -r -- "  $p   (DUP)" || print -r -- "  $p$([[ -d $p ]] || echo '   (MISSING)')"; seen[$p]=1; done
print -r -- "--- fpath"; print -l -- $fpath
print -r -- "@@ALIASNAMES"; print -l -- ${(k)aliases}
print -r -- "@@FUNCNAMES"; print -l -- ${(k)functions} | grep -v '^_'
print -r -- "@@ENVNAMES"; print -l -- ${(k)parameters[(R)*export*]}
print -r -- "@@COMPS"; for k v in ${(kv)_comps}; do print -r -- "$k $v"; done
EOF
zsh -i -c "source $TMP/state.zsh" </dev/null 2>/dev/null >"$TMP/state.txt"
sed '/^@@ALIASNAMES/,$d' "$TMP/state.txt" | redact >&3
awk '/^@@ALIASNAMES/{f=1;next}/^@@/{f=0}f' "$TMP/state.txt" | sort >"$TMP/aliases"
awk '/^@@FUNCNAMES/{f=1;next}/^@@/{f=0}f' "$TMP/state.txt" | sort >"$TMP/funcs"
awk '/^@@ENVNAMES/{f=1;next}/^@@/{f=0}f' "$TMP/state.txt" | sort >"$TMP/envi"
awk '/^@@COMPS/{f=1;next}/^@@/{f=0}f' "$TMP/state.txt" >"$TMP/comps"
env -i HOME="$HOME" PATH=/usr/bin:/bin zsh -f -c 'print -l -- ${(k)parameters[(R)*export*]}' | sort >"$TMP/envf"

h "env var NAMES added by your rc (values omitted)"
comm -13 "$TMP/envf" "$TMP/envi" | tr '\n' ' ' >&3; say ""

h "history"
HIST="$TMP/hist"
if have atuin; then
  say "source: atuin"
  atuin history list --format '{command}' 2>/dev/null >"$HIST"
  say "--- atuin stats"
  { atuin stats --count 40 2>/dev/null || atuin stats 2>/dev/null; } | redact >&3
fi
if [ ! -s "$HIST" ] && [ -r "${HISTFILE:-$HOME/.zsh_history}" ]; then
  say "source: ${HISTFILE:-$HOME/.zsh_history}"
  sed -E 's/^: [0-9]+:[0-9]+;//' "${HISTFILE:-$HOME/.zsh_history}" | LC_ALL=C tr -d '\r' >"$HIST"
fi
say "lines: $(wc -l <"$HIST")"
# the most recent 20k lines are what matters
tail -n 20000 "$HIST" | LC_ALL=C grep -av '^[[:space:]]*$' >"$HIST.r"
N=$(wc -l <"$HIST.r"); [ "$N" -eq 0 ] && N=1
say "analysed (most recent): $N"

say "--- top 60 first words"
awk '{print $1}' "$HIST.r" | sort | uniq -c | sort -rn | head -60 | redact >&3
say "--- top 80 first two words (subcommands)"
awk 'NF>=2{print $1" "$2}' "$HIST.r" | sort | uniq -c | sort -rn | head -80 | redact >&3

say "--- aliases: used (count) with definition"
awk '{print $1}' "$HIST.r" | sort | uniq -c | awk '{print $2" "$1}' | sort >"$TMP/first"
join "$TMP/aliases" "$TMP/first" | sort -k2 -rn >"$TMP/aused"
while read -r a c; do
  d=$(zsh -i -c "alias -- '$a'" </dev/null 2>/dev/null | head -1)
  say "$(printf '%6s  %s' "$c" "$d" | redact)"
done <"$TMP/aused"
say "--- aliases: defined but never used in analysed history: $(join -v1 "$TMP/aliases" "$TMP/first" | wc -l) of $(wc -l <"$TMP/aliases")"
say "--- functions used (name count)"
join "$TMP/funcs" "$TMP/first" | sort -k2 -rn | head -40 >&3

say "--- commands used >=3x: completion available in zsh?"
awk '$2>=3' "$TMP/first" | sort -k2 -rn | head -60 | while read -r c n; do
  f=$(awk -v c="$c" '$1==c{print $2}' "$TMP/comps")
  say "$(printf '%6s  %-16s %s' "$n" "$c" "${f:--}")"
done

say "--- shell syntax share (msh fallback estimate)"
pct() { local k; k=$(LC_ALL=C grep -acE "$1" "$HIST.r"); say "$(printf '%-28s %6s  %5s%%' "$2" "$k" "$(awk -v a="$k" -v b="$N" 'BEGIN{printf "%.1f", 100*a/b}')")"; }
pct '\|' 'pipe |'
pct '&&|\|\|' '&& / ||'
pct ';' '; sequence'
pct '\$\(|`' 'command subst $( )'
pct '<\(|>\(' 'process subst <( )'
pct '(^|[[:space:]])[0-9]?>{1,2}|<[^<(]' 'redirect > >> <'
pct '<<' 'heredoc/herestring'
pct '(^|[;&|[:space:]])(for|while|if|case|until)[[:space:]]' 'for/while/if/case'
pct '[*?]|\[[^]]*\]|\{[^}]*,[^}]*\}' 'glob / brace'
pct '^[A-Za-z_][A-Za-z0-9_]*=' 'VAR=x prefix/assign'
pct '\$[A-Za-z_{]' 'var expansion'
pct '\*\*|\(#|\(\.|\(/' 'zsh-only glob qualifiers'
pct '&[[:space:]]*$' 'background &'
pct '^(export|source|\.|cd|eval|unset|setopt|alias)[[:space:]]' 'state-changing builtins'
pct '\\$' 'line continuation'

h "config files (redacted)"
for f in "$HOME/.zshrc" "$HOME/.zshenv" "$HOME/.zprofile" "$HOME/.zlogin" "$HOME/.config/envvars/aliases.env" \
  "$HOME/.config/starship.toml" "$HOME/.config/atuin/config.toml" "$HOME/.config/magic/msh.toml"; do
  [ -r "$f" ] || { say "--- $f: absent"; continue; }
  say "--- $f ($(wc -l <"$f") lines)"
  case "$f" in
    *aliases.env)  # aliases verbatim (redacted), exports as names only
      grep -vE '^[[:space:]]*(#|$)' "$f" | sed -E 's/^([[:space:]]*export[[:space:]]+[A-Za-z_][A-Za-z0-9_]*)=.*/\1=<omitted>/' | redact >&3 ;;
    *) grep -vE '^[[:space:]]*(#|$)' "$f" | sed -E 's/^([[:space:]]*export[[:space:]]+[A-Za-z_][A-Za-z0-9_]*)=["'"'"']?[^$"'"'"' ]*[A-Za-z0-9]{20,}.*/\1=<omitted>/' | redact >&3 ;;
  esac
done
f="$HOME/.config/envvars/completion-for-pnpm.zsh"; [ -r "$f" ] && say "--- $f: $(wc -l <"$f") lines (content skipped)"
say "--- ~/.zsh_history_ext: $( [ -f "$HOME/.zsh_history_ext" ] && wc -l <"$HOME/.zsh_history_ext" || echo absent) lines"

h "plugins on disk"
[ -d "$HOME/.oh-my-zsh" ] && say "omz version: $(git -C "$HOME/.oh-my-zsh" log -1 --format='%h %cs' 2>/dev/null)"
[ -d "$HOME/.oh-my-zsh/custom/plugins" ] && say "omz custom plugins: $(ls "$HOME/.oh-my-zsh/custom/plugins" | tr '\n' ' ')"
[ -d "$HOME/.local/share/zinit/plugins" ] && say "zinit plugins: $(ls "$HOME/.local/share/zinit/plugins" | tr '\n' ' ')"
[ -d "$HOME/.local/share/zinit/polaris/bin" ] && say "zinit polaris/bin: $(ls "$HOME/.local/share/zinit/polaris/bin" | tr '\n' ' ')"
say "zcompdump files: $(ls "$HOME"/.zcompdump* 2>/dev/null | wc -l)"

exec 3>&-
echo "written: $OUT ($(wc -l <"$OUT") lines). Review it, then share it."
