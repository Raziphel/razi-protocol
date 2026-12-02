-- Foliax armor equipment of chapter 1 outdoes the late tiers of the pack: its 2x2 battery holds 600 MJ
-- (foliax_3.0.13/prototypes/item.lua:1139), four times the 2x2 Krastorio 2 battery mk3 (150 MJ), and its 2x2 solar
-- panel gives 300 kW (item.lua:1124) against 192 kW of the 2x2 Krastorio 2 big solar panel. They get the Krastorio 2
-- values. Each changes only while it keeps the Foliax value.

local M = {}

local function note(message)
	if log then
		log("razi-protocol: foliax: " .. message)
	end
end

function M.data_final_fixes()
	if not (mods and mods["foliax"]) then
		return
	end
	local battery = data.raw["battery-equipment"] and data.raw["battery-equipment"]["foliax-battery"]
	if battery and battery.energy_source and battery.energy_source.buffer_capacity == "600MJ" then
		battery.energy_source.buffer_capacity = "150MJ"
		note("foliax-battery equipment holds 150MJ instead of 600MJ")
	end
	local solar = data.raw["solar-panel-equipment"] and data.raw["solar-panel-equipment"]["foliax-solar-panel-equipment"]
	if solar and solar.power == "300kW" then
		solar.power = "192kW"
		note("foliax-solar-panel-equipment gives 192kW instead of 300kW")
	end
end

return M
