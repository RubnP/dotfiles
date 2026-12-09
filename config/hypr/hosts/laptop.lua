-- Laptop: ThinkPad E14.

hl.monitor({
	output = "eDP-1",
	mode = "preferred",
	position = "0x0",
	scale = 1, -- try 1.25 if text feels too small
})

-- External monitors: highest resolution, to the right of the laptop screen
hl.monitor({
	output = "",
	mode = "preferred",
	position = "auto-right",
	scale = "auto",
})

hl.config({
	input = {
		touchpad = {
			natural_scroll = true,
			tap_to_click = true,
			disable_while_typing = true,
			clickfinger_behavior = true, -- two-finger click = right click
		},
	},
})

-- Three-finger horizontal swipe switches workspace
hl.gesture({
	fingers = 3,
	direction = "horizontal",
	action = "workspace",
})
