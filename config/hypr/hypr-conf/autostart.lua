local home = os.getenv("HOME")

hl.on("hyprland.start", function()
    hl.exec_cmd("waybar")
    hl.exec_cmd("hyprpaper")
    hl.exec_cmd(home .. "/.config/hypr/scripts/connect_bluetooth.sh")
    -- Polkit agent: without this, GUI privilege prompts fail silently
    hl.exec_cmd("/usr/lib/polkit-kde-authentication-agent-1")
    -- Idle daemon: drives lock / DPMS / suspend per hypridle.conf
    hl.exec_cmd("hypridle")
    -- xdg-desktop-portal-hyprland starts before Hyprland publishes WAYLAND_DISPLAY,
    -- fails 6x ("Couldn't connect to a wayland compositor") and stays dead for the
    -- session - which silently breaks screen sharing and file-picker dialogs.
    -- Publish the env to the systemd/D-Bus user session, then (re)start it.
    hl.exec_cmd("dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP HYPRLAND_INSTANCE_SIGNATURE")
    hl.exec_cmd("sh -c 'systemctl --user reset-failed xdg-desktop-portal-hyprland; systemctl --user restart xdg-desktop-portal-hyprland'")
    -- hl.exec_cmd(home .. "/.config/hypr/scripts/launch-obsidian.sh")
end)
