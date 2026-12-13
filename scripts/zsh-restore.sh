#!/usr/bin/env bash
# zsh-restore.sh: put back a previous ~/.zshrc.
#   no arg     -> ~/.zshrc.omz (the original oh-my-zsh version)
#   --latest   -> newest backup in ~/.zshrc-backups
#   <file>     -> that file
#   --list     -> show backups
set -euo pipefail
BAK_DIR="$HOME/.zshrc-backups"
case "${1:-}" in
  --list) ls -1t "$BAK_DIR" 2>/dev/null; ls -l "$HOME/.zshrc.omz" 2>/dev/null; exit 0 ;;
  --latest) src=$(ls -1t "$BAK_DIR"/zshrc.* 2>/dev/null | head -1) ;;
  "") src="$HOME/.zshrc.omz" ;;
  *) src="$1" ;;
esac
[ -n "${src:-}" ] && [ -r "$src" ] || { echo "no backup found (${src:-none}); try --list" >&2; exit 1; }

mkdir -p "$BAK_DIR"
[ -e "$HOME/.zshrc" ] && cp -p "$HOME/.zshrc" "$BAK_DIR/zshrc.replaced.$(date +%Y%m%d-%H%M%S-%N)"
cp -p "$src" "$HOME/.zshrc"
rm -f "$HOME"/.zcompdump*            # omz rebuilds its own dump
rm -rf "${XDG_CACHE_HOME:-$HOME/.cache}/zsh"   # caches of the new zshrc
echo "restored $src -> ~/.zshrc. open a new terminal (or: exec zsh)."
