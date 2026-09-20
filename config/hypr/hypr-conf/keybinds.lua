local home         = os.getenv("HOME")
local terminal     = "kitty"
local menu         = "rofi -show drun"
local browser      = "brave"
local editor       = "zeditor"                 -- was: cursor AppImage (removed 2026-09-20)
local devworkspace = home .. "/.config/hypr/scripts/launchWorkspaces/launch-workspace.sh"
local mainMod      = "SUPER"

-- Application launchers & window management
hl.bind(mainMod .. " + T", hl.dsp.exec_cmd(terminal))
hl.bind(mainMod .. " + Q", hl.dsp.window.close())
hl.bind(mainMod .. " + L", hl.dsp.exec_cmd("loginctl lock-session"), { description = "Lock session" })
hl.bind(mainMod .. " + V", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mainMod .. " + M", hl.dsp.exec_cmd(menu))
hl.bind(mainMod .. " + P", hl.dsp.window.pseudo())
hl.bind(mainMod .. " + B", hl.dsp.exec_cmd(browser))
hl.bind(mainMod .. " + F", hl.dsp.exec_cmd("kitty -e ranger"))
hl.bind(mainMod .. " + X", hl.dsp.exec_cmd(editor), { description = "Zed editor" })
hl.bind(mainMod .. " + D", hl.dsp.exec_cmd("GDK_BACKEND=x11 dbeaver"))
hl.bind(mainMod .. " + W", hl.dsp.exec_cmd(devworkspace))
hl.bind(mainMod .. " + SHIFT + E", hl.dsp.exit(), { description = "Exit Hyprland" })

-- Move focus
hl.bind(mainMod .. " + left",  hl.dsp.focus({ direction = "left"  }))
hl.bind(mainMod .. " + right", hl.dsp.focus({ direction = "right" }))
hl.bind(mainMod .. " + up",    hl.dsp.focus({ direction = "up"    }))
hl.bind(mainMod .. " + down",  hl.dsp.focus({ direction = "down"  }))

-- Switch workspaces and move windows (1-10)
for i = 1, 10 do
    local key = i % 10
    hl.bind(mainMod .. " + " .. key,         hl.dsp.focus({ workspace = i }))
    hl.bind(mainMod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }))
end

-- Special workspace (scratchpad)
hl.bind(mainMod .. " + S",         hl.dsp.workspace.toggle_special("magic"))
hl.bind(mainMod .. " + SHIFT + S", hl.dsp.window.move({ workspace = "special:magic" }))

-- Scroll through workspaces
hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mainMod .. " + mouse_up",   hl.dsp.focus({ workspace = "e-1" }))

