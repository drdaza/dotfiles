local home = os.getenv("HOME")

hl.on("hyprland.start", function()
    hl.exec_cmd("waybar")
    hl.exec_cmd("hyprpaper")
    hl.exec_cmd(home .. "/.config/hypr/scripts/connect_bluetooth.sh")
    -- Polkit agent: without this, GUI privilege prompts fail silently
    hl.exec_cmd("/usr/lib/polkit-kde-authentication-agent-1")
    -- Idle daemon: drives lock / DPMS / suspend per hypridle.conf
    hl.exec_cmd("hypridle")
    -- hl.exec_cmd(home .. "/.config/hypr/scripts/launch-obsidian.sh")
end)
