hl.config({
    dwindle = {
        preserve_split = true,
    },

    master = {
        new_status           = "slave",
        mfact                = 0.5,
        special_scale_factor = 0.8,
    },

    misc = {
        force_default_wallpaper = 0,
        disable_hyprland_logo   = true,
        -- If hyprlock crashes, the session stays locked (red "lockdead" screen).
        -- This lets a fresh hyprlock re-acquire the lock, e.g. from a TTY:
        --   hyprctl --instance 0 dispatch 'hl.dsp.exec_cmd("hyprlock")'
        allow_session_lock_restore = true,
        -- Safety: without these, once DPMS turns the screen off nothing can wake
        -- it except another dpms command - which you cannot see to type.
        key_press_enables_dpms   = true,
        mouse_move_enables_dpms  = true,
    },
})
