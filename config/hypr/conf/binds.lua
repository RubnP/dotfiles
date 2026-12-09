-- https://wiki.hypr.land/Configuring/Basics/Binds/
-- List every active bind with: hyprctl binds

local mod = "SUPER"
local P = Programs

local function bind(keys, dispatcher, opts)
	hl.bind(keys, dispatcher, opts)
end

-- Apps / shell ---------------------------------------------------------------
bind(mod .. " + Return", hl.dsp.exec_cmd(P.terminal))
bind(mod .. " + E", hl.dsp.exec_cmd(P.fileManager))
bind(mod .. " + Space", hl.dsp.exec_cmd(P.menu))
bind(mod .. " + ALT + Space", hl.dsp.exec_cmd(P.settings))
bind(mod .. " + SHIFT + V", hl.dsp.exec_cmd(P.clipboard))
bind(mod .. " + SHIFT + W", hl.dsp.exec_cmd(P.wallpaper))
bind(mod .. " + L", hl.dsp.exec_cmd(P.lock))
bind("XF86PowerOff", hl.dsp.exec_cmd(P.session))
bind(mod .. " + Escape", hl.dsp.exec_cmd(P.session))
bind(
	mod .. " + M",
	hl.dsp.exec_cmd("command -v hyprshutdown >/dev/null 2>&1 && hyprshutdown || hyprctl dispatch 'hl.dsp.exit()'")
)

-- Screenshots (Noctalia)
bind("Print", hl.dsp.exec_cmd("noctalia msg screenshot-region"))
bind("SHIFT + Print", hl.dsp.exec_cmd("noctalia msg screenshot-fullscreen"))
bind(mod .. " + SHIFT + P", hl.dsp.exec_cmd("noctalia msg screenshot-region"))

-- Windows --------------------------------------------------------------------
bind(mod .. " + W", hl.dsp.window.close())
bind(mod .. " + Q", hl.dsp.window.close())
bind(mod .. " + V", hl.dsp.window.float({ action = "toggle" }))
bind(mod .. " + F", hl.dsp.window.fullscreen({ mode = "fullscreen", action = "toggle" }))
bind(mod .. " + SHIFT + F", hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle" }))
bind(mod .. " + P", hl.dsp.window.pseudo())
bind(mod .. " + J", hl.dsp.layout("togglesplit")) -- dwindle only

-- Keyboard layout (us <-> es)
bind(mod .. " + Z", hl.dsp.exec_cmd("hyprctl switchxkblayout current next"))

-- Focus with Super + arrows, move window with Super + Shift + arrows
for _, dir in ipairs({ "left", "right", "up", "down" }) do
	bind(mod .. " + " .. dir, hl.dsp.focus({ direction = dir }))
	bind(mod .. " + SHIFT + " .. dir, hl.dsp.window.move({ direction = dir }))
end

-- Workspaces -----------------------------------------------------------------
-- Super + [0-9] go to workspace, Super + Shift + [0-9] move window there
for i = 1, 10 do
	local key = i % 10 -- 10 -> key 0
	bind(mod .. " + " .. key, hl.dsp.focus({ workspace = i }))
	bind(mod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }))
end

-- Scratchpad
bind(mod .. " + S", hl.dsp.workspace.toggle_special("magic"))
bind(mod .. " + SHIFT + S", hl.dsp.window.move({ workspace = "special:magic" }))

-- Scroll through existing workspaces
bind(mod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
bind(mod .. " + mouse_up", hl.dsp.focus({ workspace = "e-1" }))

-- Move / resize with Super + LMB / RMB
bind(mod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true })
bind(mod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- Media keys -----------------------------------------------------------------
local media = { locked = true, repeating = true }
bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), media)
bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"), media)
bind("XF86AudioMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"), media)
bind("XF86AudioMicMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"), media)
bind("XF86MonBrightnessUp", hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%+"), media)
bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%-"), media)

bind("XF86AudioNext", hl.dsp.exec_cmd("playerctl next"), { locked = true })
bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
bind("XF86AudioPlay", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
bind("XF86AudioPrev", hl.dsp.exec_cmd("playerctl previous"), { locked = true })
