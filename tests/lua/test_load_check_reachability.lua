---@diagnostic disable: missing-fields, need-check-nil, inject-field
-- Reachability analysis on small prototype sets: tests/load/check-mod/reachability.lua
package.path = "./tests/load/check-mod/?.lua;" .. package.path

local reachability = require("reachability")
local invariants = require("invariants")

local function check(ok, message)
	if not ok then error(message, 2) end
end

local function merge(target, extra)
	for key, value in pairs(extra or {}) do target[key] = value end
	return target
end

local function item(name, extra)
	return merge({ type = "item", name = name }, extra)
end

local function input(name, kind)
	return { type = kind or "item", name = name, amount = 1 }
end

local function recipe(name, ingredients, results, extra)
	return merge({ type = "recipe", name = name, ingredients = ingredients, results = results }, extra)
end

local function tech(extra)
	return merge({ unit = { ingredients = { { "science", 1 } } } }, extra)
end

local function triggered(trigger)
	return { research_trigger = trigger }
end

local function set_of(names)
	local set = {}
	for _, name in ipairs(names or {}) do set[name] = {} end
	return set
end

-- A character and one planet whose map has the entities of `on_map` and the tiles of `on_ground`.
local function world(prototypes, on_map, on_ground)
	return merge({
		character = { character = { crafting_categories = { "crafting" }, mining_categories = { "basic-solid" } } },
		planet = { world = { map_gen_settings = { autoplace_settings = {
			entity = { settings = set_of(on_map) }, tile = { settings = set_of(on_ground) } } } } },
	}, prototypes)
end

-- A world where the technology "end" can be researched.
local function base()
	return world({
		item = { ore = item("ore"), science = item("science"), ["lab-item"] = item("lab-item", { place_result = "lab" }) },
		resource = { ore = { name = "ore", minable = { result = "ore" }, autoplace = { control = "ore" } } },
		recipe = {
			lab = recipe("lab", {}, { input("lab-item") }),
			science = recipe("science", { input("ore") }, { input("science") }),
		},
		lab = { lab = { name = "lab", inputs = { "science" } } },
		technology = { ["end"] = tech() },
	}, { "ore" })
end

local function findings(raw, ends, exceptions, used)
	return reachability.check(raw, reachability.compute(raw, {}), ends or { "end" }, exceptions, used)
end

local function only(raw, expected, message)
	local result = findings(raw)
	check(#result == 1 and string.find(result[1], expected, 1, true),
		message .. ": " .. table.concat(result, " | "))
end

local function researched(raw, name)
	return reachability.compute(raw, {}).technologies[name or "end"] == true
end

