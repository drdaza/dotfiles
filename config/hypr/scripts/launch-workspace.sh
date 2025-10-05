#!/bin/bash
# Launch custom workspace programs
# Can be used in autostart.conf or as a zsh alias

# Wait for Hyprland to be ready
sleep 2

# Launch Zed editor
if command -v zeditor &> /dev/null; then
    zeditor &
    echo "[Workspace] Launched: Zed editor"
else
    echo "[Workspace] Warning: Zeditor not found in PATH"
fi

# Launch Kitty terminal
if command -v kitty &> /dev/null; then
    kitty --title "workspace-terminal" &
    echo "[Workspace] Launched: Kitty terminal"
else
    echo "[Workspace] Warning: Kitty not found in PATH"
fi

# Add more applications here as needed
# Example:
# if command -v firefox &> /dev/null; then
#     firefox &
#     echo "[Workspace] Launched: Firefox"
# fi

echo "[Workspace] Launch sequence completed"
