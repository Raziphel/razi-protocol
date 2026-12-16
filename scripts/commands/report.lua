-- Writes the details needed to diagnose a bug in the current game.
local M = {}
local journal_data = require("scripts.journal.data")
local chapter_timing = require("scripts.journal.chapter_timing")
local command_output = require("scripts.commands.output")

---@param values table?
local function sorted_keys(values)
	local keys = {}
	for key in pairs(values or {}) do
		keys[#keys + 1] = key
	end
	table.sort(keys)
	return keys
end

---@param value any
---@param default_value any
local function setting_values_equal(value, default_value)
	if type(value) == "table" and type(default_value) == "table" then
		return serpent.line(value, { compact = true, sortkeys = true })
			== serpent.line(default_value, { compact = true, sortkeys = true })
	end
	return value == default_value
end

---@param value any
local function format_setting_value(value)
	if type(value) == "table" then
		return serpent.line(value, { compact = true, sortkeys = true })
	end
	return tostring(value)
end

local function changed_settings()
	local rows = {}
	local mod_settings = prototypes.mod_setting or {}
	for _, name in ipairs(sorted_keys(mod_settings)) do
		local prototype = mod_settings[name]
		local values
		if prototype.setting_type == "startup" then
			values = settings.startup
		elseif prototype.setting_type == "runtime-global" then
			values = settings.global
		end
		local current = values and values[name]
		if current and not setting_values_equal(current.value, prototype.default_value) then
			rows[#rows + 1] = {
				mod = prototype.mod,
				name = name,
				value = format_setting_value(current.value),
			}
		end
	end
	table.sort(rows, function(a, b)
		if a.mod == b.mod then
			return a.name < b.name
		end
		return a.mod < b.mod
	end)
	return rows
end

---@param force LuaForce?
local function report_text(force)
	local active_mods = script.active_mods or {}
	local mod_names = sorted_keys(active_mods)
	local lines = {
		"razi-protocol: " .. tostring(active_mods["razi-protocol"] or "unknown"),
		"base: " .. tostring(active_mods.base or "unknown"),
		"",
		"mods:",
	}
	for _, name in ipairs(mod_names) do
		lines[#lines + 1] = name .. " " .. tostring(active_mods[name])
	end

	lines[#lines + 1] = ""
	lines[#lines + 1] = "settings:"
	for _, row in ipairs(changed_settings()) do
		lines[#lines + 1] = row.mod .. ": " .. row.name .. " = " .. row.value
	end

	lines[#lines + 1] = ""
	lines[#lines + 1] = "chapters:"
	for _, chapter in ipairs(journal_data.chapters) do
		local tick = force and chapter_timing.get(force, "chapters", chapter.id)
		if tick ~= nil then
			lines[#lines + 1] = chapter.id .. " = " .. (tick == false and "before tracking" or tostring(tick))
		end
	end
	return table.concat(lines, "\n")
end

---@param event CustomCommandData
function M.command(event)
	local player = event.player_index and game.get_player(event.player_index) or nil
	if event.player_index and not (player and player.valid) then
		return
	end
	local force = player and player.force or game.forces.player
	helpers.write_file("razi-report.txt", report_text(force --[[@as LuaForce]]), false, event.player_index or 0)
	command_output.print(player, { "razi-report.saved" })
end

return M
