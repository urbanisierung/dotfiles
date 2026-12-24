# urbanisierungs dotfiles

```bash
    .___      __    _____.__.__
  __| _/_____/  |__/ ____\__|  |   ____   ______
 / __ |/  _ \   __\   __\|  |  | _/ __ \ /  ___/
/ /_/ (  <_> )  |  |  |  |  |  |_\  ___/ \___ \
\____ |\____/|__|  |__|  |__|____/\___  >____  >
     \/                               \/     \/
```

Shell, editor and small app config. Related repos:

- [omarchy fork](https://github.com/urbanisierung/omarchy): desktop (Hyprland, waybar, apps, themes) and system setup
- [magic](https://github.com/boringdevtools/magic): CLI for env/secrets (`ee`), repo switching (`eee`), backup, sync and more
- `dotfiles-private`: work-internal shell config (`~/.zshrc.local`) and `magic sync` jobs

## Contents

| Path | What |
|---|---|
| `config/.zshrc` | zsh without a framework (~30 ms startup); loads `~/.zshrc.local` if present |
| `docs/prompt.md` | the zsh prompt: what each part means, switches |
| `config/alias-scripts.sh` | git/tmux helper functions |
| `config/settings.json`, `vscode/` | VS Code settings and extension list |
| `zed/` | Zed settings and keymap |
| `bin/emoji`, `config/emoji.txt` | emoji picker |
| `config/magic/`, `config/eee/favorites` | magic config: palette (`palette.toml`), Claude profiles (`claude.toml`), `backup.toml`, `drive.toml`, `teach.toml`, eee favorites. `sync.sh` skips a file that looks like it holds a secret; the ee store, tokens, histories, `sync.toml` and `slack.toml` stay out |
| `chrome/` | exported pinned tabs |
| `wallpaper/` | wallpapers |
| `docs/cleanup.md` | what was removed and why |

## Usage

```bash
scripts/zsh-install.sh    # install config/.zshrc (backup + self-test, auto-rollback)
scripts/zsh-restore.sh    # restore the previous ~/.zshrc (--list, --latest, <file>)
scripts/shell-audit.sh    # startup timing, history and alias usage report
./sync.sh get             # copy config from the system into this repo
./sync.sh push            # copy config from this repo to the system
```

## Tools

Installed with dnf or the vendor installer; the zshrc expects them:

- shell: [atuin](https://atuin.sh/) (history), [zoxide](https://github.com/ajeetdsouza/zoxide) (`cd`), [fzf](https://github.com/junegunn/fzf), [zsh-autosuggestions](https://github.com/zsh-users/zsh-autosuggestions), [eza](https://github.com/eza-community/eza) (`ls`), [bat](https://github.com/sharkdp/bat) (man pager), [Nerd Fonts](https://www.nerdfonts.com/) (prompt glyphs)
- cli: [ripgrep](https://github.com/BurntSushi/ripgrep), [fd](https://github.com/sharkdp/fd), [jq](https://jqlang.org/), [GitHub CLI](https://cli.github.com/), [Neovim](https://neovim.io/), [rclone](https://rclone.org/) (`magic sync`), 7-Zip (`magic backup`)
- dev: Node via [Vite+](https://viteplus.dev), [pnpm](https://pnpm.io/), Rust, Go, Docker/Podman
- cloud: kubectl, [helm](https://helm.sh/), [k9s](https://k9scli.io/), gcloud, [flyctl](https://fly.io/docs/flyctl/)

## Notes

#### Network changed error in chromium based browsers

Disable IPv6

To disable IPv6, run the following commands one by one:

```bash
sudo sysctl -w net.ipv6.conf.all.disable_ipv6=1

sudo sysctl -w net.ipv6.conf.default.disable_ipv6=1
```

Reboot your system and check if the problem is resolved or not.

To re-enable it, enter the following commands:

```bash
sudo sysctl -w net.ipv6.conf.all.disable_ipv6=0

sudo sysctl -w net.ipv6.conf.default.disable_ipv6=0
```

#### GPG key permanently stored

Useful for git commits.

Config:

```bash
# ~/.gnupg/gpg-agent.conf

allow-preset-passphrase
default-cache-ttl 31536000
max-cache-ttl 31536000
```

Restart GPG:

```bash
gpgconf --kill gpg-agent
gpgconf --launch gpg-agent
```

Add Passphrase:

```bash
source ~/.config/envvars/gpg-github.env
/usr/libexec/gpg-preset-passphrase --preset --passphrase $GPG_PASSPHRASE $GPG_KEYGRIP
```

Restart GPG agent again (see above).

Hint: if you need the keygrip, use the following command:

```bash
gpg --list-secret-keys --with-keygrip
```

Add to `/etc/pam.d/login` the following entries:

```bash
auth       optional     pam_gnome_keyring.so
session    optional     pam_gnome_keyring.so auto_start
```
