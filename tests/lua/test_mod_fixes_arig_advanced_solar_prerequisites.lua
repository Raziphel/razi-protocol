---@diagnostic disable: missing-fields, need-check-nil, inject-field
-- The Arig advanced solar panel is researched after solar panels and the electromagnetic plant that its recipe needs.
-- Run from the mod root with the library bootstrap: tests/run.sh
package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(ok, message)
	if not ok then
		error(message, 2)
	end
end

local logs = {}
rawset(_G, "log", function(line)
	logs[#logs + 1] = line
end)

local fix = require("prototypes.fixes.planetaris-arig.advanced_solar_prerequisites")

local function count(list, value)
	local found = 0
	for _, entry in ipairs(list or {}) do
		if entry == value then
			found = found + 1
		end
	end
	return found
end

-- The tree of Arig 1.1.47 after the progression of razi: Arig comes before Fulgora.
local function world(options)
	options = options or {}
	logs = {}
	local technologies = {
		["solar-energy"] = {prerequisites = {}},
		["holmium-processing"] = {prerequisites = {}},
		["electromagnetic-plant"] = {prerequisites = {"holmium-processing"}},
		["planetaris-glass"] = {prerequisites = options.glass_prerequisites or {}},
		["planetaris-silica-processing"] = {prerequisites = {}},
		["planetaris-advanced-solar-panel"] = {prerequisites = {"planetaris-glass", "planetaris-silica-processing"}},
	}
	rawset(_G, "data", {raw = {
		technology = technologies,
		recipe = {["planetaris-advanced-solar-panel"] = {
			categories = options.categories or {"electromagnetics", "ferrum-fabrication"},
			ingredients = options.ingredients or {
				{type = "item", name = "solar-panel", amount = 1},
				{type = "item", name = "kr-glass", amount = 4},
				{type = "item", name = "planetaris-silica", amount = 2},
			},
		}},
	}})
	return technologies
end

-- The recipe needs both and nothing before the technology requires them.
local technologies = world()
fix.data_final_fixes()
local prerequisites = technologies["planetaris-advanced-solar-panel"].prerequisites
check(count(prerequisites, "solar-energy") == 1, "the panel requires solar-energy")
check(count(prerequisites, "electromagnetic-plant") == 1, "the panel requires electromagnetic-plant")
check(count(prerequisites, "planetaris-glass") == 1, "the old prerequisites stay")
check(#logs == 2, "both changes are logged")

-- Running twice adds nothing.
fix.data_final_fixes()
prerequisites = technologies["planetaris-advanced-solar-panel"].prerequisites
check(count(prerequisites, "solar-energy") == 1 and count(prerequisites, "electromagnetic-plant") == 1, "added once")

-- A prerequisite that comes through another technology is not added again.
technologies = world({glass_prerequisites = {"electromagnetic-plant", "solar-energy"}})
fix.data_final_fixes()
prerequisites = technologies["planetaris-advanced-solar-panel"].prerequisites
check(count(prerequisites, "electromagnetic-plant") == 0, "already required through planetaris-glass")
check(count(prerequisites, "solar-energy") == 0, "solar-energy already required")
check(#logs == 0, "nothing is logged")

-- A recipe that an assembling machine can make needs no electromagnetic plant.
technologies = world({categories = {"electromagnetics", "crafting"}})
fix.data_final_fixes()
prerequisites = technologies["planetaris-advanced-solar-panel"].prerequisites
check(count(prerequisites, "electromagnetic-plant") == 0, "craftable elsewhere")
check(count(prerequisites, "solar-energy") == 1, "solar panels still needed")

-- A recipe without solar panels needs no solar-energy.
technologies = world({ingredients = {{type = "item", name = "kr-glass", amount = 4}}})
fix.data_final_fixes()
check(count(technologies["planetaris-advanced-solar-panel"].prerequisites, "solar-energy") == 0, "no solar panel")

-- Without the technologies or the recipe nothing fails.
rawset(_G, "data", {raw = {technology = {}, recipe = {}}})
fix.data_final_fixes()
rawset(_G, "data", {raw = {technology = {["planetaris-advanced-solar-panel"] = {}}}})
fix.data_final_fixes()

print("ok")
