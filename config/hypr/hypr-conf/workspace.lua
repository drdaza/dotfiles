-- Persistent workspaces, pinned to the physical output.
-- Without an explicit monitor, attaching a second display moves all of these
-- (and the `default` flag) onto whichever head enumerates first.
hl.workspace_rule({ workspace = "1", persistent = true, default = true, monitor = "desc:ASUSTek COMPUTER INC VG34VQ3B" })
hl.workspace_rule({ workspace = "2", persistent = true,                 monitor = "desc:ASUSTek COMPUTER INC VG34VQ3B" })
hl.workspace_rule({ workspace = "3", persistent = true,                 monitor = "desc:ASUSTek COMPUTER INC VG34VQ3B" })
