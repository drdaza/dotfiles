-- Window-to-workspace assignments
hl.window_rule({ match = { class = "kitty"         }, workspace = "1" })
hl.window_rule({ match = { class = "obsidian" },       workspace = "2" })
hl.window_rule({ match = { class = "brave-browser" },  workspace = "3" })

-- Suppress maximize requests from all apps
hl.window_rule({
    name  = "suppress-maximize-events",
    match = { class = ".*" },
    suppress_event = "maximize",
})

-- Fix XWayland dragging issues
hl.window_rule({
    name  = "fix-xwayland-drag",
    match = {
        class      = "^$",
        title      = "^$",
        xwayland   = true,
        float      = true,
        fullscreen = false,
        pin        = false,
    },
    no_focus = true,
})
