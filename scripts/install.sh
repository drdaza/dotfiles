#!/bin/bash
# =============================================================================
# Install Script - Dotfiles
# =============================================================================
# Creates symlinks from dotfiles repo to their proper locations.
# IMPORTANT: Run backup.sh first!
#
# Usage: install.sh [--dry-run] [--help]
#
# Layout notes (keep in sync with the real system!):
#   * Hyprland is configured in Lua (hyprland.lua + hypr-conf/*.lua).
#     There is no hyprlang ".conf" tree to copy any more.
#   * SDDM has NO /etc/sddm.conf. Configuration lives in root-owned drop-ins
#     under /etc/sddm.conf.d/. This script installs them with
#     `sudo install -m644` and NEVER creates /etc/sddm.conf:
#     a /etc/sddm.conf symlink into $HOME would let a non-root user edit a
#     file read by a root process, and it outranks every drop-in.
#   * The SDDM theme is COPIED into /usr/share/sddm/themes/ (never symlinked):
#     /home is 0700, so the `sddm` user cannot follow a link into it.
# =============================================================================

set -euo pipefail

DOTFILES_DIR="${DOTFILES_DIR:-$HOME/dotfiles}"
TIMESTAMP="$(date +%Y%m%d_%H%M%S)"
DRY_RUN=0

# System paths (overridable for testing - never point these at a live system)
SDDM_CONF_D="${SDDM_CONF_D:-/etc/sddm.conf.d}"
SDDM_THEMES_DIR="${SDDM_THEMES_DIR:-/usr/share/sddm/themes}"
SDDM_LEGACY_CONF="${SDDM_LEGACY_CONF:-/etc/sddm.conf}"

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
            echo "  -n, --dry-run   Print every action without changing anything"
            echo "  -h, --help      Show this help"
            exit 0
            ;;
        *)
            echo "❌ Unknown option: $arg (try --help)"
            exit 1
            ;;
    esac
done

if [ "$DRY_RUN" -eq 1 ]; then
    echo "🧪 DRY RUN - nothing will be created, moved or deleted."
    echo ""
fi

echo "🚀 Installing dotfiles..."
echo ""

# -----------------------------------------------------------------------------
# Helpers
# -----------------------------------------------------------------------------

# run <cmd...>  -- execute, or just print it in dry-run mode
run() {
    if [ "$DRY_RUN" -eq 1 ]; then
        echo "   [dry-run] $*"
    else
        "$@"
    fi
}

# ask <prompt>  -- y/n question; returns 0 for yes. Defaults to "no" on EOF.
ask() {
    local prompt="$1" reply=""
    read -r -p "$prompt" reply || reply="n"
    echo ""
    [[ "$reply" =~ ^[Yy]$ ]]
}

# unique_path <path>  -- echo <path>, or <path>.N if it is already taken,
# so two runs in the same second can never clobber each other's backup.
unique_path() {
    local base="$1" candidate="$1" i=1
    while [ -e "$candidate" ] || [ -L "$candidate" ]; do
        candidate="${base}.${i}"
        i=$((i + 1))
    done
    printf '%s\n' "$candidate"
}

# verify_link <source> <target>
# Hard guarantee against the old recursive-symlink bug
# (ln -s SRC DEST with DEST an existing dir used to create DEST/$(basename SRC)).
verify_link() {
    local source="$1" target="$2" nested
    [ "$DRY_RUN" -eq 1 ] && return 0

    if [ ! -L "$target" ]; then
        echo "❌ ERROR: $target is not a symlink after linking. Aborting."
        exit 1
    fi
    if [ "$(readlink "$target")" != "$source" ]; then
        echo "❌ ERROR: $target points at $(readlink "$target"), expected $source. Aborting."
        exit 1
    fi
    nested="$source/$(basename "$source")"
    if [ -L "$nested" ]; then
        echo "❌ ERROR: recursive symlink detected at $nested. Aborting."
        exit 1
    fi
}

