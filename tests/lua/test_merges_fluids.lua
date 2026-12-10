---@diagnostic disable: missing-fields, need-check-nil, inject-field, undefined-field
-- Muria's hydrogen chloride becomes K2's in every recipe, the acid thrower and fluid boxes; the retired fluid and
-- K2SO's hidden chlorine lose their barrels, flare, outlet, void and burn recipes and those unlocks.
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

local compat = require("prototypes.compatibility.common.merges.fluids")
local fluid_merges = {
	{ from = "fu_hydrogen", to = "kr-hydrogen" },
	{ from = "fu_oxygen", to = "kr-oxygen" },
	{ from = "hydrogen-chloride", to = "kr-hydrogen-chloride" },
}
local definitions = require("prototypes.compatibility.common.merges.definitions")
local uranium_hexafluoride_pair
for _, pair in ipairs(definitions.fluids) do
	if pair.from == "ei-uranium-hexafluorite" then
		uranium_hexafluoride_pair = pair
	end
end
check(uranium_hexafluoride_pair, "ESI uranium hexafluoride should have a fluid merge pair")

local function fluid(name, amount)
	return {type = "fluid", name = name, amount = amount or 10}
end

local function item(name, amount)
	return {type = "item", name = name, amount = amount or 1}
end

local function recipe(name, ingredients, results, extra)
	local prototype = {type = "recipe", name = name, ingredients = ingredients, results = results}
	for key, value in pairs(extra or {}) do
		prototype[key] = value
	end
	return prototype
end

-- The pack after K2SO's final fixes: chlorine is already kr-chlorine and hidden, hydrogen chloride exists twice.
local function world(installed)
	logs = {}
	rawset(_G, "mods", installed or {Muria = "1.11.5", Krastorio2 = "2.1.4", ["Krastorio2-spaced-out"] = "2.0.19"})
	local raw = {
		fluid = {
			["hydrogen-chloride"] = {name = "hydrogen-chloride"},
			["kr-hydrogen-chloride"] = {name = "kr-hydrogen-chloride"},
			chlorine = {name = "chlorine", hidden = true, hidden_in_factoriopedia = true},
			["kr-chlorine"] = {name = "kr-chlorine"},
			water = {name = "water"},
		},
		item = {
			["hydrogen-chloride-barrel"] = {name = "hydrogen-chloride-barrel"},
			["hydrogen-chloride-titanium-barrel"] = {name = "hydrogen-chloride-titanium-barrel"},
			["kr-hydrogen-chloride-barrel"] = {name = "kr-hydrogen-chloride-barrel"},
			barrel = {name = "barrel"},
			lead = {name = "lead"},
		},
		recipe = {
			["hydrogen-chloride"] = recipe("hydrogen-chloride", {fluid("kr-chlorine"), fluid("water")},
				{fluid("hydrogen-chloride", 20)}, {main_product = "hydrogen-chloride"}),
			["casting-lead"] = recipe("casting-lead", {fluid("hydrogen-chloride"), item("lead")}, {item("lead", 2)}),
			["kr-lithium-chloride"] = recipe("kr-lithium-chloride", {fluid("kr-hydrogen-chloride")}, {item("lead")}),
			["hydrogen-chloride-barrel"] = recipe("hydrogen-chloride-barrel", {fluid("hydrogen-chloride", 50), item("barrel")},
				{item("hydrogen-chloride-barrel")}),
			["empty-hydrogen-chloride-barrel"] = recipe("empty-hydrogen-chloride-barrel", {item("hydrogen-chloride-barrel")},
				{fluid("hydrogen-chloride", 50), item("barrel")}),
			["hydrogen-chloride-titanium-barrel-recycling"] = recipe("hydrogen-chloride-titanium-barrel-recycling",
				{item("hydrogen-chloride-titanium-barrel")}, {item("barrel")}),
			["kr-hydrogen-chloride-barrel"] = recipe("kr-hydrogen-chloride-barrel",
				{fluid("kr-hydrogen-chloride", 50), item("barrel")}, {item("kr-hydrogen-chloride-barrel")}),
			["hydrogen-chloride-flaring"] = recipe("hydrogen-chloride-flaring", {fluid("hydrogen-chloride")}, {}),
			["kr-burn-hydrogen-chloride"] = recipe("kr-burn-hydrogen-chloride", {fluid("hydrogen-chloride")}, {}),
			["maraxsis-fluid-void-hydrogen-chloride"] = recipe("maraxsis-fluid-void-hydrogen-chloride",
				{fluid("hydrogen-chloride")}, {}),
			["kr-hydrogen-chloride-flaring"] = recipe("kr-hydrogen-chloride-flaring", {fluid("kr-hydrogen-chloride")}, {}),
			["chlorine-flaring"] = recipe("chlorine-flaring", {fluid("chlorine")}, {}, {hidden_in_factoriopedia = true}),
			["chlorine-outlet"] = recipe("chlorine-outlet", {fluid("chlorine")}, {}),
		},
		technology = {
			acidworking = {name = "acidworking", effects = {
				{type = "unlock-recipe", recipe = "hydrogen-chloride"},
				{type = "unlock-recipe", recipe = "hydrogen-chloride-barrel"},
				{type = "unlock-recipe", recipe = "empty-hydrogen-chloride-barrel"},
			}},
			["acid-trigger"] = {name = "acid-trigger", research_trigger = {type = "craft-fluid", fluid = "hydrogen-chloride"}},
		},
		["fluid-turret"] = {
			["acidthrower-turret"] = {name = "acidthrower-turret", attack_parameters = {fluids = {
				{type = "hydrogen-chloride"}, {type = "sulfuric-acid"},
			}}},
		},
		["storage-tank"] = {
			["acid-tank"] = {name = "acid-tank", fluid_box = {filter = "hydrogen-chloride"}},
		},
		["assembling-machine"] = {
			["acid-plant"] = {name = "acid-plant", fluid_boxes = {{filter = "hydrogen-chloride"}, {filter = "water"}}},
		},
	}
	rawset(_G, "data", {raw = raw})
	return raw
