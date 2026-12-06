#!/bin/zsh

set -eo pipefail

: << 'EOF'
    Install Oh My Zsh, Zinit, Starship, and the repository Zsh config.

    This script assumes linux-pre-install.sh has already run.
EOF

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
ZSHRC_SOURCE="$REPO_ROOT/zsh/my.zshrc"
ZSHRC_TARGET="$HOME/.zshrc"

echo "🐚 ZSH configuration script"

# Verify zsh is installed
if ! command -v zsh &> /dev/null; then
    echo "❌ ZSH is not installed. Please run linux-pre-install.sh first."
    exit 1
fi
echo "✅ ZSH is installed."

# Install Oh My Zsh
if [[ -d "$HOME/.oh-my-zsh" ]]; then
    echo "✅ Oh My Zsh is already installed."
else
    echo "🛠️ Installing Oh My Zsh..."
    curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh | RUNZSH=no CHSH=no sh
    echo "✅ Oh My Zsh installed successfully."
fi

# Install Zinit
if [[ -d "$HOME/.local/share/zinit/zinit.git" ]]; then
    echo "✅ Zinit is already installed."
else
    echo "🔌 Installing Zinit..."
    curl --fail --show-error --silent --location https://raw.githubusercontent.com/zdharma-continuum/zinit/HEAD/scripts/install.sh | bash
    echo "✅ Zinit installed successfully."
fi

# Install Starship
if command -v starship &> /dev/null; then
    echo "✅ Starship is already installed."
else
    echo "🚀 Installing Starship prompt..."
    curl -fsSL https://starship.rs/install.sh | sh -s -- -y
    echo "✅ Starship installed."
fi

# Install mise
MISE_BIN="${MISE_INSTALL_PATH:-$(command -v mise 2>/dev/null || true)}"
MISE_BIN="${MISE_BIN:-$HOME/.local/bin/mise}"
if [[ -x "$MISE_BIN" ]]; then
    echo "✅ mise is already installed."
else
    echo "📦 Installing mise..."
    curl -fsSL https://mise.run | MISE_INSTALL_PATH="$MISE_BIN" sh
    if [[ ! -x "$MISE_BIN" ]]; then
        echo "❌ mise was not installed at $MISE_BIN."
        exit 1
    fi
    echo "✅ mise installed successfully."
fi

# Link the repository mise config to the global config
MISE_CONFIG_SOURCE="$REPO_ROOT/mise/config.toml"
MISE_CONFIG_TARGET="$HOME/.config/mise/config.toml"

if [[ ! -f "$MISE_CONFIG_SOURCE" ]]; then
    echo "❌ $MISE_CONFIG_SOURCE not found."
    exit 1
fi

mkdir -p "$(dirname "$MISE_CONFIG_TARGET")"

if [[ -e "$MISE_CONFIG_TARGET" && "$(readlink -f "$MISE_CONFIG_TARGET")" == "$(readlink -f "$MISE_CONFIG_SOURCE")" ]]; then
    echo "✅ ~/.config/mise/config.toml already resolves to the repository config."
else
    if [[ -e "$MISE_CONFIG_TARGET" || -L "$MISE_CONFIG_TARGET" ]]; then
        MISE_BACKUP="$MISE_CONFIG_TARGET.backup.$(date +%Y%m%d%H%M%S)"
        echo "📦 Backing up existing mise config to $MISE_BACKUP"
        mv "$MISE_CONFIG_TARGET" "$MISE_BACKUP"
    fi

    echo "🔗 Linking $MISE_CONFIG_SOURCE -> $MISE_CONFIG_TARGET"
    ln -s "$MISE_CONFIG_SOURCE" "$MISE_CONFIG_TARGET"
fi

# Install the tools from the mise config
echo "📦 Installing mise tools..."
"$MISE_BIN" install --yes

# Install Python interpreters with uv (Python stays under uv, not mise)
"$MISE_BIN" exec -- uv python install --default
"$MISE_BIN" exec -- uv python install 3.12 3.13 3.14

# Install the repository Zsh config
if [[ ! -f "$ZSHRC_SOURCE" ]]; then
    echo "❌ $ZSHRC_SOURCE not found."
    exit 1
fi

if [[ -L "$ZSHRC_TARGET" && "$(readlink "$ZSHRC_TARGET")" == "$ZSHRC_SOURCE" ]]; then
    echo "✅ ~/.zshrc is already linked to the repository config."
else
    if [[ -e "$ZSHRC_TARGET" || -L "$ZSHRC_TARGET" ]]; then
        BACKUP="$ZSHRC_TARGET.backup.$(date +%Y%m%d%H%M%S)"
        echo "📦 Backing up existing .zshrc to $BACKUP"
        mv "$ZSHRC_TARGET" "$BACKUP"
    fi

    echo "🔗 Linking $ZSHRC_SOURCE -> $ZSHRC_TARGET"
    ln -s "$ZSHRC_SOURCE" "$ZSHRC_TARGET"
fi

# Verify installations
echo "🔍 Verifying installations..."
zsh --version
starship --version
"$MISE_BIN" --version
"$MISE_BIN" config ls
"$MISE_BIN" exec -- uv python list
zsh -n "$ZSHRC_SOURCE"
echo "✅ ZSH configuration completed. Restart your shell to apply changes."
