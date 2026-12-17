hl.config({
    general = {
        gaps_in     = 5,
        gaps_out    = 10,
        -- 1px at 27% alpha made the focused window essentially unreadable on a
        -- 3440px-wide panel. 2px at full alpha is the minimum that reads at a glance.
        border_size = 3,

        col = {
            active_border   = { colors = { "rgba(89b4faff)", "rgba(b4befeff)" }, angle = 45 },  -- Mocha blue -> lavender
            inactive_border = "rgba(45475aff)",                                               -- Mocha surface1
        },

        resize_on_border = true,
        allow_tearing    = false,
        layout           = "dwindle",
    },
})

-- Adaptive-Sync. The VG34VQ3B is a VRR panel; this was never enabled.
-- 1 = always on, 2 = fullscreen apps only. Always-on made this VA panel
-- flicker on the desktop (refresh swings while typing), so games only.
hl.config({
    misc = {
        vrr = 2,
    },
})

-- Direct scanout: fullscreen content goes straight to the display engine
-- instead of through the compositor's blit. Was blocked by "USER" (off by config).
hl.config({
    render = {
        direct_scanout = 1,
    },
})
