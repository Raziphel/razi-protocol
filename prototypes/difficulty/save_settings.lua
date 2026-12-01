local M = {}

---@param value any
---@return number
local function number_or_one(value)
	if type(value) == "number" then
		return value
	end
	return 1
end

function M.data_final_fixes()
	local raw = data.raw or {}
	local map_settings = raw["map-settings"]
	local settings = map_settings and map_settings["map-settings"]
	local difficulty = settings and settings.difficulty_settings
	local spoil_time_modifier = number_or_one(difficulty and difficulty.spoil_time_modifier)
	local technology_price_multiplier = number_or_one(difficulty and difficulty.technology_price_multiplier)

	data:extend({{
		type = "mod-data",
		name = "razi-difficulty",
		data = {
			spoil_time_modifier = spoil_time_modifier,
			technology_price_multiplier = technology_price_multiplier,
		},
	}})
end

return M
