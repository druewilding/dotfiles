build_xcode() {
  if ! xcode-select --print-path &>/dev/null; then
    xcode-select --install &>/dev/null

    until xcode-select --print-path &>/dev/null; do
      sleep 5
    done

    sudo xcode-select -switch /Applications/Xcode.app/Contents/Developer

    sudo xcodebuild -license
  fi
}

install_brew() {
  if ! command -v "brew" &>/dev/null; then
    printf "\nHomebrew not found, installing."
    # install homebrew
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
    # set path
    eval "$(/opt/homebrew/bin/brew shellenv)"
  fi

  # sudo softwareupdate --install-rosetta

  printf "\nInstalling homebrew packages..."
  brew bundle
}

install_additional_brew() {
  for plugin in home work; do
    read -p "Do you want to install Homebrew packages from the '${plugin}' profile? (y/n) " -n 1;
    echo "";
    if [[ $REPLY =~ ^[Yy]$ ]]; then
      brew bundle --file=Brewfile.${plugin}
    fi
  done
}

install_npm_packages() {
  npm install -g commitizen cz-conventional-changelog fixpack
}

activate_symlinks() {
  # vscode
  ln -sf $HOME/.dotfiles/visual-studio-code/settings.json $HOME/Library/Application\ Support/Code/User/settings.json
}

install_oh_my_zsh() {
  if [ ! -d $HOME/.oh-my-zsh ]; then
    sh -c "$(curl -fsSL https://raw.githubusercontent.com/robbyrussell/oh-my-zsh/master/tools/install.sh)"
  fi
}

# Oh My Zsh now ships zsh-autosuggestions and zsh-syntax-highlighting itself.
# This script used to clone them (and zsh-completions) into Oh My Zsh's own
# plugins folder, which blocks its updates, so move any old clones out.
move_old_oh_my_zsh_plugins() {
  backup=$HOME/.oh-my-zsh-old-plugins

  for plugin in zsh-syntax-highlighting zsh-completions zsh-autosuggestions; do
    old=$HOME/.oh-my-zsh/plugins/${plugin}
    if [ -d "$old/.git" ]; then
      if [ -e "$backup/${plugin}" ]; then
        echo "Can't move $old: $backup/${plugin} already exists"
        return 1
      fi
      mkdir -p "$backup" && mv "$old" "$backup/${plugin}" || return 1
      echo "Moved old ${plugin} to $backup"
    fi
  done
}

install_oh_my_zsh_plugins() {
  move_old_oh_my_zsh_plugins || return 1

  # Bring in the plugins that Oh My Zsh ships
  ZSH="$HOME/.oh-my-zsh" zsh -f "$HOME/.oh-my-zsh/tools/upgrade.sh" || return 1

  # Anything Oh My Zsh doesn't ship belongs in custom/, which its updates ignore
  completions=$HOME/.oh-my-zsh/custom/plugins/zsh-completions
  if [ -d "$completions" ]; then
    git -C "$completions" pull --ff-only
  else
    git clone https://github.com/zsh-users/zsh-completions.git "$completions"
  fi
}

printf "\n🛠 Install Xcode Command Line Tools\n"
build_xcode

printf "\n🍺 Install Homebrew packages\n"
install_brew

printf "\n🎹 Install global npm packages\n"
install_npm_packages

printf "\n🐗 Stow dotfiles\n"
stow --dotfiles zsh git commitizen fixpack

printf "\n😲 Install oh my zsh\n"
install_oh_my_zsh

printf "\n😲 Install/update oh my zsh plugins\n"
install_oh_my_zsh_plugins

printf "\n🔌 Configure iTerm2\n"
defaults write com.googlecode.iterm2.plist PrefsCustomFolder -string "$HOME/.dotfiles/iterm2"
defaults write com.googlecode.iterm2.plist LoadPrefsFromCustomFolder -bool true

printf "\n🔗 Activate extra symlinks\n"
activate_symlinks

printf "\n🍺 Install additional Homebrew packages\n"
install_additional_brew

printf "\n✨ Done!\n"
