#!/bin/bash
# =============================================================================
# Restore Script - Dotfiles
# =============================================================================
# Restores configurations from the most recent backup.
# Use this if dotfiles installation breaks something.
#
# Usage: restore.sh [--dry-run] [--skip-snapshot] [--help]
#
# Safety notes (why this script looks paranoid):
#   * ~/.config/{hypr,kitty,waybar,dunst,rofi} are SYMLINKS into ~/dotfiles.
#     Extracting an archive on top of a live symlink can make tar write THROUGH
#     the link and overwrite the dotfiles repo itself. Every managed symlink is
#     therefore removed before extracting - that is what makes the result
#     independent of the tar version and of $TAR_OPTIONS.
#   * A snapshot of the CURRENT state is taken before anything is touched.
#   * Paths present on disk but absent from the archive are LEFT ALONE; this
#     script never deletes configuration it cannot put back.
#   * The login screen (SDDM) lives in /etc/sddm.conf.d and is NOT restored.
# =============================================================================

set -euo pipefail

DOTFILES_DIR="${DOTFILES_DIR:-$HOME/dotfiles}"
BACKUP_DIR="${BACKUP_DIR:-$HOME}"
BACKUP_PREFIX="${BACKUP_PREFIX:-dotfiles-backup}"
SNAPSHOT_PREFIX="${SNAPSHOT_PREFIX:-dotfiles-presnapshot}"
SDDM_CONF_D="${SDDM_CONF_D:-/etc/sddm.conf.d}"
SDDM_UNDO_SCRIPT="${SDDM_UNDO_SCRIPT:-$HOME/archive/sddm-plan/undo-wayland.sh}"

META_DIR=".dotfiles-backup-meta"
DRY_RUN=0
SKIP_SNAPSHOT=0

# -----------------------------------------------------------------------------
# Argument parsing
# -----------------------------------------------------------------------------
for arg in "$@"; do
    case "$arg" in
        -n|--dry-run)
            DRY_RUN=1
            ;;
        --skip-snapshot)
            SKIP_SNAPSHOT=1
            ;;
        -h|--help)
            echo "Usage: $(basename "$0") [--dry-run] [--skip-snapshot] [--help]"
            echo ""
            echo "  -n, --dry-run        Show exactly what would happen, change nothing"
            echo "      --skip-snapshot  Do not snapshot the current state first"
            echo "                       (emergency use only - you lose the undo path)"
            echo "  -h, --help           Show this help"
            echo ""
            echo "Environment overrides (for testing only):"
            echo "  DOTFILES_DIR BACKUP_DIR BACKUP_PREFIX SNAPSHOT_PREFIX"
            echo "  SDDM_CONF_D SDDM_UNDO_SCRIPT"
            exit 0
            ;;
        *)
            echo "❌ Unknown option: $arg (try --help)"
            exit 1
            ;;
    esac
done

# -----------------------------------------------------------------------------
# Managed paths (relative to $HOME)
# KEEP IN SYNC WITH install.sh's SHELL_LINKS / GIT_LINKS / CONFIG_LINKS
# and with backup.sh.
# -----------------------------------------------------------------------------
MANAGED_PATHS=(
    ".zshrc"
    ".bashrc"
    ".p10k.zsh"
    ".gitconfig"
    ".config/hypr"
    ".config/kitty"
    ".config/waybar"
    ".config/dunst"
    ".config/rofi"
)

echo "🔄 Dotfiles Restore Tool"
echo ""
if [ "$DRY_RUN" -eq 1 ]; then
    echo "🧪 DRY RUN - nothing will be removed, extracted or written."
    echo ""
fi

# -----------------------------------------------------------------------------
# Find the newest backup BY THE TIMESTAMP IN ITS NAME (not by mtime: a copied
# or touched file would otherwise win).
# -----------------------------------------------------------------------------
shopt -s nullglob
CANDIDATES=( "$BACKUP_DIR/${BACKUP_PREFIX}"-*.tar.gz )
shopt -u nullglob

