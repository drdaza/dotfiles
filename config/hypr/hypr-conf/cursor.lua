hl.config({
    cursor = {
        -- Hardware cursors re-enabled. This was `true` as an NVIDIA workaround;
        -- with a software cursor the compositor re-composites the damaged region
        -- on every cursor frame instead of letting the display engine move a
        -- hardware plane - a constant cost at 3440x1440, and 3x worse at 180Hz.
        -- The bug it worked around is fixed in the 6xx driver series (now 615.71.09).
        no_hardware_cursors = false,
        hide_on_key_press   = false,
        hide_on_touch       = false,
        inactive_timeout    = 0,
    },
})
