-- /razi-research-price: the research price multiplier of a running save. razi-science-demand sets it only for new
-- maps (prototypes/difficulty/razi_map_preset.lua), and scripts/difficulty/save_settings.lua restores it only after the
-- ESI fork reset. The command reads and writes the live value once, on request, and never on load.
local M = {}

local MIN, MAX = 0.001, 100000

---@return number|nil the multiplier of the Razi difficulty level, recorded in the data stage
local function level_price()
	local entry = prototypes and prototypes.mod_data and prototypes.mod_data["razi-difficulty"]
	local value = entry and entry.data and entry.data.technology_price_multiplier
	return type(value) == "number" and value or nil
end

---@param player LuaPlayer|nil nil for the server console
---@param message LocalisedString
local function reply(player, message)
	message = { "razi-research-price.message", message }
	if player then
		player.print(message)
	elseif rcon then
		rcon.print(message)
	else
		log(message)
	end
end

---@param parameter string|nil
---@return number|nil, string|nil the new multiplier, or the locale key of the error
local function parse(parameter)
	if parameter == "level" then
		local value = level_price()
		if not value then
			return nil, "no-level"
		end
		return value
	end
	local value = tonumber(parameter)
	if not value or value ~= value or value < MIN or value > MAX then
		return nil, "usage"
	end
	return value
end

---@param event CustomCommandData
function M.command(event)
	local player = event.player_index and game.get_player(event.player_index) or nil
	if event.player_index and not (player and player.valid) then
		return
	end

	local parameter = string.lower((event.parameter or ""):match("^%s*(.-)%s*$") or "")
	local settings = game.difficulty_settings
	local current = settings.technology_price_multiplier
	if parameter == "" then
		reply(player, { "razi-research-price.status", current, level_price() or { "razi-research-price.unknown" } })
		return
	end
	if player and not player.admin then
		reply(player, { "razi-research-price.admin-only" })
		return
	end

	local value, problem = parse(parameter)
	if not value then
		reply(player, { "razi-research-price." .. problem })
		return
	end
	if value == current then
		reply(player, { "razi-research-price.unchanged", current })
		return
	end
	settings.technology_price_multiplier = value
	log("razi-protocol: technology price multiplier " .. tostring(current) .. " -> " .. tostring(value) .. " (command)")
	game.print({ "razi-research-price.message", { "razi-research-price.changed", current, value } })
end

return M
