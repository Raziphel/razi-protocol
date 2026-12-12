---@diagnostic disable: missing-fields
-- Apia's biosynthesizer needs a burnt-result slot when its fuel produces an item.
package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(ok, message)
	if not ok then
		error(message, 2)
	end
end

local logs = {}
rawset(_G, "log", function(message)
	logs[#logs + 1] = message
end)

local fix = require("prototypes.fixes.apia.biosynthesizer_burnt_slot")
local machine_names = {
	"biosynthesizer", "bioluminescent-biosynthesizer", "harene-infused-biosynthesizer"
}

local function machine(categories, burnt_inventory_size)
	local energy_source = {type = "burner", fuel_categories = categories}
	if burnt_inventory_size ~= nil then
		energy_source.burnt_inventory_size = burnt_inventory_size
	end
	return {energy_source = energy_source}
end

local function world(items, prototypes, installed)
	logs = {}
	rawset(_G, "mods", installed or {apia = "0.5.2"})
	rawset(_G, "data", {raw = items})
	data.raw["assembling-machine"] = prototypes or {}
	return data.raw
end

local raw = world({capsule = {
	["protein-shake"] = {fuel_categories = {"nutrients"}, burnt_result = "plastic-bottle"}
}}, {
	[machine_names[1]] = machine({"nutrients"}),
	[machine_names[2]] = machine({"nutrients"}, 0),
	[machine_names[3]] = machine({"nutrients"})
})
fix.data_final_fixes()
for _, name in ipairs(machine_names) do
	check(raw["assembling-machine"][name].energy_source.burnt_inventory_size == 1,
		name .. " gets a burnt-result slot")
end
check(#logs == 3, "each biosynthesizer change is logged")
for _, line in ipairs(logs) do
	check(line:find("^razi%-protocol: "), "the prototype change is logged")
end

raw = world({item = {
	["protein-shake"] = {fuel_category = "nutrients", burnt_result = "plastic-bottle"}
}}, {biosynthesizer = {
	energy_source = {type = "burner", fuel_category = "nutrients"}
}})
fix.data_final_fixes()
check(raw["assembling-machine"].biosynthesizer.energy_source.burnt_inventory_size == 1,
	"singular item and burner categories are supported")

raw = world({capsule = {
	["protein-shake"] = {fuel_categories = {"nutrients"}, burnt_result = "plastic-bottle"}
}}, {biosynthesizer = machine({"nutrients"}, 2)})
fix.data_final_fixes()
check(raw["assembling-machine"].biosynthesizer.energy_source.burnt_inventory_size == 2 and #logs == 0,
	"an existing burnt-result slot is left alone")

raw = world({capsule = {
	["protein-shake"] = {fuel_categories = {"chemical"}, burnt_result = "plastic-bottle"}
}}, {biosynthesizer = machine({"nutrients"})})
fix.data_final_fixes()
check(raw["assembling-machine"].biosynthesizer.energy_source.burnt_inventory_size == nil and #logs == 0,
	"fuel for another category does not enable a burnt-result slot")

raw = world({capsule = {
	["protein-shake"] = {fuel_categories = {"nutrients"}}
}}, {biosynthesizer = machine({"nutrients"})})
fix.data_final_fixes()
check(raw["assembling-machine"].biosynthesizer.energy_source.burnt_inventory_size == nil and #logs == 0,
	"fuel without a burnt result does not enable a slot")

raw = world({capsule = {
	["protein-shake"] = {fuel_categories = {"nutrients"}, burnt_result = "plastic-bottle"}
}}, {biosynthesizer = machine({"nutrients"})}, {})
fix.data_final_fixes()
check(raw["assembling-machine"].biosynthesizer.energy_source.burnt_inventory_size == nil and #logs == 0,
	"without Apia nothing changes")

world({}, {})
fix.data_final_fixes()
check(#logs == 0, "without Apia prototypes nothing changes")

print("test_mod_fixes_apia_burnt_slot: ok")
