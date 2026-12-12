-- The ESI air separator uses its reviewed pressure ranges after the common-fluid merge.
package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(ok, message)
	if not ok then
		error(message, 2)
	end
end

rawset(_G, "log", function() end)

local function recipe(name, result, extra)
	local prototype = {
		name = name,
		energy_required = 1,
		ingredients = {},
		results = {{type = "fluid", name = result, amount = 5}},
	}
	for key, value in pairs(extra or {}) do
		prototype[key] = value
	end
	return prototype
end

local lufter = require("prototypes.balance.exotic-space-industries-razi.lufter")
local oxygen_vent = recipe("ei-oxygen-gas-vent", "ei-oxygen-gas", {
	ingredients = {{type = "fluid", name = "ei-oxygen-gas", amount = 20}},
	results = {},
})
rawset(_G, "data", {raw = {recipe = {
	["ei-oxygen-gas"] = recipe("ei-oxygen-gas", "kr-oxygen"),
	["ei-nitrogen-gas"] = recipe("ei-nitrogen-gas", "nitrogen"),
	["ei-oxygen-gas-vent"] = oxygen_vent,
}}})
lufter.data_final_fixes()

local oxygen = data.raw.recipe["ei-oxygen-gas"]
local oxygen_conditions = oxygen.surface_conditions
check(oxygen_conditions and oxygen_conditions[1].property == "pressure" and oxygen_conditions[1].min == 900
	and oxygen_conditions[1].max == 2000, "oxygen has the reviewed pressure range")
local nitrogen = data.raw.recipe["ei-nitrogen-gas"]
local nitrogen_conditions = nitrogen.surface_conditions
check(nitrogen_conditions and nitrogen_conditions[1].property == "pressure" and nitrogen_conditions[1].min == 300
	and nitrogen_conditions[1].max == 50000, "nitrogen has the reviewed pressure range")
check(nitrogen.energy_required == 4, "nitrogen takes four seconds")
check(oxygen_vent.surface_conditions == nil and oxygen_vent.energy_required == 1, "the vent recipes stay unchanged")

local existing_conditions = {{property = "temperature", min = 200}}
local unchanged_oxygen = recipe("ei-oxygen-gas", "kr-oxygen", {surface_conditions = existing_conditions})
local changed_output = recipe("ei-nitrogen-gas", "other-gas")
rawset(_G, "data", {raw = {recipe = {
	["ei-oxygen-gas"] = unchanged_oxygen,
	["ei-nitrogen-gas"] = changed_output,
}}})
lufter.data_final_fixes()
check(unchanged_oxygen.surface_conditions == existing_conditions, "existing conditions are left untouched")
check(changed_output.surface_conditions == nil and changed_output.energy_required == 1,
	"a different output is left untouched")

print("test_esi_lufter: ok")
