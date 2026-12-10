# Paths ordered by increasing priority. System directories are already on
# PATH, after Nix's: prepending them here would shadow Nix tools (e.g. Apple's
# git over Home Manager's).
typeset -U path PATH

# Personal bin directories
export PATH="$HOME/.local/bin:$HOME/.bin:$HOME/bin:$PATH"

# Global composer
export PATH="$HOME/.composer/vendor/bin:$PATH"

# LaTeX
export PATH="/Library/TeX/texbin:$PATH"

# DotNet for Unity
export PATH="/usr/local/share/dotnet:$PATH"

# Cargo / Rust
export PATH="$HOME/.cargo/bin:$PATH"

# Go (`go install` puts binaries here)
export PATH="$HOME/go/bin:$PATH"

# Solana
export PATH="$HOME/.local/share/solana/install/active_release/bin:$PATH"

# Dotfiles scripts (vm, git-ship, ...)
export PATH="${DOTFILES:-$HOME/.dotfiles}/bin:$PATH"

# Local bin directories
export PATH="./bin:./vendor/bin:./node_modules/.bin:$PATH"
