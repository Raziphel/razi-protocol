package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(ok, message)
	if not ok then
		error(message, 2)
	end
end

local function make_recipe(ingredient_name)
	return {
		category = "ei-arc-furnace",
		energy_required = 0.25,
		ingredients = {
			{ type = "item", name = ingredient_name, amount = 1 },
		},
		results = {
			{ type = "fluid", name = "ei-molten-metal", amount = 10 },
		},
		enabled = false,
		hide_from_player_crafting = true,
	}
end

local function make_world(options)
	options = options or {}
	local recipes = {
		["ei-molten-gold-plate"] = make_recipe(options.gold_ingredient or "ei-gold-ingot"),
		["ei-molten-lead-plate"] = make_recipe(options.lead_ingredient or "ei-lead-ingot"),
	}
	local items = { ["gold-plate"] = {} }
	if not options.no_lead_plate then
		items["lead-plate"] = {}
	end
	local logs = {}
	rawset(_G, "data", { raw = { recipe = recipes, item = items } })
	rawset(_G, "mods", options.no_mod and {} or { ["exotic-space-industries-razi"] = "3.2.1" })
	rawset(_G, "log", function(message)
		logs[#logs + 1] = message
	end)
	return { recipes = recipes, logs = logs }
end

local metal_bridge = require("prototypes.compatibility.exotic-space-industries-razi.metal_bridge")

local world = make_world()
local gold_recipe = world.recipes["ei-molten-gold-plate"]
local lead_recipe = world.recipes["ei-molten-lead-plate"]
local gold_results = gold_recipe.results
local lead_results = lead_recipe.results
metal_bridge.data_final_fixes()
check(gold_recipe.ingredients[1].name == "gold-plate", "gold plate is melted into ESI gold")
check(lead_recipe.ingredients[1].name == "lead-plate", "lead plate is melted into ESI lead")
check(gold_recipe.hide_from_player_crafting == nil and lead_recipe.hide_from_player_crafting == nil,
	"both plate recipes are visible to players")
check(gold_recipe.results == gold_results and lead_recipe.results == lead_results,
	"the bridge leaves recipe results unchanged")
check(world.logs[1] == "razi-protocol: esi: ei-molten-gold-plate melts gold-plate"
	and world.logs[2] == "razi-protocol: esi: ei-molten-lead-plate melts lead-plate",
	"both recipe changes are logged")

world = make_world({ gold_ingredient = "other-metal" })
gold_recipe = world.recipes["ei-molten-gold-plate"]
metal_bridge.data_final_fixes()
check(gold_recipe.ingredients[1].name == "other-metal" and gold_recipe.hide_from_player_crafting == true,
	"a gold recipe with a different ingredient is left unchanged")
check(world.logs[1] == "razi-protocol: esi: ei-molten-gold-plate takes other-metal x1, left as is",
	"an unexpected gold ingredient is reported")

world = make_world({ no_lead_plate = true })
lead_recipe = world.recipes["ei-molten-lead-plate"]
metal_bridge.data_final_fixes()
check(lead_recipe.ingredients[1].name == "ei-lead-ingot" and lead_recipe.hide_from_player_crafting == true,
	"the lead recipe is left unchanged when the pack item is absent")
check(world.logs[2] == "razi-protocol: esi: ei-molten-lead-plate has no lead-plate, left as is",
	"a missing pack item is reported")

world = make_world({ no_mod = true })
gold_recipe = world.recipes["ei-molten-gold-plate"]
lead_recipe = world.recipes["ei-molten-lead-plate"]
metal_bridge.data_final_fixes()
check(gold_recipe.ingredients[1].name == "ei-gold-ingot"
	and lead_recipe.ingredients[1].name == "ei-lead-ingot"
	and gold_recipe.hide_from_player_crafting == true
	and lead_recipe.hide_from_player_crafting == true
	and #world.logs == 0,
	"without ESI the recipes and logs stay unchanged")

print("test_esi_metal_bridge: ok")
