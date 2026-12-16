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

print("test_k2so_tweaks: ok")
