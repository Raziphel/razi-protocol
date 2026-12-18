---@diagnostic disable: need-check-nil, undefined-field
-- Common K2SO nitrogen and nitric acid must be selectable in Factoriopedia after Paracelsin's fluids are restored.
package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(ok, message)
	if not ok then
		error(message, 2)
	end
end

rawset(_G, "mods", {
	Paracelsin = "1.13.2",
	["paracelsin-krastorio-compatibility-plus"] = "1.2.1",
	["nulls-k2so-tweaks"] = "2.3.2",
})
rawset(_G, "defines", {prototypes = {item = {item = 1}}})
rawset(_G, "log", function() end)
rawset(_G, "data", {raw = {
	fluid = {
		nitrogen = {name = "nitrogen", hidden = true, hidden_in_factoriopedia = true},
		["kr-nitrogen"] = {name = "kr-nitrogen"},
		["nitric-acid"] = {name = "nitric-acid", hidden = true, hidden_in_factoriopedia = true},
		["kr-nitric-acid"] = {name = "kr-nitric-acid"},
	},
	item = {
		["kr-rifle-magazine"] = {name = "kr-rifle-magazine"},
		["firearm-magazine"] = {name = "firearm-magazine"},
	},
	recipe = {
		["kr-nitrogen-use"] = {ingredients = {{type = "fluid", name = "kr-nitrogen"}}, results = {}},
		["kr-acid-use"] = {ingredients = {{type = "fluid", name = "kr-nitric-acid"}}, results = {}},
	},
}})

local compat = require("prototypes.fixes.common.k2so_tweaks")
compat.data_final_fixes()

local nitrogen_ingredient = data.raw.recipe["kr-nitrogen-use"].ingredients
	and data.raw.recipe["kr-nitrogen-use"].ingredients[1]
local acid_ingredient = data.raw.recipe["kr-acid-use"].ingredients
	and data.raw.recipe["kr-acid-use"].ingredients[1]
check(nitrogen_ingredient and nitrogen_ingredient.name == "nitrogen", "K2 nitrogen references are restored")
check(acid_ingredient and acid_ingredient.name == "nitric-acid", "K2 nitric acid references are restored")
for _, name in ipairs({"nitrogen", "nitric-acid"}) do
	local common = data.raw.fluid[name]
	local k2 = data.raw.fluid["kr-" .. name]
	check(common.hidden == nil and common.hidden_in_factoriopedia == false, name .. " is visible in Factoriopedia")
	check(k2.hidden, "unused K2 fluid " .. name .. " stays hidden")
end

-- Every reference kind is renamed: fluid ingredients and results, main products, mining results and lake tiles. Item
-- entries of the same name stay, and do not count as a use of the K2 fluid. A pair whose common fluid is missing is
-- not renamed and stays visible.
rawset(_G, "data", {raw = {
	fluid = {
		nitrogen = {name = "nitrogen", hidden = true},
		["kr-nitrogen"] = {name = "kr-nitrogen"},
		["kr-nitric-acid"] = {name = "kr-nitric-acid"},
	},
	recipe = {
		mix = {
			ingredients = {{type = "fluid", name = "kr-nitrogen", amount = 10}, {type = "item", name = "kr-nitrogen", amount = 1}},
			results = {{type = "fluid", name = "kr-nitrogen", amount = 5}, {type = "fluid", name = "kr-nitric-acid", amount = 5}},
			main_product = "kr-nitrogen",
		},
		plain = {ingredients = {{"kr-nitrogen", 2}}},
	},
	resource = {
		vent = {minable = {result = "kr-nitrogen", results = {{type = "fluid", name = "kr-nitrogen", amount = 1}, {"kr-nitrogen", 1}}}},
		acid = {minable = {results = {{type = "fluid", name = "kr-nitric-acid", amount = 1}}}},
	},
	tile = {
		lake = {fluid = "kr-nitrogen", minable = {result = "kr-nitrogen"}},
		pool = {fluid = "kr-nitric-acid"},
	},
}})
compat.data_final_fixes()

local raw = data.raw
local mix = raw.recipe.mix
check(mix.ingredients[1].name == "nitrogen", "a fluid ingredient is renamed")
check(mix.ingredients[2].name == "kr-nitrogen", "an item ingredient of the same name stays")
check(mix.results[1].name == "nitrogen", "a fluid result is renamed")
check(mix.results[2].name == "kr-nitric-acid", "a fluid without its common fluid stays")
check(mix.main_product == "nitrogen", "the main product is renamed")
check(raw.recipe.plain.ingredients[1][1] == "kr-nitrogen", "a short item ingredient stays")
local vent = raw.resource.vent.minable
check(vent.result == "nitrogen" and vent.results[1].name == "nitrogen" and vent.results[2][1] == "nitrogen",
	"every mining result is renamed")
check(raw.resource.acid.minable.results[1].name == "kr-nitric-acid", "a mining result without its common fluid stays")
check(raw.tile.lake.fluid == "nitrogen" and raw.tile.lake.minable.result == "nitrogen", "the lake tile is renamed")
check(raw.tile.pool.fluid == "kr-nitric-acid", "a tile without its common fluid stays")
check(raw.fluid.nitrogen.hidden == nil and raw.fluid.nitrogen.hidden_in_factoriopedia == false,
	"the used common nitrogen is shown")
check(raw.fluid["kr-nitrogen"].hidden, "K2 nitrogen used only as an item name is hidden")
check(not raw.fluid["kr-nitric-acid"].hidden, "K2 nitric acid without its common fluid stays visible")

print("test_k2so_tweaks: ok")
