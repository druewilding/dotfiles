# Settings for every computer. What's different at home or work is in profiles/,
# and secrets go in ~/.zshrc.local.

export PATH="$HOME/bin:/usr/local/bin:$PATH"

# Oh My Zsh
export ZSH="$HOME/.oh-my-zsh"
ZSH_THEME="miloshadzic"
zstyle ':omz:update' mode auto
zstyle ':omz:update' frequency 1 # days

# Extra tab completions. These only work if they're added before Oh My Zsh loads,
# so this isn't in the plugins list.
fpath+=("$ZSH/custom/plugins/zsh-completions/src")

plugins=(
  git
  zsh-autosuggestions
  zsh-syntax-highlighting # has to be last
)

source "$ZSH/oh-my-zsh.sh"

source "$HOME/.aliases"
source "$HOME/.functions"

# Ruby Version Manager
[ -d "$HOME/.rvm/bin" ] && export PATH="$PATH:$HOME/.rvm/bin"

# Load the settings for this computer: profiles/home.zsh or profiles/work.zsh
DOTFILES_PROFILE=$(cat "$HOME/.dotfiles-profile" 2>/dev/null)
if [ -n "$DOTFILES_PROFILE" ] && [ -f "$HOME/.dotfiles/profiles/$DOTFILES_PROFILE.zsh" ]; then
  source "$HOME/.dotfiles/profiles/$DOTFILES_PROFILE.zsh"
else
  echo "dotfiles: is this computer home or work? Run dot profile home (or work)"
fi

# Secrets and one-off settings for this computer only, never committed
[ -f "$HOME/.zshrc.local" ] && source "$HOME/.zshrc.local"

# The dot command and the daily reminder to sync. Keep this last.
source "$HOME/.dotfiles/lib/dot.zsh"
