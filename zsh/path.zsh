# Paths ordered by increasing priority.

# Global bin directories
export PATH="/opt/local/bin:/opt/local/sbin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin:$PATH"
export PATH="$HOME/.local/bin:$HOME/.bin:$HOME/bin:$PATH"

# Global composer
export PATH="$HOME/.composer/vendor/bin:$PATH"

# RabbitMQ
export PATH="/usr/local/opt/rabbitmq/sbin:$PATH"

# LaTeX
export PATH="/Library/TeX/texbin:$PATH"

# DotNet for Unity
export PATH="/usr/local/share/dotnet:$PATH"

# Cargo / Rust
export PATH="$HOME/.cargo/bin:$PATH"

# Solana
export PATH="$HOME/.local/share/solana/install/active_release/bin:$PATH"

# Dotfiles scripts (agent-vm, git-ship, ...)
export PATH="${DOTFILES:-$HOME/.dotfiles}/bin:$PATH"

# Local bin directories
export PATH="./bin:./vendor/bin:./node_modules/.bin:$PATH"
