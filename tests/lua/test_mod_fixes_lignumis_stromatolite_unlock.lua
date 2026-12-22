---@diagnostic disable: missing-fields, need-check-nil, inject-field, undefined-field
-- Gold stromatolite seeds should open with Gold fluid handling. Run with tests/run.sh.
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

local fix = require("prototypes.fixes.lignumis.stromatolite_unlock")
local recipe = {name = "gold-stromatolite-seed-to-peat", enabled = true}
local technology = {name = "gold-fluid-handling", effects = {{type = "unlock-recipe", recipe = "existing"}}}
rawset(_G, "data", {raw = {recipe = {[recipe.name] = recipe}, technology = {[technology.name] = technology}}})
fix.data_final_fixes()
check(recipe.enabled == false, "The seed recipe should no longer be available from the start")
check(#technology.effects == 2 and technology.effects[2].recipe == recipe.name,
	"Gold fluid handling should unlock the seed recipe without replacing its effects")
check(#logs == 2, "Both prototype changes should be logged")

local foreign = {effects = {{type = "unlock-recipe", recipe = recipe.name}}}
recipe.enabled = true
technology.effects = {}
data.raw.technology.foreign = foreign
fix.data_final_fixes()
check(recipe.enabled == true and #technology.effects == 0 and #logs == 2,
	"A recipe already opened by another technology is left alone")

data.raw.technology.foreign = nil
data.raw.recipe[recipe.name] = nil
fix.data_final_fixes()
check(#technology.effects == 0, "A missing recipe is left alone")
data.raw.recipe[recipe.name] = recipe
data.raw.technology[technology.name] = nil
fix.data_final_fixes()
check(recipe.enabled == true, "A missing target technology is left alone")

local default_enabled_recipe = {name = "gold-stromatolite-seed-to-peat"}
local default_enabled_technology = {name = "gold-fluid-handling", effects = {}}
rawset(_G, "data", {raw = {
	recipe = {[default_enabled_recipe.name] = default_enabled_recipe},
	technology = {[default_enabled_technology.name] = default_enabled_technology},
}})
fix.data_final_fixes()
check(default_enabled_recipe.enabled == false and #default_enabled_technology.effects == 1,
	"A recipe with no enabled field is enabled by default and receives one unlock")

local disabled_recipe = {name = "gold-stromatolite-seed-to-peat", enabled = false}
default_enabled_technology.effects = {}
data.raw.recipe[disabled_recipe.name] = disabled_recipe
fix.data_final_fixes()
check(disabled_recipe.enabled == false and #default_enabled_technology.effects == 0,
	"A recipe explicitly disabled by its source is left alone")

print("test_mod_fixes_lignumis_stromatolite_unlock: ok")
