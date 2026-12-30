-- everything miseShell needs from hyprland, see the readme

hl.on("hyprland.start", function()
  hl.exec_cmd("awww-daemon") -- the wallpaper
  hl.exec_cmd("hyprsunset") -- night light
  hl.exec_cmd("quickshell")
end)

local function shell(keys, command)
  hl.bind(keys, hl.dsp.exec_cmd("quickshell ipc call " .. command))
end

shell("SUPER + A", "launcher toggle")
shell("SUPER + V", "clipboard toggle")
shell("SUPER + SHIFT + E", "emojis toggle")
shell("SUPER + W", "wallpapers toggle")
shell("SUPER + TAB", "workspaces toggle")
shell("SUPER + SHIFT + N", "notifications toggle")
shell("SUPER + SHIFT + W", "quickSettings wifi")
shell("SUPER + SHIFT + B", "quickSettings bluetooth")
shell("SUPER + SHIFT + X", "screenshot toggle")
shell("SUPER + SHIFT + R", "screenshot record")
shell("SUPER + N", "nightLight toggle")
shell("SUPER + F12", "keepAwake toggle")
shell("SUPER + L", "lock lock")
shell("SUPER + ESCAPE", "power toggle")

-- the shell shows a popup when these change something
local function key(name, command)
  hl.bind(name, hl.dsp.exec_cmd(command), { locked = true, repeating = true })
end

key("XF86AudioMute", "wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle")
key("XF86AudioRaiseVolume", "wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+")
key("XF86AudioLowerVolume", "wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%-")
key("XF86MonBrightnessUp", "brightnessctl -q -n1 set 10%+")
key("XF86MonBrightnessDown", "brightnessctl -q -n1 set 10%-")
