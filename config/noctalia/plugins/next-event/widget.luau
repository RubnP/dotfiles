--!nonstrict
-- Bar widget: "Title · en 20 min". Reads the single event published by service.luau.
-- Left click is bound in the bar config (calendar tab); right click opens the meeting link.

local TITLE_CHARS = 32
local SOON_MS = 10 * 60 * 1000

local function shorten(text, count)
	text = (text or ""):gsub("%c", " ")
	local ok, len = pcall(utf8.len, text)
	if not ok or not len or len <= count then
		return text
	end
	return text:sub(1, utf8.offset(text, count) - 1) .. "…"
end

local function duration(ms)
	local minutes = math.max(1, math.ceil(ms / 60000))
	if minutes < 60 then
		return minutes .. " min"
	end
	local h, m = math.floor(minutes / 60), minutes % 60
	return m > 0 and (h .. " h " .. m .. " min") or (h .. " h")
end

local function clock(ms)
	return noctalia.formatTime(noctalia.timeFormat(), math.floor(ms / 1000))
end

function update()
	local n = noctalia.state.get("next")

	if not n or not n.ready then
		barWidget.setVisible(true)
		barWidget.setGlyph("calendar-event")
		barWidget.setText("")
		barWidget.setTooltip("Calendario sin sincronizar")
		return
	end

	local now = noctalia.nowMs()
	if not n.title or n.endMs <= now then
		barWidget.setVisible(false)
		return
	end

	local title = n.title ~= "" and n.title or "Evento sin título"
	local when
	if n.startMs <= now then
		when = "ahora · quedan " .. duration(n.endMs - now)
	else
		when = "en " .. duration(n.startMs - now)
	end

	barWidget.setVisible(true)
	barWidget.setGlyph(n.url ~= "" and "video" or "calendar-event")
	barWidget.setText(shorten(title, TITLE_CHARS) .. " · " .. when)

	local soon = n.startMs - now <= SOON_MS
	barWidget.setColor(soon and "primary" or "on_surface")
	barWidget.setGlyphColor(soon and "primary" or "on_surface")

	barWidget.setTooltip({
		title,
		clock(n.startMs) .. "–" .. clock(n.endMs) .. " · " .. (n.calendarName or ""),
		n.url ~= "" and "Clic: calendario · Clic derecho: unirse" or "Clic: calendario",
	})
end

function onRightClick()
	local n = noctalia.state.get("next")
	if n and n.url and n.url ~= "" then
		noctalia.runAsync({ "xdg-open", n.url })
	end
end

noctalia.state.watch("next", function()
	update()
end)

noctalia.setUpdateInterval(20000)
