#!/bin/bash
# =============================================================================
# Backup Script - Dotfiles
# =============================================================================
# Creates a timestamped backup of current configurations before any changes
# =============================================================================

set -e  # Exit on error

BACKUP_DATE=$(date +%Y%m%d_%H%M%S)
BACKUP_FILE="$HOME/dotfiles-backup-${BACKUP_DATE}.tar.gz"

echo "🔄 Creating backup of current configurations..."

# Check if files exist before backing up
FILES_TO_BACKUP=""

# Shell configs
[ -f ~/.zshrc ] && FILES_TO_BACKUP="$FILES_TO_BACKUP .zshrc"
[ -f ~/.bashrc ] && FILES_TO_BACKUP="$FILES_TO_BACKUP .bashrc"
[ -f ~/.p10k.zsh ] && FILES_TO_BACKUP="$FILES_TO_BACKUP .p10k.zsh"
[ -f ~/.gitconfig ] && FILES_TO_BACKUP="$FILES_TO_BACKUP .gitconfig"
[ -f ~/.zshenv.local ] && FILES_TO_BACKUP="$FILES_TO_BACKUP .zshenv.local"

# Config directories
[ -d ~/.config/hypr ] && FILES_TO_BACKUP="$FILES_TO_BACKUP .config/hypr"
[ -d ~/.config/kitty ] && FILES_TO_BACKUP="$FILES_TO_BACKUP .config/kitty"
[ -d ~/.config/waybar ] && FILES_TO_BACKUP="$FILES_TO_BACKUP .config/waybar"

if [ -z "$FILES_TO_BACKUP" ]; then
    echo "⚠️  No config files found to backup"
    exit 1
fi

# Create backup
cd ~
tar -czf "$BACKUP_FILE" $FILES_TO_BACKUP 2>/dev/null || {
    echo "❌ Backup failed!"
    exit 1
}

# Verify backup
if [ -f "$BACKUP_FILE" ]; then
    BACKUP_SIZE=$(du -h "$BACKUP_FILE" | cut -f1)
    echo "✅ Backup created successfully!"
    echo "📦 File: $BACKUP_FILE"
    echo "📊 Size: $BACKUP_SIZE"
    echo ""
    echo "📋 Contents:"
    tar -tzf "$BACKUP_FILE" | head -20

    # Show total count
    FILE_COUNT=$(tar -tzf "$BACKUP_FILE" | wc -l)
    if [ $FILE_COUNT -gt 20 ]; then
        echo "... and $((FILE_COUNT - 20)) more files"
    fi
else
    echo "❌ Backup file not created!"
    exit 1
fi

echo ""
echo "💡 To restore: tar -xzf $BACKUP_FILE -C ~"
