#!/bin/bash
# =============================================================================
# Restore Script - Dotfiles
# =============================================================================
# Restores configurations from the most recent backup
# Use this if dotfiles installation breaks something
# =============================================================================

set -e  # Exit on error

echo "🔄 Dotfiles Restore Tool"
echo ""

# Find latest backup
LATEST_BACKUP=$(ls -t ~/dotfiles-backup-*.tar.gz 2>/dev/null | head -1)

if [ -z "$LATEST_BACKUP" ]; then
    echo "❌ Error: No backup found!"
    echo "Backup files should be named: dotfiles-backup-YYYYMMDD_HHMMSS.tar.gz"
    exit 1
fi

echo "📦 Found backup: $(basename $LATEST_BACKUP)"
BACKUP_SIZE=$(du -h "$LATEST_BACKUP" | cut -f1)
BACKUP_DATE=$(basename "$LATEST_BACKUP" | sed 's/dotfiles-backup-\(.*\)\.tar\.gz/\1/')
echo "📊 Size: $BACKUP_SIZE"
echo "📅 Date: $BACKUP_DATE"
echo ""

# Show contents
echo "📋 Backup contains:"
tar -tzf "$LATEST_BACKUP" | head -10
FILE_COUNT=$(tar -tzf "$LATEST_BACKUP" | wc -l)
if [ $FILE_COUNT -gt 10 ]; then
    echo "... and $((FILE_COUNT - 10)) more files"
fi

echo ""
echo "⚠️  WARNING: This will restore all configurations from the backup!"
echo "Current symlinks and configs will be overwritten."
echo ""

read -p "Do you want to continue? (y/n) " -n 1 -r
echo
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    echo "❌ Restore cancelled"
    exit 0
fi

# Remove current symlinks to avoid conflicts
echo ""
echo "🧹 Removing current symlinks..."
[ -L ~/.zshrc ] && rm ~/.zshrc && echo "  Removed ~/.zshrc"
[ -L ~/.bashrc ] && rm ~/.bashrc && echo "  Removed ~/.bashrc"
[ -L ~/.p10k.zsh ] && rm ~/.p10k.zsh && echo "  Removed ~/.p10k.zsh"
[ -L ~/.gitconfig ] && rm ~/.gitconfig && echo "  Removed ~/.gitconfig"
[ -L ~/.config/hypr ] && rm ~/.config/hypr && echo "  Removed ~/.config/hypr"
[ -L ~/.config/kitty ] && rm ~/.config/kitty && echo "  Removed ~/.config/kitty"
[ -L ~/.config/waybar ] && rm ~/.config/waybar && echo "  Removed ~/.config/waybar"

# Extract backup
echo ""
echo "📦 Extracting backup..."
cd ~
tar -xzf "$LATEST_BACKUP"

if [ $? -eq 0 ]; then
    echo ""
    echo "✅ Restore completed successfully!"
    echo ""
    echo "📋 Next steps:"
    echo "1. Reload shell: exec zsh"
    echo "2. Test Hyprland: Super+Shift+R"
    echo "3. If everything works, you can remove the backup:"
    echo "   rm $LATEST_BACKUP"
else
    echo ""
    echo "❌ Restore failed!"
    exit 1
fi
