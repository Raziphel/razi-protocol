package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(ok, message)
	if not ok then error(message, 2) end
end

local function world(battery, solar)
	local raw = {
		["battery-equipment"] = {["foliax-battery"] = {energy_source = {type = "electric", buffer_capacity = battery}}},
		["solar-panel-equipment"] = {["foliax-solar-panel-equipment"] = {power = solar}},
	}
	rawset(_G, "data", {raw = raw})
	rawset(_G, "mods", {foliax = "3.0.13"})
	rawset(_G, "log", function() end)
	return raw
end

local equipment = require("prototypes.balance.foliax.equipment")

local raw = world("600MJ", "300kW")
equipment.data_final_fixes()
check(raw["battery-equipment"]["foliax-battery"].energy_source.buffer_capacity == "150MJ",
	"the Foliax battery holds as much as the Krastorio 2 battery mk3")
check(raw["solar-panel-equipment"]["foliax-solar-panel-equipment"].power == "192kW",
	"the Foliax solar panel gives as much as the Krastorio 2 big solar panel")

raw = world("400MJ", "250kW")
equipment.data_final_fixes()
check(raw["battery-equipment"]["foliax-battery"].energy_source.buffer_capacity == "400MJ"
	and raw["solar-panel-equipment"]["foliax-solar-panel-equipment"].power == "250kW",
	"values changed by Foliax itself stay")

raw = world("600MJ", "300kW")
rawset(_G, "mods", {})
equipment.data_final_fixes()
check(raw["battery-equipment"]["foliax-battery"].energy_source.buffer_capacity == "600MJ", "without Foliax nothing changes")

print("test_foliax_equipment: ok")
