local files = {}
local now = 100
local window = { address = "0xabc", mapped = true, focus_history_id = 2, class = "terminal" }
local environment = setmetatable({
	io = { open = function(path)
		local content = files[path]
		if not content then return end
		local lines = {}
		for line in content:gmatch("[^\n]+") do table.insert(lines, line) end
		return {
			read = function(_, mode) return mode == "*a" and content or table.remove(lines, 1) end,
			lines = function()
				local i = 0
				return function() i = i + 1; return lines[i] end
			end,
			close = function() end,
		}
	end },
	os = { time = function() return now end },
	hl = { get_window = function(selector)
		if selector == "address:0xabc" then return window end
	end },
}, { __index = _G })
local module = assert(loadfile("hypr/session-switcher.lua", "t", environment))()
local function stat(pid, start)
	return pid .. " (odd (process) name) S 1" .. string.rep(" 0", 17) .. " " .. start .. " 0"
end
files["/proc/12/stat"] = stat("12", "123")
files["/proc/13/stat"] = stat("13", "124")
files.snapshot = "100\n12\t123\t0xabc\t%3Cimg%3E%20%E6%97%A5%09%0A%25\tbusy\n"
local rows = module.read_entries("snapshot")
assert(#rows == 1 and rows[1].address == "12:123" and rows[1].target == window)
assert(rows[1].title == "<img> 日\t\n%" and rows[1].session_state == "busy")
files.snapshot = files.snapshot .. "13\t124\t0xabc\tsecond\tattention\n"
rows = module.read_entries("snapshot")
assert(#rows == 2 and rows[2].address == "13:124", "shared clients lost process identity")
files["/proc/12/stat"] = stat("12", "999")
assert(#module.read_entries("snapshot") == 1, "PID reuse accepted stale process")
files["/proc/13/stat"] = nil
assert(#module.read_entries("snapshot") == 0, "dead process remained eligible")
files["/proc/12/stat"] = stat("12", "123")
window.mapped = false
assert(#module.read_entries("snapshot") == 0, "unmapped client remained eligible")
window.mapped = true
now = 106
assert(#module.read_entries("snapshot") == 0, "stale scanner snapshot remained eligible")
now = 100
files.snapshot = "100\n12\t123\t0xabc\tvalid\tidle\n12\t123\tbad selector\tbad\tbusy\n12\t123\t0xabc\tbad\tunknown\nnot a record\n"
assert(#module.read_entries("snapshot") == 1, "malformed record broke valid entries")
assert(#module.read_entries("missing") == 0)
print("Session snapshot decoding validates freshness, process identity, client eligibility and data-only titles")
