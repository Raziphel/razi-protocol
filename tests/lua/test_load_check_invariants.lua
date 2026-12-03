---@diagnostic disable: missing-fields, need-check-nil, inject-field
-- The rules of tests/load/check-mod/invariants.lua on small worlds.
-- Run from the mod root with the library bootstrap: tests/run.sh
package.path = "./tests/load/check-mod/?.lua;" .. package.path

local function check(ok, message)
	if not ok then
		error(message, 2)
	end
end

local invariants = require("invariants")

local function item(name, extra)
	local prototype = { type = "item", name = name, stack_size = 50 }
	for key, value in pairs(extra or {}) do
		prototype[key] = value
	end
	return prototype
end

local function recipe(name, ingredients, results, extra)
	local prototype = { type = "recipe", name = name, ingredients = {}, results = {} }
	for _, ingredient in ipairs(ingredients) do
		prototype.ingredients[#prototype.ingredients + 1] = { type = "item", name = ingredient, amount = 1 }
	end
	for _, result in ipairs(results) do
		prototype.results[#prototype.results + 1] = { type = "item", name = result, amount = 1 }
	end
	for key, value in pairs(extra or {}) do
		prototype[key] = value
	end
	return prototype
end

local function contains(problems, text)
	for _, problem in ipairs(problems) do
		if string.find(problem, text, 1, true) then
			return true
		end
	end
	return false
end

-- K2: the recycler took the alternative recipe of the circuit.
local raw = {
	item = { circuit = item("circuit"), plate = item("plate"), cable = item("cable"), wafer = item("wafer"),
		gear = item("gear") },
	recipe = {
		circuit = recipe("circuit", { "plate", "cable" }, { "circuit" }),
		["circuit-from-wafer"] = recipe("circuit-from-wafer", { "wafer" }, { "circuit" }),
		["circuit-recycling"] = recipe("circuit-recycling", { "circuit" }, { "wafer" }, { category = "recycling" }),
		gear = recipe("gear", { "plate" }, { "gear" }),
		["gear-recycling"] = recipe("gear-recycling", { "gear" }, { "plate" }, { category = "recycling" }),
	},
}
local problems = {}
invariants.recycling(raw, {}, problems)
check(#problems == 1 and problems[1] == "circuit-recycling returns the ingredients of recipe circuit-from-wafer, "
	.. "not of recipe circuit", "a hijacked recycling recipe is found, a right one is not")
problems = {}
invariants.recycling(raw, { circuit = "accepted" }, problems)
check(#problems == 0, "an accepted item is skipped")

-- K3: copies keep the lists of their originals and may add their own.
raw = {
	["assembling-machine"] = {
		plant = { name = "plant", crafting_categories = { "a", "b" }, crafting_speed = 2,
			surface_conditions = { { property = "pressure", min = 10 } } },
		["harene-infused-plant"] = { name = "harene-infused-plant", crafting_categories = { "a", "own" },
			crafting_speed = 2,
			surface_conditions = { { property = "pressure", min = 10 }, { property = "harene", min = 1 } } },
		["bioluminescent-plant"] = { name = "bioluminescent-plant", crafting_categories = { "a", "b" },
			crafting_speed = 3,
			surface_conditions = { { property = "pressure", min = 3000 } } },
		extra = { name = "extra", crafting_categories = { "a", "b" } },
		["harene-infused-extra"] = { name = "harene-infused-extra", crafting_categories = { "a", "b", "own" } },
		speed = { name = "speed", crafting_speed = 1 },
		["harene-infused-speed"] = { name = "harene-infused-speed", crafting_speed = 2 },
		umr_crafting_entity = { name = "umr_crafting_entity", effect_receiver = { base_effect = { productivity = 0.5 } } },
		["bioluminescent-umr_crafting_entity"] = {
			name = "bioluminescent-umr_crafting_entity", effect_receiver = { base_effect = { productivity = 1 } },
		},
	},
	lab = {
		lab = { name = "lab", inputs = { "red" }, surface_conditions = { { property = "gravity", min = 1 } } },
		["harene-infused-lab"] = { name = "harene-infused-lab", inputs = { "red" } },
	},
	beacon = {
		["ribbonia-beacon"] = { name = "ribbonia-beacon", distribution_effectivity = 2 },
		["harene-infused-ribbonia-beacon"] = {
			name = "harene-infused-ribbonia-beacon", distribution_effectivity = 3,
		},
	},
	["rocket-silo"] = {
		silo = { name = "silo", crafting_speed = 1 },
		["bioluminescent-silo"] = { name = "bioluminescent-silo", crafting_speed = 2 },
		oversped = { name = "oversped", crafting_speed = 1 },
		["bioluminescent-oversped"] = { name = "bioluminescent-oversped", crafting_speed = 3 },
	},
	recipe = {
		plant = recipe("plant", {}, { "plant" }),
		["harene-infused-plant"] = recipe("harene-infused-plant", { "plant" }, { "harene-infused-plant" },
			{ surface_conditions = { { property = "harene", min = 1 } } }),
	},
}
problems = {}
invariants.copies(raw, {}, problems)
table.sort(problems)
check(#problems == 7, "copy differences are found: " .. table.concat(problems, " | "))
check(contains(problems,
	"assembling-machine harene-infused-plant has another crafting_categories than plant: lacks b"),
	"a missing category is named")
check(contains(problems, "harene-infused-extra has another crafting_categories than extra: adds own"),
	"an extra category is named")
check(contains(problems, "harene-infused-speed has another crafting_speed than speed"),
	"a changed Razi-scaled speed is found")
check(contains(problems,
	"harene-infused-ribbonia-beacon has another distribution_effectivity than ribbonia-beacon"),
	"a changed beacon effectivity is found")
check(contains(problems,
	"bioluminescent-umr_crafting_entity has another effect_receiver.base_effect than umr_crafting_entity"),
	"a changed base effect is found")
check(contains(problems, "bioluminescent-oversped has another crafting_speed than oversped"),
	"an invalid bioluminescent speed multiplier is found")
check(contains(problems, "lab harene-infused-lab has another surface_conditions than lab: lacks gravity 1..-"),
	"a lost surface condition is named")
problems = {}
invariants.copies(raw, { ["harene-infused-plant.crafting_categories"] = "accepted",
	["harene-infused-extra.crafting_categories"] = "accepted",
	["harene-infused-speed.crafting_speed"] = "accepted",
	["harene-infused-ribbonia-beacon.distribution_effectivity"] = "accepted",
	["bioluminescent-umr_crafting_entity.effect_receiver.base_effect"] = "accepted",
	["bioluminescent-oversped.crafting_speed"] = "accepted",
	["harene-infused-lab.surface_conditions"] = "accepted" }, problems)
check(#problems == 0, "accepted copies are skipped")

-- Nuclear Steps: a foundation tile without the train layer.
raw = {
	item = {
		foundation = item("foundation", { place_as_tile = { result = "foundation",
			condition = { layers = { empty_space = true } }, invert = true } }),
		concrete = item("concrete", { place_as_tile = { result = "concrete",
			condition = { layers = { water_tile = true } } } }),
		floor = item("floor", { place_as_tile = { result = "floor",
			condition = { layers = { empty_space = true } }, invert = true } }),
	},
	tile = {
		foundation = { name = "foundation", collision_mask = { layers = { ground_tile = true } } },
		concrete = { name = "concrete", collision_mask = { layers = { ground_tile = true } } },
		floor = { name = "floor", collision_mask = { layers = { forbid_space_train = true } } },
	},
}
problems = {}
invariants.space_train_tiles(raw, problems)
check(#problems == 1 and problems[1] == "tile foundation (placed by foundation on empty space) lets space trains in",
	"only the foundation without the layer is found")
check(not contains(invariants.check(raw, {}, {}), "lets space trains in"), "the tile rule runs only with nuclear-steps")
check(contains(invariants.check(raw, {}, { ["nuclear-steps"] = "0.4.3" }), "lets space trains in"),
	"the tile rule runs with nuclear-steps")

-- K4: items nothing makes.
raw = {
	item = {
		plate = item("plate"), ore = item("ore"), trophy = item("trophy"), secret = item("secret", { hidden = true }),
		locked = item("locked"), opened = item("opened"), ash = item("ash"), chunk = item("chunk"),
		scale = item("scale"), core = item("core"), remote = item("remote"),
	},
	unit = { worm = { name = "worm", loot = { { type = "item", name = "scale", amount = 1 } } } },
	shortcut = { ["give-remote"] = { name = "give-remote", item_to_spawn = "remote" } },
	["assembling-machine"] = { spire = { name = "spire", fixed_recipe = "spire-working" } },
	blueprint = { blueprint = { type = "blueprint", name = "blueprint", stack_size = 1 } },
	resource = { ore = { name = "ore", minable = { result = "ore" } } },
	tree = { tree = { name = "tree", minable = { results = { { type = "item", name = "ash", amount = 1 } } } } },
	["asteroid-chunk"] = { chunk = { name = "chunk" } },
	recipe = {
		plate = recipe("plate", { "ore" }, { "plate" }),
		locked = recipe("locked", { "plate" }, { "locked" }, { enabled = false }),
		opened = recipe("opened", { "plate" }, { "opened" }, { enabled = false }),
		["spire-working"] = recipe("spire-working", {}, { "core" }, { hidden = true }),
		["trophy-recycling"] = recipe("trophy-recycling", { "plate" }, { "trophy" }, { category = "recycling" }),
	},
	technology = {
		tech = { name = "tech", effects = { { type = "unlock-recipe", recipe = "opened" } } },
		gone = { name = "gone", hidden = true, effects = { { type = "unlock-recipe", recipe = "locked" } } },
	},
}
problems = {}
invariants.unobtainable(raw, {}, problems)
table.sort(problems)
check(#problems == 2, "two items have no source: " .. table.concat(problems, " | "))
check(contains(problems, "item locked is visible") and contains(problems, "item trophy is visible"),
	"a recipe locked behind a hidden technology and recycling are no source")
problems = {}
invariants.unobtainable(raw, { locked = "accepted", trophy = "accepted" }, problems)
check(#problems == 0, "accepted items are skipped")

-- Accepted check-mod findings are used; stale entries are returned for a notice, never as a problem.
local exception_raw = {
	item = {
		circuit = item("circuit"), plate = item("plate"), cable = item("cable"), wafer = item("wafer"),
		lost = item("lost"),
	},
	recipe = {
		circuit = recipe("circuit", { "plate", "cable" }, { "circuit" }),
		["circuit-from-wafer"] = recipe("circuit-from-wafer", { "wafer" }, { "circuit" }),
		["circuit-recycling"] = recipe("circuit-recycling", { "circuit" }, { "wafer" }, { category = "recycling" }),
		plate = recipe("plate", {}, { "plate" }),
		cable = recipe("cable", {}, { "cable" }),
		wafer = recipe("wafer", {}, { "wafer" }),
	},
	["assembling-machine"] = {
		plant = { name = "plant", crafting_categories = { "a", "b" } },
		["harene-infused-plant"] = { name = "harene-infused-plant", crafting_categories = { "a" } },
	},
}
local exception_problems, unused = invariants.check(exception_raw, {
	recycling = { circuit = "accepted", obsolete = "stale" },
	copies = {
		["harene-infused-plant.crafting_categories"] = "accepted",
		["harene-infused-gone.crafting_categories"] = "stale",
	},
	unobtainable = { lost = "accepted", obsolete = "stale" },
}, {})
check(#exception_problems == 0, "accepted exceptions do not fail check-mod")
check(type(unused) == "table" and #unused == 3, "unused exceptions are returned")
check(contains(unused, "recycling.obsolete") and contains(unused, "copies.harene-infused-gone.crafting_categories")
	and contains(unused, "unobtainable.obsolete"), "unused exceptions identify their group and name")

print("test_load_check_invariants: ok")