STAMPED=()
if [ "${#CANDIDATES[@]}" -gt 0 ]; then
    for f in "${CANDIDATES[@]}"; do
        name="$(basename "$f")"
        stamp="${name#"${BACKUP_PREFIX}"-}"
        stamp="${stamp%.tar.gz}"
        # YYYYMMDD_HHMMSS with an optional _N collision suffix
        if [[ "$stamp" =~ ^[0-9]{8}_[0-9]{6}(_[0-9]+)?$ ]]; then
            STAMPED+=( "$stamp|$f" )
        else
            echo "⏭️  Ignoring (name has no valid timestamp): $name"
        fi
    done
fi

if [ "${#STAMPED[@]}" -eq 0 ]; then
    echo "❌ Error: No backup found in $BACKUP_DIR!"
    echo "Backup files should be named: ${BACKUP_PREFIX}-YYYYMMDD_HHMMSS.tar.gz"
    echo "💡 Create one with: $DOTFILES_DIR/scripts/backup.sh"
    exit 1
fi

NEWEST="$(printf '%s\n' "${STAMPED[@]}" | sort | tail -1)"
BACKUP_DATE="${NEWEST%%|*}"
LATEST_BACKUP="${NEWEST#*|}"

BACKUP_SIZE="$(du -h "$LATEST_BACKUP" | cut -f1)"
echo "📦 Found backup: $(basename "$LATEST_BACKUP")"
echo "📊 Size: $BACKUP_SIZE"
echo "📅 Date: $BACKUP_DATE"
if [ "${#STAMPED[@]}" -gt 1 ]; then
    echo "ℹ️  ${#STAMPED[@]} backups available; newest by filename timestamp chosen."
fi
echo ""

# -----------------------------------------------------------------------------
# Read the archive listing once
# -----------------------------------------------------------------------------
LISTING="$(mktemp)"
cleanup() {
    rm -f "$LISTING"
}
trap cleanup EXIT

if ! tar -tzf "$LATEST_BACKUP" > "$LISTING" 2> "${LISTING}.err"; then
    echo "❌ Cannot read the archive:"
    sed 's/^/     /' "${LISTING}.err"
    rm -f "${LISTING}.err"
    exit 1
fi
rm -f "${LISTING}.err"

# Normalise a leading "./" (archives made with `tar -C dir .` carry it) so the
# membership tests below work regardless of how the archive was created.
sed -i 's|^\./||' "$LISTING"

MEMBER_COUNT="$(wc -l < "$LISTING")"
if [ "$MEMBER_COUNT" -eq 0 ]; then
    echo "❌ The archive is empty - nothing to restore."
    exit 1
fi

echo "📋 Backup contains $MEMBER_COUNT members, first 10:"
head -10 "$LISTING" | sed 's/^/  /'
if [ "$MEMBER_COUNT" -gt 10 ]; then
    echo "  ... and $((MEMBER_COUNT - 10)) more"
fi

# Warn about a symlink-stub archive (what the old backup.sh used to produce).
SYMLINK_COUNT="$(tar -tvzf "$LATEST_BACKUP" | awk '/^l/' | wc -l)"
if [ "$SYMLINK_COUNT" -gt 0 ]; then
    echo ""
    echo "🚨 WARNING: this archive holds $SYMLINK_COUNT symlink entrie(s)."
    echo "   It was probably made before backup.sh used -h, so it may restore"
    echo "   links instead of real configuration. Check it before relying on it."
fi

# -----------------------------------------------------------------------------
# Work out what will and will not be restored
# -----------------------------------------------------------------------------
in_archive() {
    local rel="$1"
    awk -v p="$rel" -v d="$rel/" 'index($0,d)==1 || $0==p || $0==d { found=1; exit } END { exit !found }' "$LISTING"
}

TO_RESTORE=()
MISSING_BUT_LIVE=()
for rel in "${MANAGED_PATHS[@]}"; do
    if in_archive "$rel"; then
        TO_RESTORE+=( "$rel" )
    elif [ -e "$HOME/$rel" ] || [ -L "$HOME/$rel" ]; then
        MISSING_BUT_LIVE+=( "$rel" )
    fi
done

echo ""
echo "✅ Will be restored from the archive:"
if [ "${#TO_RESTORE[@]}" -eq 0 ]; then
    echo "  (none of the managed paths are in this archive!)"
