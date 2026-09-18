hl.config({
    general = {
        gaps_in     = 5,
        gaps_out    = 20,
        -- 1px at 27% alpha made the focused window essentially unreadable on a
        -- 3440px-wide panel. 2px at full alpha is the minimum that reads at a glance.
        border_size = 2,

        col = {
            active_border   = { colors = { "rgba(455885ee)", "rgba(eeeeeeee)" }, angle = 45 },
            inactive_border = "rgba(595959aa)",
        },

        resize_on_border = true,
        allow_tearing    = false,
        layout           = "dwindle",
    },
})

-- Adaptive-Sync. The VG34VQ3B is a VRR panel; this was never enabled.
-- 1 = always on, 2 = fullscreen apps only.
hl.config({
    misc = {
        vrr = 1,
    },
})

-- Direct scanout: fullscreen content goes straight to the display engine
-- instead of through the compositor's blit. Was blocked by "USER" (off by config).
hl.config({
    render = {
        direct_scanout = 1,
    },
})