-- Move/resize windows with mouse
hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(),   { mouse = true })
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- Multimedia keys (locked + repeating)
-- NOTE: XF86MonBrightness* binds removed - brightnessctl has no backlight device on a
-- DP-connected desktop. Use ddcutil if you want monitor brightness control.
hl.bind("XF86AudioRaiseVolume",   hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%+"),   { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume",   hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),   { locked = true, repeating = true })
hl.bind("XF86AudioMute",          hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),  { locked = true, repeating = true })
hl.bind("XF86AudioMicMute",       hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"),{ locked = true, repeating = true })

-- Media player (locked)
hl.bind("XF86AudioNext",  hl.dsp.exec_cmd("playerctl next"),        { locked = true })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"),  { locked = true })
hl.bind("XF86AudioPlay",  hl.dsp.exec_cmd("playerctl play-pause"),  { locked = true })
hl.bind("XF86AudioPrev",  hl.dsp.exec_cmd("playerctl previous"),    { locked = true })

-- ─────────────────────────────────────────────────────────────────────────────
-- Fullscreen / maximize
-- ─────────────────────────────────────────────────────────────────────────────
hl.bind(mainMod .. " + RETURN",         hl.dsp.window.fullscreen({ action = "toggle", mode = "fullscreen" }), { description = "Toggle fullscreen" })
hl.bind(mainMod .. " + SHIFT + RETURN", hl.dsp.window.fullscreen({ action = "toggle", mode = "maximized" }),  { description = "Toggle maximize" })

-- ─────────────────────────────────────────────────────────────────────────────
-- Rearrange windows within the layout (focus was already bound to SUPER+arrows)
-- ─────────────────────────────────────────────────────────────────────────────
hl.bind(mainMod .. " + SHIFT + left",  hl.dsp.window.swap({ direction = "left"  }), { description = "Swap window left"  })
hl.bind(mainMod .. " + SHIFT + right", hl.dsp.window.swap({ direction = "right" }), { description = "Swap window right" })
hl.bind(mainMod .. " + SHIFT + up",    hl.dsp.window.swap({ direction = "up"    }), { description = "Swap window up"    })
hl.bind(mainMod .. " + SHIFT + down",  hl.dsp.window.swap({ direction = "down"  }), { description = "Swap window down"  })

hl.bind(mainMod .. " + J", hl.dsp.layout("togglesplit"), { description = "Toggle split direction" })
hl.bind(mainMod .. " + C", hl.dsp.window.center(),       { description = "Center floating window" })
hl.bind(mainMod .. " + A", hl.dsp.window.pin(),          { description = "Pin window to all workspaces" })

-- ─────────────────────────────────────────────────────────────────────────────
-- Keyboard resize (modal layer) - ESC or RETURN exits
-- ─────────────────────────────────────────────────────────────────────────────
hl.define_submap("resize", function()
    hl.bind("right",  hl.dsp.window.resize({ x =  40, y =   0, relative = true }), { repeating = true })
    hl.bind("left",   hl.dsp.window.resize({ x = -40, y =   0, relative = true }), { repeating = true })
    hl.bind("down",   hl.dsp.window.resize({ x =   0, y =  40, relative = true }), { repeating = true })
    hl.bind("up",     hl.dsp.window.resize({ x =   0, y = -40, relative = true }), { repeating = true })
    hl.bind("escape", hl.dsp.submap("reset"))
    hl.bind("return", hl.dsp.submap("reset"))
end)
hl.bind(mainMod .. " + R", hl.dsp.submap("resize"), { description = "Resize mode" })

-- ─────────────────────────────────────────────────────────────────────────────
-- Tabbed groups - useful for stacking reference windows on an ultrawide
-- ─────────────────────────────────────────────────────────────────────────────
hl.bind(mainMod .. " + G",            hl.dsp.group.toggle(), { description = "Toggle group/tab" })
hl.bind(mainMod .. " + bracketright", hl.dsp.group.next(),   { description = "Next tab in group" })
hl.bind(mainMod .. " + bracketleft",  hl.dsp.group.prev(),   { description = "Previous tab in group" })

-- ─────────────────────────────────────────────────────────────────────────────
-- Workspace navigation. `r+1`/`r-1` are monitor-relative and stay correct if a
-- second display is attached; `e+1`/`e-1` (used by the scroll binds) walk all
-- workspaces globally.
-- ─────────────────────────────────────────────────────────────────────────────
hl.bind(mainMod .. " + GRAVE",        hl.dsp.focus({ workspace = "previous" }), { description = "Previous workspace" })
hl.bind(mainMod .. " + CTRL + right", hl.dsp.focus({ workspace = "r+1" }),      { description = "Next workspace" })
hl.bind(mainMod .. " + CTRL + left",  hl.dsp.focus({ workspace = "r-1" }),      { description = "Prev workspace" })
hl.bind(mainMod .. " + CTRL + down",  hl.dsp.focus({ workspace = "empty" }),    { description = "First empty workspace" })
hl.bind(mainMod .. " + TAB",          hl.dsp.focus({ last = true }),            { description = "Focus last window" })

-- ─────────────────────────────────────────────────────────────────────────────
-- Screenshots (grim + slurp + wl-copy were installed but never bound)
-- ─────────────────────────────────────────────────────────────────────────────
hl.bind("Print",                hl.dsp.exec_cmd("grim -g \"$(slurp)\" - | wl-copy"),                                    { description = "Region screenshot to clipboard" })
hl.bind("SHIFT + Print",        hl.dsp.exec_cmd("grim - | wl-copy"),                                                    { description = "Full screenshot to clipboard" })
hl.bind(mainMod .. " + Print",  hl.dsp.exec_cmd("mkdir -p ~/Pictures && grim -g \"$(slurp)\" ~/Pictures/$(date +%Y-%m-%d_%H-%M-%S).png"), { description = "Region screenshot to file" })
