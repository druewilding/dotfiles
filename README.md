# dotfiles

My Mac setup, shared between home and work computers.

## Set up a new computer

First give your terminal Full Disk Access, so it can write macOS settings: `System Settings -> Privacy & Security -> Full Disk Access` (på dansk `Systemindstillinger -> Anonymitet og sikkerhed -> Fuld adgang til disk`).

Then run:

    curl -fsSL https://raw.githubusercontent.com/druewilding/dotfiles/main/run.sh | sh

It asks whether this is a home or work computer, installs everything, and helps you log in to GitHub. If a step fails, the rest still runs and you get a list of what to fix at the end. It's safe to run again with `dot install`.

Any settings files you already had are moved to `~/.dotfiles-backup`.

## Every day

    dot sync      Commit, pull and push your changes
    dot status    See what's changed
    dot doctor    Find problems and how to fix them
    dot update    Update your apps, Oh My Zsh and npm packages
    dot apps      Add apps and VS Code extensions you've installed to a Brewfile
    dot edit      Open this repo in VS Code
    dot reload    Use your changed zsh settings in this terminal
    dot install   Set up everything (safe to run again)
    dot link      Only link settings files and turn on the secrets check
    dot touch-id  Use your fingerprint instead of your password for sudo
    dot profile   See whether this is a home or work computer, or change it

Once a day, a new terminal tells you if there's anything to commit, push or pull.

`reloadzsh` and `editdotfiles` still work too, as shortcuts for `dot reload` and `dot edit`.

## Home and work

| | Every computer | Home | Work |
| --- | --- | --- | --- |
| Shell | [zsh/](./zsh) | [profiles/home.zsh](./profiles/home.zsh) | [profiles/work.zsh](./profiles/work.zsh) |
| Apps and VS Code extensions | [Brewfile](./Brewfile) | [Brewfile.home](./Brewfile.home) | [Brewfile.work](./Brewfile.work) |

Two files are for one computer only, and are never committed:

- `~/.zshrc.local` for passwords, keys and tokens. Keep it private with `chmod 600 ~/.zshrc.local`.
- `~/.gitconfig.local` for different git settings, such as another email.

## Secrets

This repo is public, so every commit and push is checked for things that look like passwords or keys. If it stops something that isn't a secret, put `DOT_ALLOW_SECRETS=1` in front of the command.

The check can miss things, so still look at what you're committing.

## Themes

The zsh theme is [miloshadzic](https://github.com/ohmyzsh/ohmyzsh/blob/master/themes/miloshadzic.zsh-theme).

### Synthwave

For iTerm2, go to preferences -> profiles and import [iterm2/synthwave.json](./iterm2/synthwave.json).

For Visual Studio Code:

1. Install [SynthWave '84](https://marketplace.visualstudio.com/items?itemName=RobbOwen.synthwave-vscode), then `Cmd + Shift + P` and `Enable Neon Dreams`
2. Install [Fix VSCode Checksums](https://marketplace.visualstudio.com/items?itemName=lehni.vscode-fix-checksums), then `Cmd + Shift + P` and `Fix Checksums: Apply`

### Rainbow

    code --install-extension visual-studio-code/rainbow-color-theme-0.0.1.vsix

## Tests

    ./test/dot-test.sh

They use throwaway home folders, so they don't touch your real setup.

## Inspiration

* [dineshraj/dotfiles](https://github.com/dineshraj/dotfiles)
