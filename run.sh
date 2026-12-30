#!/bin/sh
# Sets up a new computer:
#   curl -fsSL https://raw.githubusercontent.com/druewilding/dotfiles/main/run.sh | sh

main() {
  dotfiles="$HOME/.dotfiles"

  # macOS has a pretend git until the command line tools are installed
  if ! xcode-select -p >/dev/null 2>&1; then
    echo "First we need Apple's command line tools. Click Install in the window that opens."
    xcode-select --install >/dev/null 2>&1
    until xcode-select -p >/dev/null 2>&1; do sleep 5; done
  fi

  if [ -d "$dotfiles/.git" ]; then
    git -C "$dotfiles" pull --ff-only || echo "Couldn't update $dotfiles, using what's there"
  else
    git clone https://github.com/druewilding/dotfiles.git "$dotfiles" || exit 1
  fi

  # Piping into sh uses up the keyboard input, so take it back for the questions
  exec "$dotfiles/bin/dot" install </dev/tty
}

main
