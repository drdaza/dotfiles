#!/bin/bash
# =============================================================================
# Backup Script - Dotfiles
# =============================================================================
# Creates a timestamped backup of the current configurations before any changes.
#
# Usage: backup.sh [--dry-run] [--help]
#
# Layout notes (keep in sync with install.sh!):
#   * ~/.config/{hypr,kitty,waybar,dunst,rofi} and the shell/git dotfiles are
#     SYMLINKS into ~/dotfiles. A plain `tar -czf` would store them as symlink
#     entries and the backup would contain NO configuration at all.
#     This script therefore always uses `-h` (--dereference) so that the
#     archive holds the real files, and then VERIFIES that.
#   * SDDM lives outside $HOME: root-owned drop-ins in /etc/sddm.conf.d and the
#     theme copied into /usr/share/sddm/themes. Those are archived read-only
#     under .dotfiles-backup-meta/ and are NEVER restored automatically.
# =============================================================================

set -euo pipefail

DOTFILES_DIR="${DOTFILES_DIR:-$HOME/dotfiles}"
BACKUP_DIR="${BACKUP_DIR:-$HOME}"
BACKUP_PREFIX="${BACKUP_PREFIX:-dotfiles-backup}"
SDDM_CONF_D="${SDDM_CONF_D:-/etc/sddm.conf.d}"
SDDM_THEMES_DIR="${SDDM_THEMES_DIR:-/usr/share/sddm/themes}"

BACKUP_DATE="$(date +%Y%m%d_%H%M%S)"
META_DIR=".dotfiles-backup-meta"
DRY_RUN=0

# -----------------------------------------------------------------------------
# Argument parsing
# -----------------------------------------------------------------------------
for arg in "$@"; do
    case "$arg" in
        -n|--dry-run)
            DRY_RUN=1
            ;;
        -h|--help)
            echo "Usage: $(basename "$0") [--dry-run] [--help]"
            echo ""
            echo "  -n, --dry-run   Show what would be archived, change nothing"
            echo "  -h, --help      Show this help"
            echo ""
            echo "Environment overrides (for testing only):"
            echo "  DOTFILES_DIR BACKUP_DIR BACKUP_PREFIX SDDM_CONF_D SDDM_THEMES_DIR"
            exit 0
            ;;
        *)
            echo "❌ Unknown option: $arg (try --help)"
            exit 1
            ;;
    esac
done

# -----------------------------------------------------------------------------
# What to back up  (paths are relative to $HOME)
# KEEP IN SYNC WITH install.sh's SHELL_LINKS / GIT_LINKS / CONFIG_LINKS.
# -----------------------------------------------------------------------------
MANAGED_FILES=(
    ".zshrc"
    ".bashrc"
    ".p10k.zsh"
    ".gitconfig"
)
MANAGED_DIRS=(
    ".config/hypr"
    ".config/kitty"
    ".config/waybar"
    ".config/dunst"
    ".config/rofi"
)
# Not symlinked by install.sh, but must be preserved (contains secrets).
EXTRA_FILES=(
    ".zshenv.local"
)

echo "🔄 Creating backup of current configurations..."
echo ""
if [ "$DRY_RUN" -eq 1 ]; then
    echo "🧪 DRY RUN - nothing will be written."
    echo ""
fi

# -----------------------------------------------------------------------------
# Collect the items that actually exist (array - never unquoted word splitting)
# -----------------------------------------------------------------------------
TAR_ITEMS=()
PRESENT_DIRS=()

for rel in "${MANAGED_FILES[@]}" "${EXTRA_FILES[@]}"; do
    # -e follows symlinks on purpose: we want the TARGET to exist.
    if [ -e "$HOME/$rel" ]; then
        TAR_ITEMS+=( "$rel" )
        if [ -L "$HOME/$rel" ]; then
            echo "  📄 $rel (symlink → $(readlink "$HOME/$rel")) - will be dereferenced"
        else
            echo "  📄 $rel"
        fi
    else
        echo "  ⏭️  $rel (not present, skipping)"
    fi
done

