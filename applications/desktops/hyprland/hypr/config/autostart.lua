-- Auto-start config
-- if you dont use UWSM add your auto start programs here, otherwise use XDG autostart https://wiki.archlinux.org/title/XDG_Autostart

hl.on("hyprland.start", function ()
    hl.exec_cmd("noctalia")
    -- hl.exec_cmd("pipewire") -- Not necessary on RakuOS
    hl.exec_cmd("xhost +SI:localuser:root")
    hl.exec_cmd("uwsm app -- steam --silent")
    -- hl.exec_cmd("octoxbps-notifier")
    hl.exec_cmd("uwsm app -- /var/home/mshalom/bin/nym-vpn") -- This will need a different pathing command on Raku
end)
