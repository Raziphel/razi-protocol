---@diagnostic disable: missing-fields
-- Furnaces need one output slot per item result in their recipes.
package.path = "./?.lua;./?/init.lua;" .. package.path

---@param condition boolean
---@param message string
local function check(condition, message)
	if not condition then error(message, 2) end
end

local fix = require("prototypes.fixes.common.furnace_result_slots")
rawset(_G, "data", {raw = {
	recipe = {
		four_items = {categories = {"crushing"}, results = {
			{type = "item", name = "a"}, {type = "item", name = "b"},
			{type = "item", name = "c"}, {type = "item", name = "d"},
			{type = "fluid", name = "water"},
		}},
		three_items = {categories = {"crushing"}, results = {
			{type = "item", name = "a"}, {type = "item", name = "b"}, {type = "item", name = "c"},
		}},
		unrelated = {categories = {"other"}, results = {{type = "item", name = "a"}}},
	},
	furnace = {
		crusher = {crafting_categories = {"crushing"}, result_inventory_size = 3},
		already_large = {crafting_categories = {"crushing"}, result_inventory_size = 6},
		no_recipes = {crafting_categories = {"missing"}, result_inventory_size = 2},
	},
}})
fix.data_final_fixes()
check(data.raw.furnace.crusher.result_inventory_size == 4, "Three slots grow to fit four item results")
check(data.raw.furnace.already_large.result_inventory_size == 6, "Extra slots are not reduced")
check(data.raw.furnace.no_recipes.result_inventory_size == 2, "A furnace without matching recipes is unchanged")

local init_file = assert(io.open("prototypes/fixes/init.lua", "r"))
local init_source = init_file:read("*a")
init_file:close()
local athos = assert(init_source:find('prototypes.fixes.PlanetAthos.stone_crushing', 1, true))
local ears = assert(init_source:find('prototypes.fixes.planet%-rabbasca.ears_crafting_categories'))
local furnace = assert(init_source:find('prototypes.fixes.common.furnace_result_slots', 1, true))
check(furnace > athos and furnace > ears, "The slot repair follows Athos recipes and E.A.R.S. categories")
local final_file = assert(io.open("data-final-fixes.lua", "r"))
local final_source = final_file:read("*a")
final_file:close()
check(not final_source:find("furnace_result_slots", 1, true), "The slot repair runs only in the ordered repair list")

print("test_furnace_result_slots: ok")
