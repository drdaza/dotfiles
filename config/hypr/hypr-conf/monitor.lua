-- ASUS VG34VQ3B (ultrawide 21:9). The EDID-preferred mode on this panel is only
-- 60Hz, so `mode = "preferred"` silently ran the display at a third of its
-- capability. The mode is named explicitly here.
hl.monitor({
    output   = "desc:ASUSTek COMPUTER INC VG34VQ3B",
    mode     = "3440x1440@179.98",
    position = "0x0",
    scale    = 1,
})

-- Fallback for any other output that may be attached later.
hl.monitor({
    output   = "",
    mode     = "preferred",
    position = "auto",
    scale    = "auto",
})
