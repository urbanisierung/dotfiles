#!/bin/bash

# magic config (relative to ~/.config): only files without secrets. Left out on purpose:
# envvars/ (ee store), magic/slack/token, eee/rr history, magic/sync.toml and magic/slack.toml
# (work-internal: dotfiles-private).
MAGIC_FILES=(
  magic/palette/palette.toml
  magic/claude.toml
  magic/backup.toml
  magic/drive.toml
  magic/teach.toml
  eee/favorites
)

# A file that looks like it holds a secret is never copied.
has_secret() {
  grep -qiE 'xox[abpr]-|sk-ant-|ghp_|gho_|github_pat_|EEK1|AKIA[0-9A-Z]{12}|-----BEGIN|(token|secret|password|api_?key|auth)[a-z_]*[[:space:]]*=[[:space:]]*"[^"]{16,}"' "$1"
}

copy_magic() { # $1 = from dir, $2 = to dir
  for f in "${MAGIC_FILES[@]}"; do
    [ -f "$1/$f" ] || continue
    if has_secret "$1/$f"; then
      echo "skipped $f: looks like it holds a secret" >&2
      continue
    fi
    mkdir -p "$(dirname "$2/$f")"
    cp "$1/$f" "$2/$f"
  done
}

# local files to git
if [ "$1" = "get" ]; then
  cp ~/.config/wallpaper/* wallpaper/
  cp ~/.zshrc config/
  cp ~/.config/Code/User/settings.json config/
  cp -r ~/.config/zed/* zed/
  copy_magic ~/.config config
fi

# git files to local
if [ "$1" = "push" ]; then
  mkdir -p ~/.config/wallpaper ~/.config/Code/User ~/.config/zed
  cp wallpaper/* ~/.config/wallpaper
  cp config/settings.json ~/.config/Code/User/settings.json
  cp zed/* ~/.config/zed/
  cp config/.zshrc ~/
  cp config/emoji.txt ~/.config/
  copy_magic config ~/.config
  sudo cp bin/* /usr/local/bin
fi
