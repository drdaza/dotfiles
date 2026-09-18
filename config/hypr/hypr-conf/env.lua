hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")
hl.env("XDG_CURRENT_DESKTOP", "Hyprland")
hl.env("XDG_SESSION_TYPE", "wayland")
hl.env("XDG_SESSION_DESKTOP", "Hyprland")
hl.env("MOZ_ENABLE_WAYLAND", "1")

-- Wayland backends for toolkits that still default to X11/XWayland.
-- Without these, Electron apps (VS Code, Cursor, Insomnia) render through
-- XWayland: blurry at native resolution, an extra copy per frame, no direct
-- scanout. The `,x11` / `;xcb` fallbacks are deliberate - a hard
-- GDK_BACKEND=wayland breaks X11-only GTK apps.
hl.env("ELECTRON_OZONE_PLATFORM_HINT", "auto")
hl.env("QT_QPA_PLATFORM", "wayland;xcb")
hl.env("QT_WAYLAND_DISABLE_WINDOWDECORATION", "1")
hl.env("GDK_BACKEND", "wayland,x11")

-- VA-API hardware video decode on NVIDIA. Requires the `libva-nvidia-driver`
-- package; NVD_BACKEND=direct is required for it to work outside a GLX context
-- (i.e. on Wayland).
hl.env("LIBVA_DRIVER_NAME", "nvidia")
hl.env("NVD_BACKEND", "direct")
