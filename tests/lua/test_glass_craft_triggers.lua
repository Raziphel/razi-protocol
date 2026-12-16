-- Arig compression keeps its source count when its glass-panel item has no producer.
package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(ok, message)
	if not ok then error(message, 2) end
end

local logs = {}
rawset(_G, "log", function(message) logs[#logs + 1] = message end)

local triggers = require("prototypes.fixes.planetaris-arig.glass_craft_triggers")

local function setup(trigger, recipes)
	logs = {}
	local technology = {unit = {count = 100}, research_trigger = trigger}
	rawset(_G, "data", {raw = {
		item = { ["kr-glass"] = {} },
		recipe = recipes or {},
		technology = { ["planetaris-compression"] = technology },
	}})
	rawset(_G, "defines", {prototypes = {item = {item = 1}}})
	return technology
end

local tech = setup({type = "craft-item", item = "planetaris-glass-panel", count = 100})
triggers.data_final_fixes()
check(tech.unit == nil and tech.research_trigger.item == "kr-glass" and tech.research_trigger.count == 100,
	"The replacement glass trigger preserves Arig's source count")
check(#logs == 1 and logs[1]:find("planetaris%-compression") and logs[1]:find("100"),
	"The compression trigger change is logged")
triggers.data_final_fixes()
check(#logs == 1, "A repeated pass leaves the transferred trigger alone")

tech = setup({type = "craft-item", item = "planetaris-glass-panel", count = 100}, {
	["planetaris-glass-panel"] = {result = "planetaris-glass-panel"},
})
triggers.data_final_fixes()
check(tech.research_trigger.item == "planetaris-glass-panel" and tech.research_trigger.count == 100 and #logs == 0,
	"A live source item producer keeps the original trigger")

tech = setup({type = "craft-item", item = "another-item", count = 72})
triggers.data_final_fixes()
check(tech.research_trigger.item == "another-item" and tech.research_trigger.count == 72 and #logs == 0,
	"An unexpected source trigger remains untouched")

print("glass_craft_triggers: ok")