for rel in "${MANAGED_DIRS[@]}"; do
    if [ -d "$HOME/$rel" ]; then
        TAR_ITEMS+=( "$rel" )
        PRESENT_DIRS+=( "$rel" )
        if [ -L "$HOME/$rel" ]; then
            echo "  📁 $rel (symlink → $(readlink "$HOME/$rel")) - will be dereferenced"
        else
            echo "  📁 $rel"
        fi
    else
        echo "  ⏭️  $rel (not present, skipping)"
    fi
done

if [ "${#TAR_ITEMS[@]}" -eq 0 ]; then
    echo ""
    echo "⚠️  No config files found to backup"
    exit 1
fi

# -----------------------------------------------------------------------------
# SDDM material (lives outside $HOME, archived for reference only)
# -----------------------------------------------------------------------------
SDDM_SRC="$DOTFILES_DIR/sddm"
SDDM_DROPIN_SRC="$SDDM_SRC/sddm.conf.d"
SDDM_THEME=""
if [ -f "$SDDM_DROPIN_SRC/00-theme.conf" ]; then
    SDDM_THEME="$(sed -n 's/^[[:space:]]*Current[[:space:]]*=[[:space:]]*//p' \
        "$SDDM_DROPIN_SRC/00-theme.conf" | head -1)"
fi

echo ""
echo "🎨 SDDM material (reference copy, never auto-restored):"
[ -d "$SDDM_DROPIN_SRC" ] \
    && echo "  📁 repo drop-ins: $SDDM_DROPIN_SRC" \
    || echo "  ⏭️  repo drop-ins: $SDDM_DROPIN_SRC not found"
if [ -n "$SDDM_THEME" ]; then
    echo "  🎨 theme name: $SDDM_THEME"
    [ -d "$SDDM_SRC/themes/$SDDM_THEME" ] \
        && echo "  📁 repo theme: $SDDM_SRC/themes/$SDDM_THEME" \
        || echo "  ⚠️  repo theme missing: $SDDM_SRC/themes/$SDDM_THEME"
    [ -d "$SDDM_THEMES_DIR/$SDDM_THEME" ] \
        && echo "  ✅ installed theme present: $SDDM_THEMES_DIR/$SDDM_THEME" \
        || echo "  ⚠️  theme NOT installed in $SDDM_THEMES_DIR (run install.sh)"
else
    echo "  ⚠️  could not determine theme name from 00-theme.conf"
fi