local computed = reachability.compute(base(), {})
check(#findings(base()) == 0 and computed.technologies["end"], "a reachable world completes its end technology")

-- what stops the way, several technologies below the ends
local raw = base()
raw.technology = {
	["end"] = tech({ prerequisites = { "mid" } }),
	["other-end"] = tech({ prerequisites = { "root" } }),
	mid = tech({ prerequisites = { "root" } }),
	root = { unit = { ingredients = { { "rare-science", 1 } } } },
}
local result = findings(raw, { "end", "other-end" })
check(#result == 1 and result[1]:find("^root: science pack rare%-science has no recipe$"),
	"a blocked ancestor is the one message for every end above it: " .. table.concat(result, " | "))
local used = {}
check(#findings(raw, { "end" }, { root = "reason" }, used) == 0 and used.root, "an exception names the root technology")
used = {}
check(#findings(raw, { "end" }, { ["end"] = "reason" }, used) == 1 and not used["end"],
	"an exception of a technology above the root stops nothing")

raw = base()
raw.technology = { ["end"] = tech({ prerequisites = { "mid" } }), mid = tech({ prerequisites = { "ghost" } }) }
result = findings(raw)
check(#result == 1 and result[1] == "mid: prerequisite ghost does not exist",
	"a missing prerequisite deep in the tree is reported: " .. table.concat(result, " | "))

raw = base()
raw.technology = {
	["end"] = tech({ prerequisites = { "c" } }),
	c = tech({ prerequisites = { "b" } }),
	b = tech({ prerequisites = { "c" } }),
}
only(raw, "b: prerequisite cycle without a way in: b, c", "a cycle is one message for its first technology")
used = {}
check(#findings(raw, { "end" }, { b = "reason" }, used) == 0 and used.b, "an exception stops the cycle message")
raw.technology.c.prerequisites = { "b", "root" }
raw.technology.root = tech({ enabled = false })
only(raw, "root: technology is disabled", "a cycle that waits for a root leaves the root as the message")

-- end technologies
raw = base()
raw.technology["end"].enabled = false
result = findings(raw, { "gone", "end", "also-gone" })
check(#result == 3 and result[1] == "also-gone: end technology does not exist"
	and result[2] == "end: technology is disabled" and result[3] == "gone: end technology does not exist",
	"a missing end technology is reported and the others are checked: " .. table.concat(result, " | "))

-- research triggers
local function trigger_world(trigger, prototypes, on_map, on_ground)
	local value = world(prototypes, on_map, on_ground)
	value.technology = { ["end"] = triggered(trigger) }
	return value
end

local craft_stone = { type = "craft-item", item = "stone" }
local stone_resource = { stone = { minable = { results = { input("stone") } } } }
check(researched(trigger_world(craft_stone, { resource = stone_resource }, { "stone" })),
	"craft-item counts an item mined from a resource")
raw = trigger_world(craft_stone, { ["simple-entity"] = { rock = { minable = { results = { input("stone") } } } } },
	{ "rock" })
check(reachability.compute(raw, {}).items.stone and not researched(raw),
	"craft-item does not count an item from a tree or a rock")

local drill = { drill = { resource_categories = { "hard" } } }
local hard_stone = { stone = { category = "hard", minable = { result = "stone" } } }
check(researched(trigger_world(craft_stone, { resource = hard_stone, ["mining-drill"] = drill }, { "stone", "drill" })),
	"craft-item counts an item mined by a drill that stands on the map")
check(not researched(trigger_world(craft_stone, { resource = hard_stone, ["mining-drill"] = drill }, { "stone" })),
	"a resource of another category needs its drill")

local craft_water = { type = "craft-fluid", fluid = "water" }
local water_tile = { water = { fluid = "water" } }
check(researched(trigger_world(craft_water, { tile = water_tile, ["offshore-pump"] = { offshore = {} } },
	{ "offshore" }, { "water" })), "craft-fluid counts what an offshore pump takes from a tile")
check(researched(trigger_world(craft_water, {
	resource = { spring = { category = "hard", minable = { results = { input("water", "fluid") } } } },
	["mining-drill"] = drill,
}, { "spring", "drill" })), "craft-fluid counts a fluid mined from a resource")
check(researched(trigger_world(craft_water, { recipe = { water = recipe("water", {}, { input("water", "fluid") },
	{ categories = { "chemistry" } }) },
	["assembling-machine"] = { plant = { crafting_categories = { "chemistry" },
		fluid_boxes = { { production_type = "output" } } } } }, { "plant" })),
	"craft-fluid counts the product of a working recipe")

local mine_dummy = { type = "mine-entity", entities = { "dummy-ore" } }
local two_ores = { ore = { minable = { result = "stone" } }, ["dummy-ore"] = { minable = { result = "stone" } } }
check(researched(trigger_world(mine_dummy, { resource = two_ores }, { "ore" })),
	"mine-entity counts another resource with the same product")
check(not researched(trigger_world(mine_dummy, { resource = two_ores })),
	"mine-entity needs that other resource to be mined")
check(not researched(trigger_world({ type = "mine-entity", entities = { "boulder" } }, {
	resource = stone_resource,
	["simple-entity"] = { boulder = { minable = { results = { input("stone") } } } },
}, { "stone" })), "a target that is no resource needs the entity itself")
check(researched(trigger_world({ type = "mine-entity", entities = { "gone", { name = "rock" } } }, {}, { "rock" })),
	"mine-entity accepts a list and any available entity")

check(researched(trigger_world({ type = "build-entity", entity = { name = "digger" } }, {
	item = { part = item("part") },
	recipe = { part = recipe("part", {}, { input("part") }) },
	["mining-drill"] = { digger = { placeable_by = { item = "part", count = 1 } } },
})), "build-entity counts an entity that placeable_by builds")

raw = base()
raw.technology["end"].research_trigger = { type = "craft-item", item = "nothing" }
check(not researched(raw), "a technology with a trigger ignores its unit")
raw = base()
raw.technology["end"] = tech({ unit = { ingredients = { { "rare-science", 1 } } },
	research_trigger = { type = "craft-item", item = "science" } })
check(researched(raw), "a completed trigger needs no science pack")

check(researched(trigger_world({ type = "send-item-to-orbit" })), "other trigger types are treated as completable")
check(researched(trigger_world({ type = "scripted" })), "a scripted trigger is assumed, not validated")

-- the recipe is checked before the rock is mined: what only mining gives must start another pass
computed = reachability.compute(world({
	["simple-entity"] = { rock = { minable = { result = "ore" } } },
	recipe = { plate = recipe("plate", { input("ore") }, { input("plate") }) },
}, { "rock" }), {})
check(computed.items.plate, "a mined item opens a recipe")

-- hidden recipes
local function hidden_world(machine_type, extra)
	local value = world({ recipe = { yeet = recipe("yeet", {}, { input("thing") }, merge({ hidden = true }, extra)) } },
		{ "machine" })
	if machine_type then
		value[machine_type] = { machine = { crafting_categories = { "crafting" } } }
		value.character.character.crafting_categories = {}
	end
	return reachability.compute(value, {}).recipes.yeet == true
end
check(hidden_world("furnace"), "a furnace runs a hidden recipe")
check(not hidden_world("furnace", { enabled = false }), "a furnace does not run a locked hidden recipe")
check(not hidden_world("assembling-machine"), "an assembling machine does not run a hidden recipe")
check(not hidden_world("rocket-silo"), "a rocket silo does not run a hidden recipe")
check(not hidden_world(nil), "a hidden recipe is not crafted by hand")

-- sources
local function rock(...)
	local results = {}
	for index, name in ipairs({ ... }) do results[index] = input(name) end
	return { rock = { minable = { results = results } } }
end

computed = reachability.compute(world({
	["simple-entity"] = rock("seed"),
	item = { seed = item("seed", { plant_result = "bush" }) },
	plant = { bush = { minable = { result = "fruit" } } },
}, { "rock" }), {})
check(computed.entities.bush and computed.items.fruit, "plant_result is an entity that can be harvested")

computed = reachability.compute(world({
	["simple-entity"] = rock("part"),
	["mining-drill"] = { digger = { placeable_by = { item = "part", count = 1 } } },
	inserter = { arm = { placeable_by = { { item = "gear", count = 1 }, { item = "part", count = 1 } } } },
}, { "rock" }), {})
check(computed.entities.digger, "placeable_by with one item places the entity")
check(computed.entities.arm, "placeable_by with a list places the entity")

computed = reachability.compute(world({
	["assembling-machine"] = { stabilizer = { crafting_categories = { "warp" } } },
	recipe = { warp = recipe("warp", {}, { input("cell") }, { categories = { "warp" } }) },
}, { "stabilizer" }), {})
check(computed.items.cell, "a machine that stands on the map works without an item")

computed = reachability.compute(world({
	["segmented-unit"] = { worm = { corpse = "worm-corpse" }, snake = { corpse = { "snake-corpse" } } },
	["simple-entity"] = {
		["worm-corpse"] = { minable = { result = "pod" } },
		["snake-corpse"] = { minable = { result = "skin" } },
	},
	planet = { world = { map_gen_settings = { territory_settings = { units = { "worm", "snake" } } } } },
}), {})
check(computed.entities.worm and computed.entities.snake, "territory units are on the planet")
check(computed.items.pod, "a corpse given as a name can be mined")
check(computed.items.skin, "a corpse given in a list can be mined")

local spawner = { ["unit-spawner"] = { nest = { result_units = {
	{ "biter", { { 0, 1 } } }, { unit = "spitter", spawn_points = {} } } } } }
computed = reachability.compute(world(spawner, { "nest" }), {})
check(computed.entities.biter, "a spawner gives the units of the positional form")
check(computed.entities.spitter, "a spawner gives the units of the named form")
check(not reachability.compute(world(spawner), {}).entities.biter, "a spawner that is nowhere gives nothing")

computed = reachability.compute(world({
	["simple-entity"] = rock("platform"),
	item = { platform = item("platform", { place_as_tile = { result = "deck" } }) },
}, { "rock" }), {})
check(computed.tiles.deck, "an item places its tile")

local function water_from(pump_type)
	return reachability.compute(world({ tile = water_tile, [pump_type] = { machine = {} } }, { "machine" }, { "water" }),
		{}).fluids.water == true
end
check(water_from("offshore-pump"), "an offshore pump takes the fluid of a tile")
check(not water_from("pump"), "a pump does not take the fluid of a tile")

computed = reachability.compute(world({
	["simple-entity"] = rock("gadget"),
	["kind-of-a-later-version"] = { gadget = { place_result = "device" } },
}, { "rock" }), {})
check(computed.entities.device, "an item of any prototype type places its entity")

computed = reachability.compute(world({
	["simple-entity"] = rock("food", "fuel", "satellite"),
	item = {
		food = item("food", { spoil_result = "rot" }),
		fuel = item("fuel", { burnt_result = "ash" }),
		satellite = item("satellite", { rocket_launch_products = { input("data") } }),
	},
	["rocket-silo"] = { silo = {} },
	["asteroid-collector"] = { collector = {} },
	["asteroid-chunk"] = { chunk = { minable = { result = "gravel" } } },
	boiler = { boiler = { fluid_box = { filter = "water" }, output_fluid_box = { filter = "steam" } } },
	["fusion-reactor"] = { reactor = {
		input_fluid_box = { filter = "steam" }, output_fluid_box = { filter = "plasma" } } },
	["offshore-pump"] = { offshore = {} },
	tile = water_tile,
}, { "rock", "silo", "collector", "boiler", "reactor", "offshore" }, { "water" }), {})
check(computed.items.rot and computed.items.ash, "spoil and burnt results")
check(computed.items.data and computed.items.gravel, "rocket launch products and asteroid chunks")
check(computed.fluids.steam and computed.fluids.plasma, "boiler and fusion reactor outputs")

-- machine choice
computed = reachability.compute(world({
	recipe = { two = recipe("two", {}, { input("thing") }, { categories = { "other", "crafting" } }) },
}), {})
check(computed.items.thing, "hand crafting accepts any category of a recipe")

local function limited(ingredients, ports)
	return reachability.compute(world({
		["simple-entity"] = rock("a", "b"),
		tile = water_tile,
		["offshore-pump"] = { offshore = {} },
		["assembling-machine"] = { machine = { crafting_categories = { "chemistry" }, ingredient_count = 1,
			fluid_boxes = ports or { { production_type = "input" } } } },
		recipe = { mix = recipe("mix", ingredients, { input("mixed") }, { categories = { "chemistry" } }) },
	}, { "rock", "offshore", "machine" }, { "water" }), {}).items.mixed == true
end
check(limited({ input("a"), input("water", "fluid") }), "ingredient_count does not count fluids")
check(not limited({ input("a"), input("b") }), "ingredient_count limits the item ingredients")
check(not limited({ input("water", "fluid") }, {}), "a fluid ingredient needs a fluid input")
check(not limited({ input("water", "fluid") }, { {} }), "a fluid box without a production_type is no input")

-- a machine with a fixed recipe
raw = base()
raw.recipe.science.categories = { "smelting" }
raw["assembling-machine"] = { smelter = { crafting_categories = { "smelting" }, fixed_recipe = "other" } }
raw.planet.world.map_gen_settings.autoplace_settings.entity.settings = set_of({ "ore", "lab", "smelter" })
only(raw, "end: science pack science; science (no machine for smelting)",
	"a fixed-recipe machine does not open its category")
raw["assembling-machine"].smelter.fixed_recipe = nil
check(#findings(raw) == 0 and researched(raw), "the same machine without a fixed recipe opens it")
raw["assembling-machine"].smelter.fixed_recipe = "science"
raw.recipe.science.enabled, raw.recipe.science.hidden = false, true
check(researched(raw), "a disabled fixed recipe works in its available machine")

-- what scripts create
---@type {kind: string, name: string, reason: string}[]
local sources = {
	{ kind = "entity", name = "relic", reason = "test" }, { kind = "tile", name = "lava", reason = "test" },
	{ kind = "fluid", name = "light", reason = "test" }, { kind = "item", name = "chunk", reason = "test" },
	{ kind = "item", name = "kit", reason = "test" },
}
raw = world({
	["simple-entity"] = { relic = { minable = { result = "shard" } } },
	tile = { lava = {} },
	fluid = { light = {} },
	item = { chunk = item("chunk") },
	tool = { kit = { stack_size = 1 } },
	technology = { ["end"] = triggered({ type = "craft-item", item = "chunk" }) },
})
computed = reachability.compute(raw, {}, sources)
check(computed.entities.relic and computed.items.shard, "a script source adds an entity")
check(computed.tiles.lava, "a script source adds a tile")
check(computed.fluids.light, "a script source adds a fluid")
check(computed.items.chunk and computed.items.kit, "a script source adds an item of any type")
check(computed.technologies["end"], "a script item counts for craft-item")
local active, unused = reachability.active_script_sources(raw, sources)
check(#active == 5 and #unused == 0, "every source with a prototype is active")
active, unused = reachability.active_script_sources(world({ item = { relic = item("relic") } }), sources)
check(#active == 0 and table.concat(unused, ",") == "chunk,kit,lava,light,relic",
	"a source without a prototype of its kind is unused: " .. table.concat(unused, ","))
computed = reachability.compute(world(), {}, sources)
check(not computed.items.chunk and not computed.entities.relic, "a source without a prototype adds nothing")

-- technologies and recipes: reasons
raw = base()
raw.technology["end"].enabled = false
only(raw, "end: technology is disabled", "a disabled technology")
check(reachability.compute(raw, { ["end"] = "reason" }).technologies["end"], "a script researches a disabled technology")
raw = base()
raw.technology["end"].hidden = true
only(raw, "end: technology is hidden", "a hidden technology")

raw = base()
raw.recipe.science.enabled = false
only(raw, "science (locked, no technology unlocks it)", "a recipe that nothing unlocks")
for _, name in ipairs({ "t4", "t2", "t3", "t1" }) do
	raw.technology[name] = tech({ hidden = true, effects = { { type = "unlock-recipe", recipe = "science" } } })
end
only(raw, "science (locked, unlocked by t1, t2, t3)", "a locked recipe names three technologies")
raw.technology.t1.hidden = false
raw.technology.t1.unit = { ingredients = {} }
check(researched(raw), "a researched technology opens its recipe")

raw = base()
raw.recipe.science.hidden = true
only(raw, "science (hidden recipe)", "a hidden recipe")
raw = base()
raw.recipe.science.categories = { "smelting", "kiln" }
only(raw, "science (no machine for smelting/kiln)", "an open recipe without a machine")
raw = base()
raw.recipe.science.ingredients = { input("ore"), input("gone") }
only(raw, "science (needs gone)", "the first missing ingredient")
raw = base()
raw.technology["end"] = triggered({ type = "craft-item", item = "science" })
raw.recipe.science.enabled = false
only(raw, "research_trigger craft-item needs science; science (locked, no technology unlocks it)",
	"a trigger target names its recipes")

raw = base()
raw.recipe.science.hide_from_player_crafting = true
only(raw, "science (no machine for crafting)", "hide_from_player_crafting prevents hand crafting")

raw = base()
raw.planet.world.map_gen_settings.autoplace_settings.entity.settings = {}
check(not reachability.compute(raw, {}).items.ore, "an autoplace resource absent from every planet is not a source")

raw = base()
raw.resource.ore.minable.required_fluid = "water"
check(not reachability.compute(raw, {}).items.ore, "a resource requiring unavailable fluid cannot be mined")

raw = base()
raw.recipe.a = recipe("a", { input("b") }, { input("a") })
raw.recipe.b = recipe("b", { input("a") }, { input("b") })
computed = reachability.compute(raw, {})
check(not computed.items.a and not computed.items.b, "a recipe cycle without an outside input stays unavailable")

raw = base()
raw.lab.lab.inputs = { "other-science" }
only(raw, "end: no accessible lab accepts all science packs", "a lab must accept every pack")

-- script-researched exceptions
local script_researched = { script_researched = { scripted = "test" } }
check(not invariants.active_script_researched(script_researched, {}).scripted,
	"inactive script-researched exceptions are not applied")
check(invariants.active_script_researched(script_researched, { lignumis = "1.0.0" }).scripted == "test",
	"Lignumis activates script-researched exceptions")
check(not invariants.active_script_researched(script_researched,
	{ lignumis = "1.0.0", ["space-is-fake"] = "1.0.0" }).scripted,
	"space-is-fake disables Lignumis script-researched exceptions")

-- the list of end technologies that the data stage of the check mod passes
local function notices(final_technology)
	local lines = {}
	local test_require = require
	local stubbed = {
		invariants = {
			check = function() return {}, {}, {} end,
			active_script_researched = function() return {} end,
			asteroid_levels = function() end,
			exchanges = function() end,
			self_consumption = function() end,
			journal_order = function() end,
		},
		exceptions = {},
		["__razi-protocol__/prototypes/world/systems/optional_worlds"] = { final_technology = final_technology },
		["__razi-protocol__/lib/difficulty/asteroids"] = { prepare_routes = function() end, route_level = function() return 10 end },
		["__razi-protocol__/prototypes/world/asteroids/huge_asteroid_gate"] = {
			minimum_level = 9, orbit_levels = {}, more_asteroids_size = {}, is_huge = function() return false end,
			before_railgun_on_crucible_path = function() return false end, orbit_level = function() return 10 end,
		},
		["__razi-protocol__/lib/difficulty/presets"] = { effective = function() return "balanced" end },
		["__razi-protocol__/prototypes/industry/exchanges/exchange_rules"] = {},
		["__razi-protocol__/prototypes/industry/exchanges/modded_planet_exchanges"] = { rules = {} },
		["__razi-protocol__/prototypes/industry/exchanges/first_frontier_industry"] = { rules = {} },
		["__razi-protocol__/prototypes/industry/components/network_premium"] = {},
		["__razi-protocol__/scripts/journal/data"] = { quests = {}, chapters = {} },
	}
	for name, module in pairs(stubbed) do package.loaded[name] = module end
	rawset(_G, "require", function(name)
		if name == "invariants" or name == "exceptions" or name == "reachability" then
			return test_require(name)
		end
		if name:match("^__razi%-protocol__/") then return assert(package.loaded[name], "missing Razi stub " .. name) end
		error("unexpected require from load check: " .. name, 2)
	end)
	rawset(_G, "data", { raw = { technology = {} } })
	rawset(_G, "mods", { base = "2.1.28" })
	rawset(_G, "log", function(line)
		lines[#lines + 1] = line:match("^razi%-load%-check: notice (.*)$")
	end)
	dofile("tests/load/check-mod/data-final-fixes.lua")
	rawset(_G, "require", test_require)
	return table.concat(lines, " | ")
end

local two_ends = "razi-convergence-ignition: end technology does not exist | "
	.. "razi-intergalactic-transceiver-signal: end technology does not exist"
local text = notices(nil)
check(text == "optional_worlds.final_technology is not set | " .. two_ends,
	"an unset final technology is one notice and the other ends are checked: " .. text)
text = notices("zz-final")
check(text == two_ends .. " | zz-final: end technology does not exist", "a final technology that is missing: " .. text)

return true
