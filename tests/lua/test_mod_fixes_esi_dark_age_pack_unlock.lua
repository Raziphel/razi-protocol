---@diagnostic disable: missing-fields, need-check-nil, inject-field
-- The dark-age pack should unlock with Electronics without making Electronics depend on that pack.
-- Run with tests/run.sh.
package.path = "./?.lua;./?/init.lua;" .. package.path

---@param condition boolean
---@param message string
local function check(condition, message)
	if not condition then
		error(message, 2)
	end
end

local logs = {}
rawset(_G, "log", function(line)
	logs[#logs + 1] = line
end)

local fix = require("prototypes.fixes.exotic-space-industries-razi.dark_age_pack_unlock")
local recipe = {name = "ei-dark-age-tech", enabled = true}
local electronics = {name = "electronics", prerequisites = {"automation"}, effects = {}}
local technologies = {
	electronics = electronics,
	automation = {prerequisites = {"wood-science"}},
	["wood-science"] = {unit = {ingredients = {{"automation-science-pack", 1}}}},
}
rawset(_G, "data", {raw = {recipe = {[recipe.name] = recipe}, technology = technologies}})
fix.data_final_fixes()
check(recipe.enabled == false, "The dark-age pack should not be available from the start")
check(#electronics.effects == 1 and electronics.effects[1].recipe == recipe.name,
	"Electronics should unlock the pack recipe")
check(#logs == 2, "Both prototype changes should be logged")

recipe.enabled = true
electronics.effects = {{type = "unlock-recipe", recipe = "another-recipe"}}
technologies.foreign = {effects = {{type = "unlock-recipe", recipe = recipe.name}}}
fix.data_final_fixes()
check(recipe.enabled == true and #electronics.effects == 1 and #logs == 2,
	"A recipe already opened by another technology is left alone")

technologies.foreign = nil
electronics.effects = {}
technologies.automation.unit = {ingredients = {{name = "ei-dark-age-tech", amount = 1}}}
fix.data_final_fixes()
check(recipe.enabled == true and #electronics.effects == 0 and #logs == 2,
	"Electronics is not changed when an ancestor needs the dark-age pack")

technologies.automation.unit = {ingredients = {{name = "automation-science-pack", amount = 1}}}
technologies.automation.prerequisites = {"missing-ancestor"}
fix.data_final_fixes()
check(recipe.enabled == true and #electronics.effects == 0,
	"An unresolved ancestor keeps the change from creating an unsafe unlock")

technologies.automation.prerequisites = {"wood-science"}
data.raw.recipe[recipe.name] = nil
fix.data_final_fixes()
check(#electronics.effects == 0, "A missing recipe is left alone")
data.raw.recipe[recipe.name] = recipe
data.raw.technology.electronics = nil
fix.data_final_fixes()
check(recipe.enabled == true, "A missing Electronics technology is left alone")

local default_enabled_recipe = {name = "ei-dark-age-tech"}
local default_enabled_technology = {name = "electronics", effects = {}}
rawset(_G, "data", {raw = {
	recipe = {[default_enabled_recipe.name] = default_enabled_recipe},
	technology = {[default_enabled_technology.name] = default_enabled_technology},
}})
fix.data_final_fixes()
check(default_enabled_recipe.enabled == false and #default_enabled_technology.effects == 1,
	"A recipe with no enabled field is enabled by default and receives one unlock")

local disabled_recipe = {name = "ei-dark-age-tech", enabled = false}
default_enabled_technology.effects = {}
data.raw.recipe[disabled_recipe.name] = disabled_recipe
fix.data_final_fixes()
check(disabled_recipe.enabled == false and #default_enabled_technology.effects == 0,
	"A recipe explicitly disabled by its source is left alone")

print("test_mod_fixes_esi_dark_age_pack_unlock: ok")