else
    for rel in "${TO_RESTORE[@]}"; do
        if [ -L "$HOME/$rel" ]; then
            echo "  • $rel  (live symlink → $(readlink "$HOME/$rel"); link removed first)"
        elif [ -e "$HOME/$rel" ]; then
            echo "  • $rel  (existing real file/dir; will be overwritten)"
        else
            echo "  • $rel  (not present; will be created)"
        fi
    done
fi

if [ "${#MISSING_BUT_LIVE[@]}" -gt 0 ]; then
    echo ""
    echo "🚨 Present on disk but NOT in the archive - LEFT UNTOUCHED:"
    for rel in "${MISSING_BUT_LIVE[@]}"; do
        echo "  • $rel"
    done
    echo "  (this script never deletes config it cannot restore; your symlinks"
    echo "   into $DOTFILES_DIR and their data stay exactly as they are)"
fi

# -----------------------------------------------------------------------------
# SDDM is out of scope - say so loudly
# -----------------------------------------------------------------------------
echo ""
echo "🎨 Login screen (SDDM) is NOT restored by this script:"
echo "  • its config lives in $SDDM_CONF_D (root-owned drop-ins)"
echo "  • the theme lives in /usr/share/sddm/themes (copied, never symlinked)"
echo "  • reference copies are inside the archive under $META_DIR/sddm/"
echo "  • to re-apply it:    $DOTFILES_DIR/scripts/install.sh   (asks for sudo)"
echo "  • to recover the login screen / undo the Wayland greeter:"
echo "      sudo $SDDM_UNDO_SCRIPT"
if [ ! -e "$SDDM_UNDO_SCRIPT" ]; then
    echo "    ⚠️  (not found at that path - look in ~/archive/sddm-plan/)"
fi

# -----------------------------------------------------------------------------
# Dry run stops here
# -----------------------------------------------------------------------------
if [ "$DRY_RUN" -eq 1 ]; then
    echo ""
    echo "Planned actions (not performed):"
    if [ "$SKIP_SNAPSHOT" -eq 0 ]; then
        echo "  1. snapshot current state → $BACKUP_DIR/${SNAPSHOT_PREFIX}-<timestamp>.tar.gz"
    else
        echo "  1. (snapshot skipped by --skip-snapshot)"
    fi
    echo "  2. remove these managed symlinks:"
    for rel in "${TO_RESTORE[@]}"; do
        [ -L "$HOME/$rel" ] && echo "       rm $HOME/$rel"
    done
    echo "  3. tar -xzf $(basename "$LATEST_BACKUP") -C $HOME --exclude='${META_DIR}*'"
    echo ""
    echo "🧪 Dry run complete - nothing was changed."
    exit 0
fi

if [ "${#TO_RESTORE[@]}" -eq 0 ]; then
    echo ""
    echo "❌ Nothing restorable in this archive. Aborting before touching anything."
    exit 1
fi

# -----------------------------------------------------------------------------
# Confirm
# -----------------------------------------------------------------------------
echo ""
echo "⚠️  WARNING: this will replace the configurations listed above."
echo ""
read -r -p "Do you want to continue? (y/n) " REPLY || REPLY="n"
echo ""
if [[ ! "$REPLY" =~ ^[Yy]$ ]]; then
    echo "❌ Restore cancelled"
    exit 0
fi

# -----------------------------------------------------------------------------
# 1. Snapshot the CURRENT state first, so this restore is itself undoable
# -----------------------------------------------------------------------------
SNAPSHOT_FILE=""
if [ "$SKIP_SNAPSHOT" -eq 1 ]; then
    echo "⏭️  Snapshot skipped (--skip-snapshot). This restore cannot be undone."
