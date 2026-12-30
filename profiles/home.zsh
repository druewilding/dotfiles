# Shell settings for home computers, loaded by zsh/.zshrc

# fnm: switches Node version automatically in folders with .nvmrc or .node-version
eval "$(fnm env --use-on-cd --version-file-strategy=recursive --shell zsh)"

export PATH="/opt/homebrew/opt/postgresql@16/bin:$PATH"
export DOTNET_ROOT="/opt/homebrew/opt/dotnet/libexec"

export OLLAMA_MODELS=/Volumes/Ester/ollama/models

# LM Studio CLI (lms)
export PATH="$PATH:$HOME/.lmstudio/bin"

export PATH="$HOME/.local/bin:$PATH"
