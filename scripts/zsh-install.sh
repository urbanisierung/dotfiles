#!/usr/bin/env bash
# zsh-install.sh: switch ~/.zshrc to the dotfiles version, with backup and self-test.
# Undo: scripts/zsh-restore.sh
set -euo pipefail
DOTFILES="${DOTFILES:-$HOME/github.com/urbanisierung/dotfiles}"
NEW="$DOTFILES/config/.zshrc"
BAK_DIR="$HOME/.zshrc-backups"

[ -r "$NEW" ] || { echo "missing $NEW (set DOTFILES=...)" >&2; exit 1; }
zsh -n "$NEW" || { echo "syntax error in $NEW, nothing changed" >&2; exit 1; }
cmp -s "$NEW" "$HOME/.zshrc" && { echo "~/.zshrc is already the dotfiles version"; exit 0; }

mkdir -p "$BAK_DIR"
bak="$BAK_DIR/zshrc.$(date +%Y%m%d-%H%M%S-%N)"
[ -e "$HOME/.zshrc" ] && cp -p "$HOME/.zshrc" "$bak" && echo "backup: $bak"
# first backup ever = the oh-my-zsh version; never overwritten
[ -e "$HOME/.zshrc.omz" ] || { [ -e "$bak" ] && cp -p "$bak" "$HOME/.zshrc.omz" && echo "backup: ~/.zshrc.omz"; }

cp "$NEW" "$HOME/.zshrc"
rm -f "$HOME"/.zcompdump*

# self-test: a new interactive shell must start without errors
if ! err=$(zsh -i -c exit 2>&1 >/dev/null </dev/null) || [ -n "$err" ]; then
  echo "new zshrc failed or printed errors:" >&2; printf '%s\n' "$err" >&2
  [ -e "$bak" ] && cp -p "$bak" "$HOME/.zshrc" && echo "restored $bak" >&2
  exit 1
fi

[ -e "$HOME/.zshrc.local" ] || echo "note: no ~/.zshrc.local (work/private aliases and exports live there)"
echo "installed. startup (ms):"
for _ in 1 2 3 4 5; do
  s=$(date +%s%N); zsh -i -c exit </dev/null >/dev/null 2>&1; e=$(date +%s%N)
  printf '%s ' $(((e - s) / 1000000))
done
echo; echo "open a new terminal (or: exec zsh). undo: $DOTFILES/scripts/zsh-restore.sh"
