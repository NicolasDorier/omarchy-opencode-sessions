local M = {}

-- Read the scanner's data-only snapshot. Never evaluate runtime session text.
function M.read_entries(path)
	local file = io.open(path, "r")
	if not file then return {} end
	local timestamp = tonumber(file:read("*l"))
	local records = {}
	if timestamp and math.abs(os.time() - timestamp) <= 5 then
		for line in file:lines() do
			local fields = {}
			for field in (line .. "\t"):gmatch("(.-)\t") do
				table.insert(fields, (field:gsub("%%(%x%x)", function(byte)
					return string.char(tonumber(byte, 16))
				end)))
			end
			local pid, start, address, title, state = table.unpack(fields)
			if #fields == 5 and pid:match("^%d+$") and start:match("^%d+$")
				and address:match("^0x%x+$") and (state == "idle" or state == "busy" or state == "attention") then
				-- Revalidate process identity between scanner ticks, including PID reuse.
				local stat = io.open("/proc/" .. pid .. "/stat", "r")
				local content = stat and stat:read("*a")
				if stat then stat:close() end
				local rest = content and content:match("^.*%) (.*)")
				local values = {}
				for value in (rest or ""):gmatch("%S+") do table.insert(values, value) end
				local window = values[20] == start and hl.get_window("address:" .. address)
				if window and window.mapped then
					table.insert(records, {
						address = pid .. ":" .. start,
						target = window,
						mapped = true,
						focus_history_id = math.max(0, window.focus_history_id),
						title = title,
						class = window.class,
						workspace = window.workspace,
						monitor = window.monitor,
						session_state = state,
					})
				end
			end
		end
	end
	file:close()
	return records
end

function M.setup(controller, options)
	options = options or {}
	local runtime = os.getenv("XDG_RUNTIME_DIR") or "/tmp"
	controller.setup({
		prepare_focus = options.prepare_focus,
		backward_fallback = options.backward_fallback,
		modifier = "SUPER",
		cycle_key = "A",
		modifier_codes = { 133, 134 },
		shortcut_letters = "QWERTSDFZXCV",
		shortcut_keycodes = { 24, 25, 26, 27, 28, 39, 40, 41, 52, 53, 54, 55 },
		description = "Cycle OpenCode sessions by recent use",
		external_starts_recent = true,
		state_path = runtime .. "/omarchy-opencode-switcher.json",
		get_windows = function()
			return M.read_entries(runtime .. "/omarchy-opencode-switcher-sessions")
		end,
	})
end

return M