# create_symlink <source> <target>
# Idempotent and non-destructive:
#   - source missing              -> warn and skip
#   - target already correct link -> nothing to do
#   - target is a wrong link      -> replaced (old target reported)
#   - target is a real file/dir   -> moved to <target>.backup.<timestamp>
# Always uses `ln -sfn` + an explicit unlink, so it can never descend into
# an existing directory or follow a symlinked directory.
create_symlink() {
    local source="$1" target="$2" backup

    if [ ! -e "$source" ]; then
        echo "⚠️  skip: $source does not exist (nothing to link)"
        return 0
    fi

    # Refuse pathological pairs rather than corrupting the repo.
    if [ "$source" = "$target" ]; then
        echo "❌ ERROR: source and target are identical ($source). Aborting."
        exit 1
    fi
    case "$target/" in
        "$source"/*)
            echo "❌ ERROR: target $target lives inside source $source. Aborting."
            exit 1
            ;;
    esac

    # Parent directory of the target must exist.
    if [ ! -d "$(dirname "$target")" ]; then
        echo "📁 mkdir -p $(dirname "$target")"
        run mkdir -p "$(dirname "$target")"
    fi

    if [ -L "$target" ]; then
        local current
        current="$(readlink "$target")"
        if [ "$current" = "$source" ]; then
            echo "✅ $target (already correct, unchanged)"
            return 0
        fi
        echo "🔁 $target (was symlink → $current, repointing)"
        run rm -f "$target"
        run ln -sfn "$source" "$target"
    elif [ -e "$target" ]; then
        backup="$(unique_path "${target}.backup.${TIMESTAMP}")"
        echo "📦 $target (real file/dir — backing up to $(basename "$backup"))"
        run mv "$target" "$backup"
        run ln -sfn "$source" "$target"
    else
        run ln -sfn "$source" "$target"
    fi

    verify_link "$source" "$target"
    echo "🔗 $target → $source"
}

# -----------------------------------------------------------------------------
# Pre-flight checks
# -----------------------------------------------------------------------------
if [ ! -d "$DOTFILES_DIR" ]; then
    echo "❌ Error: $DOTFILES_DIR not found!"
    echo "Please clone the dotfiles repository first."
    exit 1
fi

LATEST_BACKUP="$(ls -t "$HOME"/dotfiles-backup-*.tar.gz 2>/dev/null | head -1 || true)"
if [ -z "$LATEST_BACKUP" ]; then
    echo "⚠️  WARNING: No backup found!"
    if [ "$DRY_RUN" -eq 1 ]; then
        echo "   [dry-run] would offer to run backup.sh"
    elif ask "Do you want to create a backup now? (y/n) "; then
        "$DOTFILES_DIR/scripts/backup.sh"
        LATEST_BACKUP="$(ls -t "$HOME"/dotfiles-backup-*.tar.gz 2>/dev/null | head -1 || true)"
    else
        echo "❌ Aborted. Please run backup.sh first!"
        exit 1
    fi
else
    echo "✅ Found backup: $(basename "$LATEST_BACKUP")"
fi

# -----------------------------------------------------------------------------
# Symlink mapping table  (source relative to $DOTFILES_DIR | target)
# NOTE: ~/.config/gtk-3.0 and ~/.local/share/applications/*.desktop are
#       deliberately NOT managed here.
# -----------------------------------------------------------------------------
SHELL_LINKS=(
    "shell/.zshrc|$HOME/.zshrc"
    "shell/.bashrc|$HOME/.bashrc"
    "shell/.p10k.zsh|$HOME/.p10k.zsh"
)
GIT_LINKS=(
    "git/.gitconfig|$HOME/.gitconfig"
)
CONFIG_LINKS=(
    "config/hypr|$HOME/.config/hypr"
    "config/kitty|$HOME/.config/kitty"
    "config/waybar|$HOME/.config/waybar"
    "config/dunst|$HOME/.config/dunst"
    "config/rofi|$HOME/.config/rofi"
)

link_group() {
    local entry source target
    for entry in "$@"; do
        source="$DOTFILES_DIR/${entry%%|*}"
        target="${entry#*|}"
        create_symlink "$source" "$target"
    done
}

echo ""
echo "📝 Creating symlinks..."
echo ""

echo "🐚 Shell configurations:"
link_group "${SHELL_LINKS[@]}"

echo ""
echo "📂 Git configuration:"
link_group "${GIT_LINKS[@]}"

echo ""
echo "⚙️  Application configurations:"
link_group "${CONFIG_LINKS[@]}"

# -----------------------------------------------------------------------------
# SDDM: root-owned drop-ins + copied theme (requires sudo)
# -----------------------------------------------------------------------------
SDDM_SRC="$DOTFILES_DIR/sddm"
SDDM_DROPIN_SRC="$SDDM_SRC/sddm.conf.d"
SDDM_THEME_SRC_DIR="$SDDM_SRC/themes"

# Theme name is derived from the drop-in, so there is a single source of truth.
SDDM_THEME=""
if [ -f "$SDDM_DROPIN_SRC/00-theme.conf" ]; then
    SDDM_THEME="$(sed -n 's/^[[:space:]]*Current[[:space:]]*=[[:space:]]*//p' \
        "$SDDM_DROPIN_SRC/00-theme.conf" | head -1)"
fi

echo ""
echo "🎨 SDDM (login manager):"

if [ ! -d "$SDDM_DROPIN_SRC" ]; then
    echo "⏭️  $SDDM_DROPIN_SRC not found, skipping SDDM"
else
    # Report (never touch) a stale /etc/sddm.conf: it outranks every drop-in.
    if [ -e "$SDDM_LEGACY_CONF" ] || [ -L "$SDDM_LEGACY_CONF" ]; then
        echo "🚨 WARNING: $SDDM_LEGACY_CONF exists and overrides every drop-in."
        echo "   This script will NOT touch it. Remove it by hand if unwanted:"
        echo "     sudo rm $SDDM_LEGACY_CONF"
    fi
    # Report (never touch) the old symlinked theme: unreadable by sddm + unsafe.
    if [ -L "$SDDM_THEMES_DIR/minimal-dark" ]; then
        echo "🚨 WARNING: $SDDM_THEMES_DIR/minimal-dark is a symlink into \$HOME"
        echo "   (dangling leftover). Remove it by hand:"
        echo "     sudo rm $SDDM_THEMES_DIR/minimal-dark"
    fi

    echo ""
    echo "Planned actions:"
    for f in "$SDDM_DROPIN_SRC"/*.conf; do
        [ -f "$f" ] || continue
        echo "  • sudo install -m 644 -o root -g root $f $SDDM_CONF_D/$(basename "$f")"
    done
    if [ -n "$SDDM_THEME" ] && [ -d "$SDDM_THEME_SRC_DIR/$SDDM_THEME" ]; then
        echo "  • sudo cp -rT $SDDM_THEME_SRC_DIR/$SDDM_THEME $SDDM_THEMES_DIR/$SDDM_THEME"
    else
        echo "  • (no theme to install)"
    fi
    echo "  • $SDDM_LEGACY_CONF will NOT be created, modified or removed."
    echo "  • Nothing under $SDDM_THEMES_DIR will be symlinked."
    echo ""

    if [ "$DRY_RUN" -eq 1 ]; then
        echo "   [dry-run] would ask: Install SDDM config + theme? (requires sudo)"
    elif ask "Install SDDM config + theme? (requires sudo) (y/n) "; then
        run sudo install -d -m 755 -o root -g root "$SDDM_CONF_D"
        for f in "$SDDM_DROPIN_SRC"/*.conf; do
            [ -f "$f" ] || continue
            dest="$SDDM_CONF_D/$(basename "$f")"
            if [ -f "$dest" ] && cmp -s "$f" "$dest"; then
                echo "✅ $dest (already up to date)"
                continue
            fi
            if [ -e "$dest" ]; then
                dest_backup="$(unique_path "${dest}.backup.${TIMESTAMP}")"
                echo "📦 backing up $dest → $dest_backup"
                run sudo cp -a "$dest" "$dest_backup"
            fi
            run sudo install -m 644 -o root -g root "$f" "$dest"
            echo "📄 installed $dest"
        done

        if [ -n "$SDDM_THEME" ] && [ -d "$SDDM_THEME_SRC_DIR/$SDDM_THEME" ]; then
            run sudo mkdir -p "$SDDM_THEMES_DIR"
            theme_dest="$SDDM_THEMES_DIR/$SDDM_THEME"
            if [ -L "$theme_dest" ]; then
                theme_backup="$(unique_path "${theme_dest}.backup.${TIMESTAMP}")"
                echo "📦 $theme_dest is a symlink — moving it aside to $theme_backup"
                run sudo mv "$theme_dest" "$theme_backup"
            fi
            # -T copies INTO the destination directory itself, so a second run
            # can never nest a copy inside the previous one.
            run sudo cp -rT "$SDDM_THEME_SRC_DIR/$SDDM_THEME" "$theme_dest"
            run sudo chown -R root:root "$theme_dest"
            run sudo chmod -R a+rX "$theme_dest"
            echo "🎨 theme installed: $theme_dest"
        else
            echo "⏭️  No SDDM theme found, skipping theme copy"
        fi

        if [ -e "$SDDM_LEGACY_CONF" ] || [ -L "$SDDM_LEGACY_CONF" ]; then
            echo "🚨 Reminder: $SDDM_LEGACY_CONF still exists and overrides the drop-ins."
        fi
        echo "✅ SDDM configured via drop-ins in $SDDM_CONF_D"
        echo "💡 Re-run install.sh after editing sddm/ in dotfiles (copies, not links)."
    else
        echo "⏭️  Skipped SDDM installation"
    fi
fi

# -----------------------------------------------------------------------------
# Post-install sanity sweep: no recursive self-links inside the repo
# -----------------------------------------------------------------------------
echo ""
echo "🔍 Checking for recursive symlinks in $DOTFILES_DIR/config ..."
recursive_found=0
while IFS= read -r link; do
    echo "🚨 Recursive symlink: $link"
    recursive_found=1
done < <(find "$DOTFILES_DIR/config" -mindepth 2 -maxdepth 2 -type l 2>/dev/null \
            -exec bash -c '[ "$(readlink -f "$1")" = "$(dirname "$1")" ]' _ {} \; -print)
if [ "$recursive_found" -eq 0 ]; then
    echo "✅ None found"
else
    echo "💡 Remove them with: rm <path>  (they are links, no data is lost)"
fi

# -----------------------------------------------------------------------------
# Secrets
# -----------------------------------------------------------------------------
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
if [ "$DRY_RUN" -eq 1 ]; then
    echo "🧪 Dry run complete — nothing was changed."
else
    echo "✅ Dotfiles installed successfully!"
fi
echo ""
echo "📋 Next steps:"
echo "1. Reload shell: exec zsh"
echo "2. Test Hyprland: Super+Shift+R (reload config)"
if [ -n "$LATEST_BACKUP" ]; then
    echo "3. If issues occur, restore backup:"
    echo "   tar -xzf $LATEST_BACKUP -C ~"
fi
