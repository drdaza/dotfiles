#!/bin/bash
# Launch custom workspace programs with last working directory cache
# Can be used in autostart.conf or as a zsh alias

SCRIPT_DIR="$(dirname "$(readlink -f "$0")")"
CACHE_DIR="$SCRIPT_DIR/cache"
KITTY_CACHE="$CACHE_DIR/kitty_last_dir"

# Create cache directory if it doesn't exist
mkdir -p "$CACHE_DIR"

# Launch Zed editor (only if not already running)
if command -v zeditor &> /dev/null; then
    if ! pgrep -x "zed-editor" > /dev/null; then
        zeditor &
        echo "[Workspace] Launched: Zed editor"
    else
        echo "[Workspace] Zed editor already running"
    fi
else
    echo "[Workspace] Warning: Zeditor not found in PATH"
fi

# Launch Kitty terminal (only if not already running)
if command -v kitty &> /dev/null; then
    if ! pgrep -x "kitty" > /dev/null; then
        if [ -f "$KITTY_CACHE" ] && [ -d "$(cat "$KITTY_CACHE")" ]; then
            KITTY_DIR=$(cat "$KITTY_CACHE")
            kitty --title "workspace-terminal" --directory "$KITTY_DIR" &
            echo "[Workspace] Launched: Kitty terminal at $KITTY_DIR"
        else
            kitty --title "workspace-terminal" &
            echo "$HOME" > "$KITTY_CACHE"
            echo "[Workspace] Launched: Kitty terminal at $HOME (default)"
        fi
    else
        echo "[Workspace] Kitty already running"
    fi
else
    echo "[Workspace] Warning: Kitty not found in PATH"
fi

echo "[Workspace] Launch sequence completed"
