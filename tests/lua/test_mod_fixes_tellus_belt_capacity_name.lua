---@diagnostic disable: missing-fields
-- planetaris-tellus 1.1.19 assigns the base-game belt-capacity name (prototypes/technology.lua:310).
package.path = "./?.lua;./?/init.lua;" .. package.path
local support = require("tests.lua.loops_support")
local check = support.check

local belt_capacity_name = require("prototypes.compatibility.planetaris-tellus.belt_capacity_name")

local function install(technology)
	support.logs = {}
	rawset(_G, "data", {raw = {technology = technology}})
	return data.raw.technology
end

local technologies = install({
	["tellus-transport-belt-capacity-3"] = {localised_name = {"technology-name.transport-belt-capacity"}},
})
belt_capacity_name.data_final_fixes()
local name = technologies["tellus-transport-belt-capacity-3"].localised_name
check(name ~= nil, "Tellus technology has a localised name")
if name then
	check(#name == 1 and name[1] == "technology-name.tellus-transport-belt-capacity-3", "Tellus uses its distinct name")
end
check(#support.logs == 1 and support.logs[1]:find("^razi%-protocol: "), "The name change is logged")
belt_capacity_name.data_final_fixes()
check(#support.logs == 1, "A second run does not change or log again")

technologies = install({
	["tellus-transport-belt-capacity-3"] = {localised_name = {"technology-name.another-belt-capacity"}},
})
belt_capacity_name.data_final_fixes()
name = technologies["tellus-transport-belt-capacity-3"].localised_name
check(name ~= nil, "The already-named Tellus technology keeps its localised name")
if name then
	check(#name == 1 and name[1] == "technology-name.another-belt-capacity", "Another name stays untouched")
end
check(#support.logs == 0, "An unexpected source name is not logged")

install({})
belt_capacity_name.data_final_fixes()
check(#support.logs == 0, "No Tellus technology, no change")

print("Tellus belt-capacity technology name: ok")