end

local function names(entries)
	local list = {}
	for _, entry in ipairs(entries) do
		list[#list + 1] = entry.name
	end
	return table.concat(list, ",")
end

local function unlocks(technology)
	local list = {}
	for _, effect in ipairs(technology.effects) do
		list[#list + 1] = effect.recipe
	end
	return table.concat(list, ",")
end

local raw = world()
raw.recipe["fill-hydrogen-chloride-barrel-alt"] = recipe("fill-hydrogen-chloride-barrel-alt",
	{fluid("hydrogen-chloride", 50), item("barrel")}, {item("hydrogen-chloride-barrel")})
compat.data_final_fixes(fluid_merges)

-- Every chain takes K2's fluid.
check(names(raw.recipe["hydrogen-chloride"].results) == "kr-hydrogen-chloride", "Muria's recipe makes K2's fluid")
check(raw.recipe["hydrogen-chloride"].main_product == "kr-hydrogen-chloride", "and names it as the main product")
check(names(raw.recipe["casting-lead"].ingredients) == "kr-hydrogen-chloride,lead", "Muria's consumers take K2's fluid")
check(names(raw.recipe["kr-lithium-chloride"].ingredients) == "kr-hydrogen-chloride", "K2's consumers stay as they are")
check(raw["fluid-turret"]["acidthrower-turret"].attack_parameters.fluids[1].type == "kr-hydrogen-chloride",
	"the acid thrower fires K2's fluid")
check(raw["fluid-turret"]["acidthrower-turret"].attack_parameters.fluids[2].type == "sulfuric-acid",
	"the other ammo of the acid thrower stays")
check(raw["storage-tank"]["acid-tank"].fluid_box.filter == "kr-hydrogen-chloride", "a fluid box filter follows")
check(raw["assembling-machine"]["acid-plant"].fluid_boxes[1].filter == "kr-hydrogen-chloride", "fluid_boxes follow")
check(raw["assembling-machine"]["acid-plant"].fluid_boxes[2].filter == "water", "other filters stay")
check(raw.technology["acid-trigger"].research_trigger.fluid == "kr-hydrogen-chloride", "the research trigger follows")

-- Muria's fluid and what exists only for it are hidden, not renamed into second K2 barrels.
check(raw.fluid["hydrogen-chloride"].hidden and raw.fluid["hydrogen-chloride"].hidden_in_factoriopedia,
	"Muria's fluid is hidden")
check(not raw.fluid["kr-hydrogen-chloride"].hidden, "K2's fluid stays visible")
for _, name in ipairs({"hydrogen-chloride-barrel", "empty-hydrogen-chloride-barrel",
	"hydrogen-chloride-titanium-barrel-recycling", "hydrogen-chloride-flaring", "kr-burn-hydrogen-chloride",
	"maraxsis-fluid-void-hydrogen-chloride"}) do
	check(raw.recipe[name].hidden and raw.recipe[name].hidden_in_factoriopedia, name .. " is hidden")
end
check(names(raw.recipe["hydrogen-chloride-barrel"].ingredients) == "hydrogen-chloride,barrel",
	"the retired barrel is not turned into a second K2 barrel")
check(raw.item["hydrogen-chloride-barrel"].hidden and raw.item["hydrogen-chloride-titanium-barrel"].hidden,
	"the retired barrels are hidden")
check(raw.recipe["fill-hydrogen-chloride-barrel-alt"].hidden
	and names(raw.recipe["fill-hydrogen-chloride-barrel-alt"].ingredients) == "hydrogen-chloride,barrel",
	"a fill recipe with the barrel only in results is skipped by renaming and retired")
check(not raw.item["kr-hydrogen-chloride-barrel"].hidden, "K2's barrel stays")
check(not raw.recipe["kr-hydrogen-chloride-barrel"].hidden and not raw.recipe["kr-hydrogen-chloride-flaring"].hidden,
	"K2's barrel and flare recipes stay")
check(unlocks(raw.technology.acidworking) == "hydrogen-chloride", "acidworking no longer unlocks the retired barrels")

-- K2SO's hidden chlorine loses its leftover recipes too.
check(raw.recipe["chlorine-flaring"].hidden and raw.recipe["chlorine-outlet"].hidden, "chlorine's leftovers are hidden")

check(#logs == 3, "every change is logged, got " .. #logs)

-- Without Muria's fluid nothing is renamed, and without K2SO no leftovers are touched.
raw = world({Krastorio2 = "2.1.4"})
raw.fluid["hydrogen-chloride"] = nil
compat.data_final_fixes(fluid_merges)
check(names(raw.recipe["casting-lead"].ingredients) == "hydrogen-chloride,lead", "nothing is renamed without both fluids")
check(not raw.recipe["chlorine-flaring"].hidden, "without K2SO the chlorine recipes stay")
check(#logs == 0, "nothing is logged when nothing changes, got " .. #logs)

-- A retired fluid that some visible recipe still makes keeps its barrels and flare recipes.
raw = world()
raw.recipe["chlorine-from-salt"] = recipe("chlorine-from-salt", {item("lead")}, {fluid("chlorine")})
compat.data_final_fixes(fluid_merges)
check(not raw.recipe["chlorine-flaring"].hidden, "chlorine still made by a recipe keeps its flare recipe")

-- A recipe retired for an earlier fluid stops counting as the only producer of a later fluid.
raw = world()
raw.fluid.oxygen = {name = "oxygen", hidden = true}
raw.fluid["kr-oxygen"] = {name = "kr-oxygen"}
raw.item["chlorine-barrel"] = {name = "chlorine-barrel"}
raw.item["oxygen-barrel"] = {name = "oxygen-barrel"}
raw.recipe["chlorine-barrel-oxygen-maker"] = recipe("chlorine-barrel-oxygen-maker", {item("lead")}, {
	item("chlorine-barrel"), fluid("oxygen"), fluid("oxygen")
})
raw.recipe["oxygen-barrel"] = recipe("oxygen-barrel", {fluid("oxygen", 50), item("barrel")}, {item("oxygen-barrel")})
compat.data_final_fixes(fluid_merges)
check(raw.recipe["chlorine-barrel-oxygen-maker"].hidden, "the chlorine barrel recipe is retired first")
check(raw.fluid.oxygen.hidden and raw.recipe["oxygen-barrel"].hidden,
	"a now-hidden producer, even with a repeated fluid result, does not keep oxygen")
for _, line in ipairs(logs) do
	check(not line:find("oxygen is still made by chlorine-barrel-oxygen-maker", 1, true),
		"the earlier hidden recipe is not treated as an oxygen producer")
end

-- 248k's hydrogen and oxygen: its recipes already make K2's gases, its boiler pipes and burner take them now.
raw = world()
raw.fluid.fu_hydrogen = {name = "fu_hydrogen"}
raw.fluid.fu_oxygen = {name = "fu_oxygen"}
raw.fluid["kr-hydrogen"] = {name = "kr-hydrogen"}
raw.fluid["kr-oxygen"] = {name = "kr-oxygen"}
raw.item["fu_hydrogen-barrel"] = {name = "fu_hydrogen-barrel"}
raw.recipe.fu_boiler_hydrogen_oxygen = recipe("fu_boiler_hydrogen_oxygen", {fluid("water", 150)},
	{fluid("kr-hydrogen", 100), fluid("kr-oxygen", 50)}, {main_product = "kr-hydrogen"})
raw.recipe.fu_burn_oxygen = recipe("fu_burn_oxygen", {fluid("fu_oxygen", 60)}, {}, {hidden = true})
raw.recipe["fu_hydrogen-barrel"] = recipe("fu_hydrogen-barrel", {fluid("fu_hydrogen", 50), item("barrel")},
	{item("fu_hydrogen-barrel")})
raw.recipe["fu_oxygen-flaring"] = recipe("fu_oxygen-flaring", {fluid("fu_oxygen")}, {})
raw["assembling-machine"].fu_boiler = {name = "fu_boiler", fluid_boxes = {
	{filter = "water"}, {filter = "fu_hydrogen"}, {filter = "fu_oxygen"},
}}
raw["assembling-machine"].el_charger = {name = "el_charger", fluid_boxes = {
	{}, {filter = "fu_oxygen"}, {filter = "fu_hydrogen"}, {filter = "fu_hydrogen"},
}}
compat.data_final_fixes(fluid_merges)
local boiler = raw["assembling-machine"].fu_boiler.fluid_boxes
check(boiler[1].filter == "water" and boiler[2].filter == "kr-hydrogen" and boiler[3].filter == "kr-oxygen",
	"the 248k boiler's pipes let out K2's gases")
local charger = raw["assembling-machine"].el_charger.fluid_boxes
check(charger[2].filter == "kr-oxygen" and charger[3].filter == "kr-hydrogen" and charger[4].filter == "kr-hydrogen",
	"the 248k charger's pipes let out K2's gases")
check(names(raw.recipe.fu_burn_oxygen.ingredients) == "kr-oxygen", "the 248k burner takes K2's oxygen")
check(names(raw.recipe.fu_boiler_hydrogen_oxygen.results) == "kr-hydrogen,kr-oxygen", "248k's K2 recipes stay")
check(raw.fluid.fu_hydrogen.hidden and raw.fluid.fu_oxygen.hidden, "248k's gases are hidden")
check(raw.item["fu_hydrogen-barrel"].hidden and raw.recipe["fu_hydrogen-barrel"].hidden, "248k's barrels are hidden")
check(names(raw.recipe["fu_hydrogen-barrel"].ingredients) == "fu_hydrogen,barrel", "and not turned into K2's barrels")
check(raw.recipe["fu_oxygen-flaring"].hidden, "248k's oxygen flaring is hidden")

-- Drain mode keeps old full barrels usable, while disabling fills and deleting liquid-recovery recipes.
logs = {}
rawset(_G, "mods", {})
raw = {
	fluid = {
		["old-gas"] = {name = "old-gas"},
		["new-gas"] = {name = "new-gas"},
	},
	item = {
		["old-gas-barrel"] = {name = "old-gas-barrel"},
		["old-gas-titanium-barrel"] = {name = "old-gas-titanium-barrel"},
		barrel = {name = "barrel"},
		["titanium-barrel"] = {name = "titanium-barrel"},
		lead = {name = "lead"},
	},
	recipe = {
		["old-gas-barrel"] = recipe("old-gas-barrel", {fluid("old-gas", 100), item("barrel")},
			{item("old-gas-barrel")}, {enabled = true}),
		["empty-old-gas-barrel"] = recipe("empty-old-gas-barrel", {item("old-gas-barrel")},
			{fluid("old-gas", 100), item("barrel")}, {enabled = false, main_product = "old-gas"}),
		["old-gas-barrel-fluid-recovery"] = recipe("old-gas-barrel-fluid-recovery", {item("old-gas-barrel")},
			{fluid("old-gas", 25)}, {enabled = true, hidden = true, hidden_in_factoriopedia = true}),
		["old-gas-titanium-barrel"] = recipe("old-gas-titanium-barrel", {fluid("old-gas", 1000), item("titanium-barrel")},
			{item("old-gas-titanium-barrel")}, {enabled = true}),
		["empty-old-gas-titanium-barrel"] = recipe("empty-old-gas-titanium-barrel", {item("old-gas-titanium-barrel")},
			{fluid("old-gas", 1000), item("titanium-barrel")}, {enabled = true}),
		["old-gas-titanium-barrel-fluid-recovery"] = recipe("old-gas-titanium-barrel-fluid-recovery",
			{item("old-gas-titanium-barrel")}, {fluid("old-gas", 250)},
			{enabled = true, hidden = true, hidden_in_factoriopedia = true}),
		["old-gas-barrel-recycling"] = recipe("old-gas-barrel-recycling", {item("old-gas-barrel")}, {item("barrel")}),
		["old-gas-flaring"] = recipe("old-gas-flaring", {fluid("old-gas")}, {}, {enabled = false}),
		["new-gas-flaring"] = recipe("new-gas-flaring", {fluid("new-gas")}, {}),
	},
	technology = {
		barrels = {name = "barrels", effects = {
			{type = "unlock-recipe", recipe = "old-gas-barrel"},
			{type = "unlock-recipe", recipe = "empty-old-gas-barrel"},
			{type = "unlock-recipe", recipe = "old-gas-barrel-fluid-recovery"},
			{type = "change-recipe-productivity", recipe = "old-gas-barrel-fluid-recovery", change = 0.1},
			{type = "unlock-recipe", recipe = "old-gas-titanium-barrel"},
			{type = "unlock-recipe", recipe = "empty-old-gas-titanium-barrel"},
			{type = "unlock-recipe", recipe = "old-gas-titanium-barrel-fluid-recovery"},
			{type = "change-recipe-productivity", recipe = "old-gas-titanium-barrel-fluid-recovery", change = 0.1},
			{type = "unlock-recipe", recipe = "old-gas-barrel-recycling"},
			{type = "unlock-recipe", recipe = "old-gas-flaring"},
		}},
	},
	["assembling-machine"] = {
		old_recycler = {name = "old_recycler", fixed_recipe = "old-gas-barrel-fluid-recovery"},
		old_titanium_recycler = {name = "old_titanium_recycler", fixed_recipe = "old-gas-titanium-barrel-fluid-recovery"},
	},
}
rawset(_G, "data", {raw = raw})
compat.data_final_fixes({{from = "old-gas", to = "new-gas", barrels = "drain"}})

check(raw.fluid["old-gas"].hidden and raw.fluid["old-gas"].hidden_in_factoriopedia, "drained source fluid is hidden")
check(raw.item["old-gas-barrel"].hidden and raw.item["old-gas-titanium-barrel"].hidden,
	"both old barrel items are hidden")
for _, name in ipairs({"old-gas-barrel", "old-gas-titanium-barrel"}) do
	local fill = raw.recipe[name]
	check(fill.hidden and fill.hidden_in_factoriopedia and fill.enabled == false, name .. " is disabled and hidden")
end
for _, name in ipairs({"empty-old-gas-barrel", "empty-old-gas-titanium-barrel"}) do
	local drain_recipe = raw.recipe[name]
	local enabled = name:find("titanium", 1, true) ~= nil
	check(not drain_recipe.hidden and not drain_recipe.hidden_in_factoriopedia and drain_recipe.enabled == enabled,
		name .. " remains visible without changing its prior availability")
	check(drain_recipe.results[1].name == "new-gas", name .. " returns the shared fluid")
	check(drain_recipe.results[1].amount == (enabled and 1000 or 100), name .. " retains its original fluid volume")
end
check(raw.recipe["empty-old-gas-barrel"].main_product == "new-gas", "the drain main product follows the fluid rename")
check(raw.recipe["old-gas-barrel-fluid-recovery"] == nil
	and raw.recipe["old-gas-titanium-barrel-fluid-recovery"] == nil, "both recovery recipes are deleted")
check(raw.technology.barrels.effects[1].recipe == "empty-old-gas-barrel"
	and raw.technology.barrels.effects[2].recipe == "empty-old-gas-titanium-barrel",
	"drain unlocks remain while fill unlocks are removed")
check(raw.recipe["old-gas-barrel-recycling"].hidden and raw.recipe["old-gas-barrel-recycling"].enabled == false,
	"other barrel recipes are disabled and hidden")
	check(raw.recipe["old-gas-flaring"].hidden and raw.recipe["old-gas-flaring"].hidden_in_factoriopedia,
		"the source service recipe is hidden")
check(raw.recipe["new-gas-flaring"] and not raw.recipe["new-gas-flaring"].hidden,
	"the target service recipe remains visible")
local target_drain_log = false
for _, line in ipairs(logs) do
	if line:find("kept barrel drain recipe empty-old-gas-barrel for new-gas", 1, true) then
		target_drain_log = true
	end
end
check(target_drain_log, "the kept drain log names the target fluid")
check(raw.technology.barrels.effects[3] == nil and raw.technology.barrels.effects[4] == nil
	and raw.technology.barrels.effects[5] == nil and raw.technology.barrels.effects[6] == nil,
	"recovery, recycling and service links are removed")
check(raw["assembling-machine"].old_recycler.fixed_recipe == nil
	and raw["assembling-machine"].old_titanium_recycler.fixed_recipe == nil, "recovery fixed recipes are cleared")

-- The ESI uranium separation recipe follows the shared hexafluoride in every fluid reference.
logs = {}
local uranium_raw = {
	fluid = {
		["ei-uranium-hexafluorite"] = {name = "ei-uranium-hexafluorite"},
		["uranium-hexafluoride"] = {name = "uranium-hexafluoride"},
	},
	item = {},
	recipe = {
		["ei-seperate-uranium"] = recipe("ei-seperate-uranium", {fluid("ei-uranium-hexafluorite", 100)}, {
			fluid("ei-uranium-hexafluorite", 99), item("uranium-235"), item("uranium-238"),
		}),
	},
	technology = {},
}
rawset(_G, "mods", {})
rawset(_G, "data", {raw = uranium_raw})
compat.data_final_fixes({uranium_hexafluoride_pair})
check(uranium_raw.fluid["ei-uranium-hexafluorite"].hidden,
	"the ESI uranium hexafluoride is hidden after the merge")
check(uranium_raw.recipe["ei-seperate-uranium"].ingredients[1].name == "uranium-hexafluoride"
	and uranium_raw.recipe["ei-seperate-uranium"].results[1].name == "uranium-hexafluoride",
	"the ESI uranium separation recipe follows the shared fluid")

-- Merging a fluid into one the recipe already uses combines matching fluid ingredients and keeps differing limits.
raw = world()
raw.recipe["acid-equal"] = recipe("acid-equal", {
	{type = "fluid", name = "hydrogen-chloride", amount = 15, temperature = 100, ignored_by_stats = 5},
	{type = "fluid", name = "kr-hydrogen-chloride", amount = 25, temperature = 100},
}, {item("lead")})
raw.recipe["acid-different"] = recipe("acid-different", {
	{type = "fluid", name = "hydrogen-chloride", amount = 15, minimum_temperature = 100},
	{type = "fluid", name = "kr-hydrogen-chloride", amount = 25, minimum_temperature = 200},
}, {item("lead")})
compat.data_final_fixes({{from = "hydrogen-chloride", to = "kr-hydrogen-chloride"}})
check(#raw.recipe["acid-equal"].ingredients == 1
	and raw.recipe["acid-equal"].ingredients[1].name == "kr-hydrogen-chloride"
	and raw.recipe["acid-equal"].ingredients[1].amount == 40
	and raw.recipe["acid-equal"].ingredients[1].temperature == 100
	and raw.recipe["acid-equal"].ingredients[1].ignored_by_stats == 5,
	"matching fluid ingredients are summed into the first entry")
check(#raw.recipe["acid-different"].ingredients == 2
	and raw.recipe["acid-different"].ingredients[1].amount == 15
	and raw.recipe["acid-different"].ingredients[2].amount == 25,
	"fluid ingredients with differing temperature limits are kept separate")
local merged_fluid_log, kept_fluid_log = false, false
for _, line in ipairs(logs) do
	if line:find("acid-equal", 1, true) and line:find("kr-hydrogen-chloride", 1, true) then
		merged_fluid_log = true
	end
	if line:find("acid-different", 1, true) and line:find("keeps two entries", 1, true)
		and line:find("kr-hydrogen-chloride", 1, true) then
		kept_fluid_log = true
	end
end
check(merged_fluid_log, "merging duplicate fluid ingredients is logged with recipe and fluid")
check(kept_fluid_log, "keeping separate fluid entries is logged with recipe and fluid")

print("shared fluids: ok")
