#!/bin/bash

# local files to git
if [ "$1" = "get" ]; then
  cp ~/.config/wallpaper/* wallpaper/
  cp ~/.zshrc config/
  cp ~/.config/starship.toml config/
  cp ~/.config/Code/User/settings.json config/
  cp -r ~/.config/zed/* zed/
fi

# git files to local
if [ "$1" = "push" ]; then
  mkdir -p ~/.config/wallpaper ~/.config/Code/User ~/.config/zed
  cp wallpaper/* ~/.config/wallpaper
  cp config/settings.json ~/.config/Code/User/settings.json
  cp zed/* ~/.config/zed/
  cp config/.zshrc ~/
  cp config/starship.toml ~/.config/
  cp config/emoji.txt ~/.config/
  sudo cp bin/* /usr/local/bin
fi