else
    echo "📸 Snapshotting the current state first..."
    if [ -x "$DOTFILES_DIR/scripts/backup.sh" ]; then
        if BACKUP_PREFIX="$SNAPSHOT_PREFIX" BACKUP_DIR="$BACKUP_DIR" \
                DOTFILES_DIR="$DOTFILES_DIR" "$DOTFILES_DIR/scripts/backup.sh" \
                > /dev/null 2>&1; then
            shopt -s nullglob
            SNAPS=( "$BACKUP_DIR/${SNAPSHOT_PREFIX}"-*.tar.gz )
            shopt -u nullglob
            [ "${#SNAPS[@]}" -gt 0 ] && \
                SNAPSHOT_FILE="$(printf '%s\n' "${SNAPS[@]}" | sort | tail -1)"
        fi
    fi
    if [ -z "$SNAPSHOT_FILE" ]; then
        # Fallback: inline snapshot of whatever exists right now.
        SNAP_ITEMS=()
        for rel in "${MANAGED_PATHS[@]}" ".zshenv.local"; do
            [ -e "$HOME/$rel" ] && SNAP_ITEMS+=( "$rel" )
        done
        if [ "${#SNAP_ITEMS[@]}" -gt 0 ]; then
            SNAPSHOT_FILE="$BACKUP_DIR/${SNAPSHOT_PREFIX}-$(date +%Y%m%d_%H%M%S).tar.gz"
            i=1
            while [ -e "$SNAPSHOT_FILE" ]; do
                SNAPSHOT_FILE="$BACKUP_DIR/${SNAPSHOT_PREFIX}-$(date +%Y%m%d_%H%M%S)_${i}.tar.gz"
                i=$((i + 1))
            done
            tar -czhf "$SNAPSHOT_FILE" -C "$HOME" "${SNAP_ITEMS[@]}"
        fi
    fi
    if [ -s "${SNAPSHOT_FILE:-/nonexistent}" ]; then
        echo "✅ Snapshot saved: $SNAPSHOT_FILE"
    else
        echo "❌ Could not create a snapshot of the current state."
        echo "   Refusing to continue. Re-run with --skip-snapshot to override."
        exit 1
    fi
fi

# -----------------------------------------------------------------------------
# 2. Remove EVERY managed symlink we are about to restore.
#    Without this, tar can write through a symlinked config dir and overwrite
#    $DOTFILES_DIR itself. Removing a symlink destroys no data.
# -----------------------------------------------------------------------------
echo ""
echo "🧹 Removing managed symlinks so tar cannot write into $DOTFILES_DIR..."
REMOVED=0
for rel in "${TO_RESTORE[@]}"; do
    if [ -L "$HOME/$rel" ]; then
        rm -f "$HOME/$rel"
        echo "  Removed ~/$rel"
        REMOVED=$((REMOVED + 1))
    fi
done
[ "$REMOVED" -eq 0 ] && echo "  (no managed symlinks present)"

# -----------------------------------------------------------------------------
# 3. Extract (the metadata directory is reference-only, never unpacked)
# -----------------------------------------------------------------------------
echo ""
echo "📦 Extracting backup..."
if tar -xzf "$LATEST_BACKUP" -C "$HOME" \
        --exclude="$META_DIR" --exclude="$META_DIR/*"; then
    echo "✅ Extraction finished"
else
    echo "❌ Restore failed while extracting!"
    [ -n "$SNAPSHOT_FILE" ] && echo "💡 Your pre-restore snapshot: $SNAPSHOT_FILE"
    exit 1
fi

# -----------------------------------------------------------------------------
# 4. Verify the result
# -----------------------------------------------------------------------------
echo ""
echo "🔍 Verifying restored paths..."
VERIFY_FAILED=0
for rel in "${TO_RESTORE[@]}"; do
    if [ ! -e "$HOME/$rel" ]; then
        echo "  ❌ ~/$rel is missing after extraction"
        VERIFY_FAILED=1
    elif [ -L "$HOME/$rel" ]; then
        echo "  ⚠️  ~/$rel is still a symlink → $(readlink "$HOME/$rel")"
        VERIFY_FAILED=1
    else
        echo "  ✅ ~/$rel (real file/dir)"
    fi
done

echo ""
if [ "$VERIFY_FAILED" -eq 0 ]; then
    echo "✅ Restore completed successfully!"
else
    echo "⚠️  Restore completed with warnings (see above)."
fi

echo ""
echo "📋 Next steps:"
echo "1. Reload shell: exec zsh"
echo "2. Test Hyprland: Super+Shift+R"
[ -n "$SNAPSHOT_FILE" ] && \
    echo "3. To undo this restore: tar -xzf $SNAPSHOT_FILE -C ~"
echo ""
echo "ℹ️  Your configs are now REAL FILES, no longer symlinks into $DOTFILES_DIR."
echo "   Re-run $DOTFILES_DIR/scripts/install.sh to go back to managed symlinks."
echo "ℹ️  The login screen was not touched (see the SDDM note above)."
