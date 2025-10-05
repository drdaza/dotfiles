#!/bin/bash
# =============================================================================
# Install Script - Dotfiles
# =============================================================================
# Creates symlinks from dotfiles repo to their proper locations
# IMPORTANT: Run backup.sh first!
# =============================================================================

set -e  # Exit on error

DOTFILES_DIR="$HOME/dotfiles"

echo "🚀 Installing dotfiles..."
echo ""

# Check if dotfiles directory exists
if [ ! -d "$DOTFILES_DIR" ]; then
    echo "❌ Error: $DOTFILES_DIR not found!"
    echo "Please clone the dotfiles repository first."
    exit 1
fi

# Check if backup exists
LATEST_BACKUP=$(ls -t ~/dotfiles-backup-*.tar.gz 2>/dev/null | head -1)
if [ -z "$LATEST_BACKUP" ]; then
    echo "⚠️  WARNING: No backup found!"
    read -p "Do you want to create a backup now? (y/n) " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        $DOTFILES_DIR/scripts/backup.sh
    else
        echo "❌ Aborted. Please run backup.sh first!"
        exit 1
    fi
else
    echo "✅ Found backup: $(basename $LATEST_BACKUP)"
fi

echo ""
echo "📝 Creating symlinks..."
echo ""

# Function to create symlink safely
create_symlink() {
    local source=$1
    local target=$2

    if [ -L "$target" ]; then
        echo "🔗 $target (already symlink, updating)"
        ln -sf "$source" "$target"
    elif [ -e "$target" ]; then
        echo "📦 $target (backing up as .backup)"
        mv "$target" "${target}.backup"
        ln -s "$source" "$target"
        echo "🔗 $target → $source"
    else
        ln -s "$source" "$target"
        echo "🔗 $target → $source"
    fi
}

# Shell configurations
echo "🐚 Shell configurations:"
create_symlink "$DOTFILES_DIR/shell/.zshrc" "$HOME/.zshrc"
create_symlink "$DOTFILES_DIR/shell/.bashrc" "$HOME/.bashrc"
create_symlink "$DOTFILES_DIR/shell/.p10k.zsh" "$HOME/.p10k.zsh"

# Git configuration
echo ""
echo "📂 Git configuration:"
create_symlink "$DOTFILES_DIR/git/.gitconfig" "$HOME/.gitconfig"

# Application configs
echo ""
echo "⚙️  Application configurations:"
create_symlink "$DOTFILES_DIR/config/hypr" "$HOME/.config/hypr"
create_symlink "$DOTFILES_DIR/config/kitty" "$HOME/.config/kitty"
create_symlink "$DOTFILES_DIR/config/waybar" "$HOME/.config/waybar"

# Check for secrets file
echo ""
if [ ! -f "$HOME/.zshenv.local" ]; then
    echo "⚠️  WARNING: ~/.zshenv.local not found!"
    echo "💡 Create it from template:"
    echo "   cp $DOTFILES_DIR/shell/secrets.zsh.example ~/.zshenv.local"
    echo "   vim ~/.zshenv.local  # Add your API keys"
else
    echo "✅ Secrets file exists: ~/.zshenv.local"
fi

echo ""
echo "✅ Dotfiles installed successfully!"
echo ""
echo "📋 Next steps:"
echo "1. Reload shell: exec zsh"
echo "2. Test Hyprland: Super+Shift+R (reload config)"
echo "3. If issues occur, restore backup:"
echo "   tar -xzf $LATEST_BACKUP -C ~"
