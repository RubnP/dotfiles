--!nonstrict
-- Picks the event to show in the bar and publishes it as a small table in shared state,
-- so bar widgets never copy the whole calendar (which can hold thousands of events).

local HORIZON_MS = 12 * 3600 * 1000 -- only events starting within the next 12 hours
local SOON_MS = 15 * 60 * 1000 -- an event starting this soon wins over one already running

local last = nil

local function publish(value)
	local key = value.ready
			and (value.title or "") .. "|" .. tostring(value.startMs) .. "|" .. tostring(value.endMs) .. "|" .. (value.url or "")
		or "not-ready"
	if key ~= last then
		last = key
		noctalia.state.set("next", value)
	end
end

function update()
	local events = noctalia.calendarEvents()
	if events == nil then
		publish({ ready = false })
		return
	end

	local now = noctalia.nowMs()
	local limit = now + HORIZON_MS
	local current, upcoming

	for i = 1, #events do
		local e = events[i]
		if not e.allDay and e.endMs > now and e.startMs < limit then
			if e.startMs <= now then
				if not current or e.startMs > current.startMs then
					current = e
				end
			elseif not upcoming or e.startMs < upcoming.startMs then
				upcoming = e
			end
		end
	end

	local pick = current
	if upcoming and (not current or upcoming.startMs - now <= SOON_MS) then
		pick = upcoming
	end

	if not pick then
		publish({ ready = true })
		return
	end

	publish({
		ready = true,
		title = pick.title,
		calendarName = pick.calendarName,
		url = pick.url or "",
		startMs = pick.startMs,
		endMs = pick.endMs,
	})
end

noctalia.setUpdateInterval(30000)
update()
