local M = {}

local function set_if_expected(prototype, field, expected, replacement, changes)
	if prototype[field] == expected then
		prototype[field] = replacement
		changes[#changes + 1] = field .. " " .. tostring(expected) .. " -> " .. tostring(replacement)
	end
end

local function rebalance_robot(prototype, name, fields)
	if not prototype then
		return
	end

	local changes = {}
	for _, field in ipairs(fields) do
		set_if_expected(prototype, field[1], field[2], field[3], changes)
	end

	if #changes > 0 and log then
		log("razi-protocol: ESI " .. name .. ": " .. table.concat(changes, ", "))
	end
end

function M.data_final_fixes()
	if not (mods and mods["exotic-space-industries-razi"]) then
		return
	end

	-- Increase late ESI robot capacity and speed at exotic-space-industries-razi/prototypes/electricity_age/robots.lua:297-312 and :474-488.
	local raw = data.raw or {}
	rebalance_robot((raw["logistic-robot"] or {})["ei-advanced-logistic-bot"], "advanced logistic bot", {
		{"max_payload_size", 5, 8},
		{"speed", 0.24, 0.28},
	})
	rebalance_robot((raw["construction-robot"] or {})["ei-advanced-construction-bot"], "advanced construction bot", {
		{"max_payload_size", 3, 6},
		{"speed", 0.16, 0.28},
		{"max_energy", "50MJ", "100MJ"},
	})
	-- The early Fast construction bot is too slow for its price (exotic-space-industries-razi/prototypes/electricity_age/robots.lua:537-552).
	rebalance_robot((raw["construction-robot"] or {})["ei-construction-bot"], "construction bot", {
		{"speed", 0.1, 0.13889},
	})
end

return M
