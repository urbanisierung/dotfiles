# Dotfiles cleanup audit

Machine: Fedora + Hyprland (omarchy fork `urbanisierung/omarchy`), CLI `magic` (`boringdevtools/magic`).

| path | verdict | reason / replacement |
|---|---|---|
| `i3/` (config, i3status, i3blocks.conf) | DELETE | X11/i3; omarchy Hyprland + waybar |
| `i3blocks/` (51 blocklets) | DELETE | i3 bar; omarchy waybar |
| `screenlayout/workplace.sh` | DELETE | xrandr/X11; Hyprland monitor config in omarchy |
| `bin/i3exit`, `bin/i3undock` | DELETE | i3 only |
| `bin/rofitr` | DELETE | rofi translate; omarchy `translate_manager.py` (SUPER+T) |
| `wallpaper/i3lock.png` | DELETE | i3lock image; hyprlock in omarchy |
| `scripts/brightness.sh`, `monitor.sh` | DELETE | xrandr; omarchy `brightnessctl` bindings |
| `scripts/lock.sh`, `lock-lid.sh` | DELETE | i3lock/xss-lock; omarchy hyprlock + hypridle |
| `scripts/vol{up,down,toggle}.sh`, `mic{toggle,up}.sh` | DELETE | pactl hacks; omarchy `wpctl` XF86Audio bindings |
| `backup.sh`, `homebackup.mjs` | DELETE | `magic backup` (7za + rclone) |
| `rsync-sync.sh` | DELETE | `magic sync` (inotify jobs + systemd) |
| `.lifeos/` | DELETE | editor dashboard state for `backup.sh`, no user data |
| `config/.zshrc`, `scripts/shell-audit.sh`, `zsh-install.sh`, `zsh-restore.sh` | KEEP | new, required |
| `config/starship.toml` | KEEP | only copy of prompt config |
| `config/alias-scripts.sh` | KEEP | git/tmux helpers; not clearly covered by magic |
| `config/settings.json`, `vscode/*` | KEEP | only copy of VS Code settings/extension list |
| `zed/*` | KEEP | only copy of Zed settings |
| `chrome/SavePinnedTabs_*.json` | KEEP | user data (pinned tabs) |
| `wallpaper/*` (rest) | KEEP | user images. MOVE candidate: omarchy themes/backgrounds |
| `bin/emoji`, `config/emoji.txt` | KEEP | rofi/xclip based; omarchy has no emoji picker. MOVE candidate: port to wofi/wl-copy in omarchy |
| `bin/jog` | KEEP | per-dir history helper; unsure vs atuin/magic rr |
| `install.sh` | KEEP | apt/Ubuntu only, outdated for Fedora; i3 bits (arandr, font-awesome) and work Teleport login removed. MOVE candidate: omarchy `install/` |
| `sync.sh` | KEEP | rewritten, no references to deleted files; `bin/*` now goes to `/usr/local/bin` |
| `README.md` | KEEP | i3 entries removed |
| `FEATURES.md` | KEEP | spec for the `mxr` tool, not a dotfile. MOVE to the mxr repo |

Owner decisions: the `install.sh` Docker/Teleport/gcloud sections (work values should live in the private repo); whether `bin/jog` is still used; the old `README.md` tool list (many entries are likely stale).