# Live /etc drop-ins are root-owned but world-readable on this system; copy
# whatever is readable and say so when something is not.
SDDM_LIVE_READABLE=0
SDDM_LIVE_UNREADABLE=0
if [ -d "$SDDM_CONF_D" ]; then
    for f in "$SDDM_CONF_D"/*.conf; do
        [ -e "$f" ] || continue
        if [ -r "$f" ]; then
            SDDM_LIVE_READABLE=$((SDDM_LIVE_READABLE + 1))
        else
            SDDM_LIVE_UNREADABLE=$((SDDM_LIVE_UNREADABLE + 1))
        fi
    done
    echo "  📄 live $SDDM_CONF_D: $SDDM_LIVE_READABLE readable, $SDDM_LIVE_UNREADABLE unreadable"
    [ "$SDDM_LIVE_UNREADABLE" -gt 0 ] && \
        echo "  ⚠️  some live drop-ins need root to read - only the repo copies are archived"
else
    echo "  ⏭️  live $SDDM_CONF_D not found"
fi

# -----------------------------------------------------------------------------
# Dry run stops here: no temp dir, no archive, zero filesystem changes.
# -----------------------------------------------------------------------------
if [ "$DRY_RUN" -eq 1 ]; then
    echo ""
    echo "Planned archive: $BACKUP_DIR/${BACKUP_PREFIX}-${BACKUP_DATE}.tar.gz"
    echo "Planned contents (relative to \$HOME, dereferenced with -h):"
    for item in "${TAR_ITEMS[@]}"; do
        echo "  • $item"
    done
    echo "  • $META_DIR/   (sddm reference copies + NOTES.txt)"
    echo ""
    echo "🧪 Dry run complete - nothing was written."
    exit 0
fi

# -----------------------------------------------------------------------------
# Pick a non-colliding filename (two runs in the same second must not clobber)
# -----------------------------------------------------------------------------
mkdir -p "$BACKUP_DIR"

# claim_backup_file <base.tar.gz>
# Atomically creates the placeholder with `noclobber`, so even two runs started
# in the very same second (or in parallel) can never claim the same name.
claim_backup_file() {
    local base="$1" candidate="$1" i=1
    while :; do
        if ( set -o noclobber; : > "$candidate" ) 2>/dev/null; then
            printf '%s\n' "$candidate"
            return 0
        fi
        candidate="${base%.tar.gz}_${i}.tar.gz"
        i=$((i + 1))
        if [ "$i" -gt 1000 ]; then
            return 1
        fi
    done
}

BACKUP_BASE="$BACKUP_DIR/${BACKUP_PREFIX}-${BACKUP_DATE}.tar.gz"
if ! BACKUP_FILE="$(claim_backup_file "$BACKUP_BASE")"; then
    echo "❌ Could not find a free backup filename for $BACKUP_DATE"
    exit 1
fi
if [ "$BACKUP_FILE" != "$BACKUP_BASE" ]; then
    echo ""
    echo "ℹ️  A backup for this timestamp exists; using $(basename "$BACKUP_FILE")"
fi

# -----------------------------------------------------------------------------
# Stage the out-of-$HOME material
# -----------------------------------------------------------------------------
STAGE=""
cleanup() {
    [ -n "$STAGE" ] && [ -d "$STAGE" ] && rm -rf "$STAGE"
    # Never leave a 0-byte placeholder behind if we die early.
    if [ -n "${BACKUP_FILE:-}" ] && [ -f "$BACKUP_FILE" ] && [ ! -s "$BACKUP_FILE" ]; then
        rm -f "$BACKUP_FILE"
    fi
    return 0
}
trap cleanup EXIT

STAGE="$(mktemp -d)"
META_STAGE="$STAGE/$META_DIR"
mkdir -p "$META_STAGE/sddm"

[ -d "$SDDM_SRC" ] && cp -a "$SDDM_SRC" "$META_STAGE/sddm/repo"
if [ -d "$SDDM_CONF_D" ]; then
    mkdir -p "$META_STAGE/sddm/live-etc-sddm.conf.d"
    for f in "$SDDM_CONF_D"/*.conf; do
        [ -e "$f" ] || continue
        [ -r "$f" ] && cp -a "$f" "$META_STAGE/sddm/live-etc-sddm.conf.d/" || true
    done
fi
[ -n "$SDDM_THEME" ] && printf '%s\n' "$SDDM_THEME" > "$META_STAGE/sddm/THEME_NAME"

cat > "$META_STAGE/NOTES.txt" <<NOTES
Dotfiles backup metadata
========================
Created      : $BACKUP_DATE
Archive      : $(basename "$BACKUP_FILE")
Dotfiles repo: $DOTFILES_DIR
SDDM theme   : ${SDDM_THEME:-<unknown>}

Everything outside this $META_DIR/ directory is relative to \$HOME and is
stored DEREFERENCED (real files, not symlinks), so it can be extracted with:
    tar -xzf <archive> -C ~ --exclude='$META_DIR*'

The login screen (SDDM) is NOT restored by restore.sh:
  * /etc/sddm.conf.d/*.conf  -> reference copies in $META_DIR/sddm/live-etc-sddm.conf.d/
  * repo copies              -> $META_DIR/sddm/repo/
  * theme is COPIED (never symlinked) into $SDDM_THEMES_DIR/${SDDM_THEME:-<theme>}
Re-apply it with:  $DOTFILES_DIR/scripts/install.sh   (asks for sudo)
To undo the Wayland greeter:  sudo ~/archive/sddm-plan/undo-wayland.sh
NOTES

# -----------------------------------------------------------------------------
# Create the archive
#   -h / --dereference : store the real files behind the symlinks
#   no 2>/dev/null     : tar errors must be visible
# -----------------------------------------------------------------------------
echo ""
echo "📦 Writing $(basename "$BACKUP_FILE") ..."

TAR_ERR="$STAGE/tar.err"
set +e
tar -czhf "$BACKUP_FILE" \
    -C "$HOME" "${TAR_ITEMS[@]}" \
    -C "$STAGE" "$META_DIR" 2> "$TAR_ERR"
TAR_RC=$?
set -e

if [ -s "$TAR_ERR" ]; then
    echo "⚠️  tar reported:"
    sed 's/^/     /' "$TAR_ERR"
fi
if [ "$TAR_RC" -ne 0 ]; then
    echo "❌ Backup failed (tar exit $TAR_RC)!"
    echo "💡 A dangling symlink inside a config dir is the usual cause:"
    echo "   find -L ~/.config/hypr ~/.config/kitty ~/.config/waybar \\"
    echo "        ~/.config/dunst ~/.config/rofi -type l"
    rm -f "$BACKUP_FILE"
    exit 1
fi
if [ ! -s "$BACKUP_FILE" ]; then
    echo "❌ Backup file was not created (or is empty)!"
    exit 1
fi

# -----------------------------------------------------------------------------
# Verify the archive really contains data, not symlink stubs
# -----------------------------------------------------------------------------
echo ""
echo "🔍 Verifying archive..."

LISTING="$STAGE/listing.txt"
VERBOSE_LISTING="$STAGE/listing-v.txt"
if ! tar -tzf "$BACKUP_FILE" > "$LISTING" 2> "$STAGE/list.err"; then
    echo "❌ Archive is unreadable!"
    sed 's/^/     /' "$STAGE/list.err"
    exit 1
fi
# Count only the $HOME payload: the reference copies under $META_DIR must never
# be able to satisfy these assertions (NOTES.txt is always a regular file, and
# the repo's sddm/ tree may legitimately contain symlinks of its own).
tar -tvzf "$BACKUP_FILE" \
    --exclude="$META_DIR" --exclude="$META_DIR/*" > "$VERBOSE_LISTING"

MEMBER_COUNT="$(wc -l < "$LISTING")"
REGULAR_COUNT="$(awk '/^-/' "$VERBOSE_LISTING" | wc -l)"
SYMLINK_COUNT="$(awk '/^l/' "$VERBOSE_LISTING" | wc -l)"

echo "  members: $MEMBER_COUNT   regular files: $REGULAR_COUNT   symlinks: $SYMLINK_COUNT"

if [ "$MEMBER_COUNT" -eq 0 ]; then
    echo "❌ Archive is empty! Refusing to keep it."
    rm -f "$BACKUP_FILE"
    exit 1
fi
if [ "$REGULAR_COUNT" -eq 0 ]; then
    echo "❌ Archive contains no real config files (stub-only backup)! Refusing to keep it."
    rm -f "$BACKUP_FILE"
    exit 1
fi
if [ "$SYMLINK_COUNT" -ne 0 ]; then
    echo "❌ Archive contains $SYMLINK_COUNT symlink entrie(s) - -h did not work:"
    awk '/^l/' "$VERBOSE_LISTING" | sed 's/^/     /'
    echo "   A backup of symlinks restores links, not configs. Refusing to keep it."
    rm -f "$BACKUP_FILE"
    exit 1
fi

# Every managed config dir that exists must have contributed real content.
VERIFY_FAILED=0
for rel in "${PRESENT_DIRS[@]}"; do
    n="$(awk -v p="$rel/" 'index($0, p) == 1' "$LISTING" | wc -l)"
    if [ "$n" -eq 0 ]; then
        echo "❌ $rel contributed 0 members to the archive!"
        VERIFY_FAILED=1
    else
        echo "  ✅ $rel: $n members"
    fi
done
if [ "$VERIFY_FAILED" -ne 0 ]; then
    echo "❌ Verification failed. Refusing to keep a broken backup."
    rm -f "$BACKUP_FILE"
    exit 1
fi

BACKUP_SIZE="$(du -h "$BACKUP_FILE" | cut -f1)"
echo ""
echo "✅ Backup created and verified!"
echo "📦 File: $BACKUP_FILE"
echo "📊 Size: $BACKUP_SIZE"
echo ""
echo "📋 Contents (first 20 of $MEMBER_COUNT):"
head -20 "$LISTING" | sed 's/^/  /'
if [ "$MEMBER_COUNT" -gt 20 ]; then
    echo "  ... and $((MEMBER_COUNT - 20)) more"
fi

echo ""
echo "💡 To restore:  $DOTFILES_DIR/scripts/restore.sh"
echo "   (manual:     tar -xzf $BACKUP_FILE -C ~ --exclude='${META_DIR}*')"
echo "ℹ️  The login screen is NOT covered - see $META_DIR/NOTES.txt in the archive."
