-- Desktop: two monitors.
--   left : BenQ GL2580 (1080p 60 Hz)            -> main, workspaces 1-5
--   right: LG UltraGear (1080p 180 Hz)          -> workspaces 6-10
-- Monitors are matched by description prefix, so it does not matter which port they use.

local benq = "desc:BNQ BenQ GL2580"
local lg = "desc:LG Electronics LG ULTRAGEAR"

hl.monitor({
	output = benq,
	mode = "1920x1080@60.00",
	position = "0x0",
	scale = 1,
})

hl.monitor({
	output = lg,
	mode = "1920x1080@179.96",
	position = "1920x0",
	scale = 1,
})

-- Anything else that gets plugged in goes to the right
hl.monitor({
	output = "",
	mode = "preferred",
	position = "auto-right",
	scale = "auto",
})

for i = 1, 5 do
	hl.workspace_rule({ workspace = tostring(i), monitor = benq, default = (i == 1), persistent = (i == 1) })
end
for i = 6, 10 do
	hl.workspace_rule({ workspace = tostring(i), monitor = lg, default = (i == 6), persistent = (i == 6) })
end
