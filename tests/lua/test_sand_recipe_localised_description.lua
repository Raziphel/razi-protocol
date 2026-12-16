package.path = "./?.lua;./?/init.lua;" .. package.path

local recipe = {localised_description = {"old-description"}}
local helpers_path = "prototypes.fixes.common.sanity_helpers"
package.loaded[helpers_path] = {
	first_existing_recipe = function() return recipe, "kr-sand" end,
	first_existing_item = function() return "kr-sand" end,
	ensure_recipe_unlock_copy = function() end,
	recipe_has_fluid_ingredient = function() return true end,
	overwrite_recipe_variants = function() end
}

data = {raw = {furnace = { ["kr-crusher"] = {crafting_categories = {"kr-crushing"}} }}}
require("prototypes.fixes.Krastorio2-spaced-out.sand_recipe").data_final_fixes()

assert(recipe.localised_description == nil,
	"The recipe must not retain a localised description key that does not exist")

print("test_sand_recipe_localised_description: ok")
