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

local function technology(name, packs, extra)
	local prototype = { name = name, unit = { ingredients = {} }, effects = {} }
	for _, pack in ipairs(packs) do
		prototype.unit.ingredients[#prototype.unit.ingredients + 1] = { name = pack, amount = 1 }
	end
	for key, value in pairs(extra or {}) do
		prototype[key] = value
	end
	return prototype
end

-- K5: the lab takes all research packs and a player can craft its item before the research.
local lab_raw = {
	lab = { lab = { name = "lab", inputs = { "a", "b" } } },
	item = { lab_item = item("lab_item", { place_result = "lab" }) },
	recipe = { lab_item = recipe("lab_item", {}, { "lab_item" }) },
	technology = { research = technology("research", { "a", "b" }) },
}
problems = {}
invariants.labs(lab_raw, {}, problems)
check(#problems == 0, "a visible lab made before the research takes all of its packs")

lab_raw.technology.wrong_packs = technology("wrong_packs", { "a", "c" })
problems = {}
invariants.labs(lab_raw, {}, problems)
check(#problems == 1 and problems[1] == "wrong_packs: no lab built before it takes all of a, c",
	"a lab missing one research pack is found")

local hidden_lab_raw = {
	lab = { lab = { name = "lab", hidden = true, inputs = { "a" } } },
	item = { lab_item = item("lab_item", { place_result = "lab" }) },
	recipe = { lab_item = recipe("lab_item", {}, { "lab_item" }) },
	technology = { research = technology("research", { "a" }) },
}
problems = {}
invariants.labs(hidden_lab_raw, {}, problems)
check(#problems == 1 and contains(problems, "research: no lab built before it takes all of a"),
	"a hidden lab is not a research option")

local unplaceable_lab_raw = {
	lab = { lab = { name = "lab", inputs = { "a" } } },
	recipe = { lab_item = recipe("lab_item", {}, { "lab_item" }) },
	technology = { research = technology("research", { "a" }) },
}
problems = {}
invariants.labs(unplaceable_lab_raw, {}, problems)
check(#problems == 1 and contains(problems, "research: no lab built before it takes all of a"),
	"a lab without a placeable item is not a research option")

local self_locked_lab_raw = {
	lab = { lab = { name = "lab", inputs = { "a" } } },
	item = { lab_item = item("lab_item", { place_result = "lab" }) },
	recipe = { lab_item = recipe("lab_item", {}, { "lab_item" }, { enabled = false }) },
	technology = { research = technology("research", { "a" }, {
		effects = { { type = "unlock-recipe", recipe = "lab_item" } },
	}) },
}
problems = {}
invariants.labs(self_locked_lab_raw, {}, problems)
check(#problems == 1 and contains(problems, "research: no lab built before it takes all of a"),
	"a lab item unlocked by the research itself is too late")

local skipped_labs_raw = {
	technology = {
		hidden = technology("hidden", { "a" }, { hidden = true }),
		triggered = technology("triggered", { "b" }, { research_trigger = { type = "mine-entity" } }),
	},
}
problems = {}
invariants.labs(skipped_labs_raw, {}, problems)
check(#problems == 0, "hidden and research-trigger technologies are not checked")

local used_lab_exception = {}
problems = {}
invariants.labs(unplaceable_lab_raw, { research = "placed by script" }, problems, used_lab_exception)
check(#problems == 0 and used_lab_exception.research, "a lab exception is accepted and marked used")

-- K6: an earlier technology or an initially enabled recipe can provide each research pack.
local pack_order_raw = {
	recipe = {
		make_p = recipe("make_p", {}, { "p" }, { enabled = false }),
		make_self = recipe("make_self", {}, { "self-pack" }, { enabled = false }),
		make_late = recipe("make_late", {}, { "late-pack" }, { enabled = false }),
		make_start = recipe("make_start", {}, { "start-pack" }),
		make_trigger = recipe("make_trigger", {}, { "trigger-pack" }, { enabled = false }),
		make_recycling = recipe("make_recycling", {}, { "recycled-pack" }, { category = "recycling" }),
		make_multi_p = recipe("make_multi_p", {}, { "multi-p" }, { enabled = false }),
	},
	technology = {
		t0 = technology("t0", {}, { effects = { { type = "unlock-recipe", recipe = "make_p" } } }),
		t1 = technology("t1", { "p" }, { prerequisites = { "t0" } }),
		self = technology("self", { "self-pack" }, {
			effects = { { type = "unlock-recipe", recipe = "make_self" } },
		}),
		late = technology("late", { "late-pack" }),
		late_child = technology("late_child", {}, {
			prerequisites = { "late" },
			effects = { { type = "unlock-recipe", recipe = "make_late" } },
		}),
		start = technology("start", { "start-pack" }),
		trigger_source = {
			name = "trigger_source", research_trigger = { type = "mine-entity" },
			effects = { { type = "unlock-recipe", recipe = "make_trigger" } },
		},
		trigger_target = technology("trigger_target", { "trigger-pack" }),
		recycling = technology("recycling", { "recycled-pack" }),
		multi = technology("multi", { "multi-p", "multi-q" }),
		skipped_trigger = technology("skipped_trigger", { "ignored-pack" }, {
			research_trigger = { type = "mine-entity" },
		}),
	},
}
problems = {}
invariants.pack_order(pack_order_raw, {}, problems)
check(#problems == 5, "K6 finds self, descendant, recycling-only and missing packs: " .. table.concat(problems, " | "))
check(contains(problems, "self/self-pack: no recipe of the pack before it"), "a recipe unlocked by its own research is late")
check(contains(problems, "late/late-pack: no recipe of the pack before it"),
	"a recipe unlocked by a descendant research is late")
check(contains(problems, "recycling/recycled-pack: no recipe of the pack before it"),
	"a recycling recipe does not provide a research pack")
check(contains(problems, "multi/multi-q: no recipe of the pack before it"), "each pack is checked separately")
check(not contains(problems, "t1/p:") and not contains(problems, "start/start-pack:")
	and not contains(problems, "trigger_target/trigger-pack:"),
	"earlier, initially enabled and research-trigger unlockers are allowed")
check(not contains(problems, "skipped_trigger/ignored-pack:"), "research-trigger technologies are not checked")

local used_pack_exception = {}
problems = {}
invariants.pack_order(pack_order_raw, { ["multi/multi-p"] = "provided by a script" }, problems, used_pack_exception)
check(#problems == 4 and not contains(problems, "multi/multi-p:") and used_pack_exception["multi/multi-p"],
	"a pack exception does not hide a finding for another pack")

local function harvest_world(options)
	options = options or {}
	local target_effects = {}
	if options.seed_unlocked_by_target then
		target_effects[#target_effects + 1] = { type = "unlock-recipe", recipe = "seed" }
	end
	if options.tower_unlocked_by_target then
		target_effects[#target_effects + 1] = { type = "unlock-recipe", recipe = "tower-item" }
	end
	local seed_recipe = recipe("seed", {}, { "seed" })
	local tower_recipe = recipe("tower-item", {}, { "tower-item" })
	if options.seed_unlocked_by_target then
		seed_recipe.enabled = false
	end
	if options.tower_unlocked_by_target then
		tower_recipe.enabled = false
	end
	return {
		plant = { crop = { minable = { results = { { type = "item", name = options.harvest or "pack" } } } } },
		["agricultural-tower"] = {
			tower = { hidden = options.tower_hidden, accepted_seeds = options.accepted_seeds },
		},
		item = {
			seed = item("seed", { plant_result = "crop" }),
			["tower-item"] = item("tower-item", { place_result = "tower" }),
		},
		recipe = {
			seed = seed_recipe,
			["tower-item"] = tower_recipe,
		},
		technology = { target = technology("target", { "pack" }, { effects = target_effects }) },
	}
end

local harvest_problems = {}
invariants.pack_order(harvest_world({ accepted_seeds = { "seed" } }), {}, harvest_problems)
check(#harvest_problems == 0, "an earlier seed and tower recipe make the plant's harvest available as a pack")
harvest_problems = {}
invariants.pack_order(harvest_world(), {}, harvest_problems)
check(#harvest_problems == 0, "a tower with no accepted_seeds list accepts the seed")

local harvest_rejections = {
	{ options = { seed_unlocked_by_target = true }, reason = "the seed recipe unlocked by the target is too late" },
	{ options = { tower_unlocked_by_target = true }, reason = "the tower recipe unlocked by the target is too late" },
	{ options = { accepted_seeds = { "other-seed" } }, reason = "a tower that rejects the seed cannot provide the harvest" },
	{ options = { tower_hidden = true }, reason = "a hidden tower cannot provide the harvest" },
	{ options = { harvest = "other-pack" }, reason = "a plant yielding another item does not provide the pack" },
}
for _, rejection in ipairs(harvest_rejections) do
	harvest_problems = {}
	invariants.pack_order(harvest_world(rejection.options), {}, harvest_problems)
	check(#harvest_problems == 1 and contains(harvest_problems, "target/pack: no recipe of the pack before it"),
		rejection.reason .. ": " .. table.concat(harvest_problems, " | "))
end

-- Lignumis disables automation-science-pack in data and researches it from a script after leaving the moon.
local function script_researched_world(options)
	options = options or {}
	local unlocker = technology("automation-science-pack", {}, {
		enabled = options.enabled,
		prerequisites = options.prerequisites or {},
		effects = { { type = "unlock-recipe", recipe = "make_script_pack" } },
	})
	if options.enabled == nil then
		unlocker.enabled = false
	end
	return {
		item = { lab_item = item("lab_item", { place_result = "test_lab" }) },
		lab = { test_lab = { inputs = { "script-pack" } } },
		recipe = {
			make_script_pack = recipe("make_script_pack", {}, { "script-pack" }, { enabled = false }),
			lab_item = recipe("lab_item", {}, { "lab_item" }),
		},
		technology = {
			["automation-science-pack"] = unlocker,
			target = technology("target", { "script-pack" }),
		},
	}
end

local script_exception = {
	["automation-science-pack"] = "Lignumis researches it by script",
}
local script_pack_world = script_researched_world()
problems = {}
invariants.pack_order(script_pack_world, {}, problems)
check(contains(problems, "target/script-pack: no recipe of the pack before it"),
	"a disabled unlocker is not accepted without a script-researched exception")

local used_script_researched = {}
problems = {}
invariants.pack_order(script_pack_world, {}, problems, {}, script_exception, used_script_researched)
check(#problems == 0 and used_script_researched["automation-science-pack"],
	"a disabled script-researched unlocker makes a pack available and is marked used")

local enabled_script_world = script_researched_world({ enabled = true })
used_script_researched = {}
problems = {}
invariants.pack_order(enabled_script_world, {}, problems, {}, script_exception, used_script_researched)
check(#problems == 0 and not used_script_researched["automation-science-pack"],
	"an enabled unlocker does not consume the script-researched exception")
local enabled_problems, enabled_unused = invariants.check(enabled_script_world,
	{ script_researched = script_exception }, { lignumis = "2.13.3" })
check(#enabled_problems == 0 and #enabled_unused == 1
	and enabled_unused[1] == "script_researched.automation-science-pack",
	"an unused script-researched exception is reported when the technology is enabled")

local multiple_unlocker_world = script_researched_world()
local multiple_unlockers = multiple_unlocker_world.technology
multiple_unlockers.ordinary_unlocker = technology("ordinary_unlocker", {}, {
	effects = { { type = "unlock-recipe", recipe = "make_script_pack" } },
})
setmetatable(multiple_unlockers, {
	__pairs = function(source)
		local names = { "automation-science-pack", "ordinary_unlocker", "target" }
		local index = 0
		return function()
			index = index + 1
			local name = names[index]
			if name then
				return name, rawget(source, name)
			end
		end, source, nil
	end,
})
used_script_researched = {}
problems = {}
invariants.pack_order(multiple_unlocker_world, {}, problems, {}, script_exception, used_script_researched)
check(#problems == 0 and not used_script_researched["automation-science-pack"],
	"an enabled alternative unlocker does not consume a script-researched exception")

local script_cycle_world = script_researched_world({ prerequisites = { "target" } })
used_script_researched = {}
problems = {}
invariants.pack_order(script_cycle_world, {}, problems, {}, script_exception, used_script_researched)
check(contains(problems, "target/script-pack: no recipe of the pack before it")
	and not used_script_researched["automation-science-pack"],
	"a disabled exception unlocker in the target's prerequisite closure is still too late")

local active_problems, active_unused = invariants.check(script_pack_world,
	{ script_researched = script_exception }, { lignumis = "2.13.3" })
check(#active_problems == 0 and #active_unused == 0,
	"the script-researched exception applies with Lignumis and is marked used")

local no_lignumis_problems, no_lignumis_unused = invariants.check(script_pack_world,
	{ script_researched = script_exception }, {})
check(contains(no_lignumis_problems, "target/script-pack: no recipe of the pack before it")
	and #no_lignumis_unused == 0,
	"the exception is inactive and not unused without Lignumis")

local space_is_fake_problems, space_is_fake_unused = invariants.check(script_pack_world,
	{ script_researched = script_exception }, { lignumis = "2.13.3", ["space-is-fake"] = "1.0.0" })
check(contains(space_is_fake_problems, "target/script-pack: no recipe of the pack before it")
	and #space_is_fake_unused == 0,
	"the exception is inactive and not unused with Space Is Fake")

local script_lab_raw = {
	item = { lab_item = item("lab_item", { place_result = "test_lab" }) },
	lab = { test_lab = { inputs = { "a" } } },
	recipe = { lab_item = recipe("lab_item", {}, { "lab_item" }, { enabled = false }) },
	technology = {
		["automation-science-pack"] = technology("automation-science-pack", {}, {
			enabled = false,
			effects = { { type = "unlock-recipe", recipe = "lab_item" } },
		}),
		research = technology("research", { "a" }),
	},
}
problems = {}
invariants.labs(script_lab_raw, {}, problems)
check(contains(problems, "research: no lab built before it takes all of a"),
	"a lab unlocked by a disabled technology is too late without the exception")
used_script_researched = {}
problems = {}
invariants.labs(script_lab_raw, {}, problems, {}, script_exception, used_script_researched)
check(#problems == 0 and used_script_researched["automation-science-pack"],
	"K5 accepts a lab unlocked by a disabled script-researched technology")

-- K7: normal-pipe ports on prototypes with no steel-pipe category.
local function fluid_box(category, connection_type)
	return { volume = 100, pipe_connections = { {
		flow_direction = "input", direction = 0, position = { -1, 2 },
		connection_category = category, connection_type = connection_type,
	} } }
end
local function steel_world(prototype)
	return { pipe = { ["kr-steel-pipe"] = {} }, machine = { test = prototype } }
end

local steel_findings = {}
invariants.steel_pipes(steel_world({ fluid_box = fluid_box({ "default" }) }), {}, steel_findings)
invariants.steel_pipes(steel_world({ input_fluid_box = fluid_box("default") }), {}, steel_findings)
invariants.steel_pipes(steel_world({ output_fluid_box = fluid_box(nil) }), {}, steel_findings)
check(#steel_findings == 3 and contains(steel_findings, "machine test takes normal pipes but not steel pipes"),
	"a list, string, and missing category are findings")

local steel_clean = {}
invariants.steel_pipes({ pipe = { ["kr-steel-pipe"] = {}, pipe = { fluid_box = fluid_box("default") } } }, {}, steel_clean)
invariants.steel_pipes(steel_world({ fluid_box = fluid_box({ "default", "kr-steel-pipe" }) }), {}, steel_clean)
invariants.steel_pipes(steel_world({ fluid_box = fluid_box({ "special" }) }), {}, steel_clean)
invariants.steel_pipes(steel_world({ fluid_box = fluid_box("default", "underground") }), {}, steel_clean)
invariants.steel_pipes({ pipe = {}, machine = { test = { fluid_box = fluid_box("default") } } }, {}, steel_clean)
invariants.steel_pipes({ pipe = { ["kr-steel-pipe"] = {} }, ["pipe-to-ground"] = {
	test = { fluid_box = fluid_box("default") },
}, ["burner-generator"] = { test = { fluid_box = fluid_box("default") } } }, {}, steel_clean)
check(#steel_clean == 0, "connected, non-default, underground, excluded, and no-K2 cases are clean")

for _, port in ipairs({ "fluid_box", "input_fluid_box", "output_fluid_box", "fuel_fluid_box", "oxidizer_fluid_box" }) do
	local findings = {}
	invariants.steel_pipes(steel_world({ [port] = fluid_box("default") }), {}, findings)
	check(#findings == 1, port .. " is inspected")
end
for _, port in ipairs({ "fluid_boxes", "energy_source.fluid_box", "energy_source.output_fluid_box" }) do
	local prototype = {}
	if port == "fluid_boxes" then
		prototype.fluid_boxes = { false, named = fluid_box("default") }
	else
		local field = string.match(port, "[^.]+$")
		prototype.energy_source = { type = "fluid", [field] = fluid_box("default") }
	end
	local findings = {}
	invariants.steel_pipes(steel_world(prototype), {}, findings)
	check(#findings == 1, port .. " is inspected")
end
local good_and_bad = { fluid_box = { volume = 100, pipe_connections = {
	{ connection_category = { "default", "kr-steel-pipe" } },
	{ connection_category = "default" },
} } }
local mixed_findings = {}
invariants.steel_pipes(steel_world(good_and_bad), {}, mixed_findings)
check(#mixed_findings == 1, "a good connection plus a bad one is a finding")
local no_connections_findings = {}
invariants.steel_pipes(steel_world({ fluid_box = { volume = 100 } }), {}, no_connections_findings)
check(#no_connections_findings == 0, "a box without pipe_connections is safe")
local two_bad_ports = {}
invariants.steel_pipes(steel_world({ fluid_box = fluid_box("default"), input_fluid_box = fluid_box("default") }), {}, two_bad_ports)
check(#two_bad_ports == 1, "two bad ports produce one finding per prototype")
local steel_used, accepted_findings = {}, {}
invariants.steel_pipes(steel_world({ fluid_box = fluid_box("default") }),
	{ test = "accepted" }, accepted_findings, steel_used)
check(#accepted_findings == 0 and steel_used.test, "exception is accepted and marked used")
local integrated = invariants.check(steel_world({ fluid_box = fluid_box("default") }), {}, {})
check(#integrated == 1 and integrated[1] == "machine test takes normal pipes but not steel pipes", "M.check includes steel findings")
local stale_problems, stale_unused = invariants.check(steel_world({}), { steel_pipes = { stale = "accepted" } }, {})
check(#stale_problems == 0 and contains(stale_unused, "steel_pipes.stale"), "unused steel exceptions are qualified")

-- Dead recipes: visible, disabled and unlocked by nothing.
local function dead_world(name, extra, world)
	local properties = { enabled = false }
	for key, value in pairs(extra or {}) do
		properties[key] = value
	end
	world = world or {}
	world.recipe = world.recipe or {}
	world.recipe[name] = recipe(name, {}, {}, properties)
	return world
end

local function dead_findings(world, exceptions, used)
	local findings = {}
	invariants.dead_recipes(world, exceptions, findings, used)
	return findings
end

local function with_original(name, original)
	return dead_world(name, nil, dead_world(original, { enabled = true }))
end

local dead_found = dead_findings(dead_world("dead"))
check(#dead_found == 1 and dead_found[1] == "recipe dead is disabled and no technology unlocks it",
	"a disabled recipe without a source is a finding")

for case, world in pairs({
	["enabled"] = dead_world("test", { enabled = true }),
	["enabled by default"] = { recipe = { test = recipe("test", {}, {}) } },
	["hidden"] = dead_world("test", { hidden = true }),
	["parameter"] = dead_world("test", { parameter = true }),
	["unlocked by a technology"] = dead_world("test", nil, { technology = { test = {
		effects = { { type = "unlock-recipe" }, { type = "unlock-recipe", recipe = "test" } },
	} } }),
	["fixed in a machine"] = dead_world("test", nil,
		{ machine = { broken = false, reactor = { fixed_recipe = "test" } } }),
	["another unlock method"] = dead_world("test", { alternative_unlock_methods = { "tech" } }),
	["Igrys enriched copy"] = dead_world("test", { categories = { "crafting", "igrys-enriched-science-pack" } }),
	["Voidcraft flx copy"] = with_original("s6xvc-x-flx", "s6xvc-x"),
	["Voidcraft coh copy"] = with_original("s6xvc-x-coh", "s6xvc-x"),
	["Voidcraft qual copy"] = with_original("s6xvc-x-qual", "s6xvc-x"),
}) do
	check(#dead_findings(world) == 0, "no dead recipe finding: " .. case)
end

for case, world in pairs({
	["Voidcraft copy without its original"] = dead_world("s6xvc-y-flx"),
	["copy suffix of another mod"] = with_original("other-flx", "other"),
	["empty list of unlock methods"] = dead_world("test", { alternative_unlock_methods = {} }),
	["productivity research only"] = dead_world("test", nil, { technology = { test = {
		effects = { { type = "change-recipe-productivity", recipe = "test" } },
	} } }),
}) do
	check(#dead_findings(world) == 1, "dead recipe finding: " .. case)
end

local dead_used = {}
check(#dead_findings(dead_world("test"), { test = "accepted" }, dead_used) == 0 and dead_used.test,
	"an accepted dead recipe is not a finding and is marked used")
local dead_integrated = invariants.check(dead_world("test"), {}, {})
check(#dead_integrated == 1 and dead_integrated[1] == "recipe test is disabled and no technology unlocks it",
	"M.check includes dead recipe findings")
local dead_problems, dead_unused = invariants.check(dead_world("test"),
	{ dead_recipes = { test = "accepted", stale = "accepted" } }, {})
check(#dead_problems == 0 and #dead_unused == 1 and dead_unused[1] == "dead_recipes.stale",
	"unused dead recipe exceptions are qualified")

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
	labs = { x = "stale" },
	pack_order = { y = "stale", ["z/p"] = "stale" },
}, {})
check(#exception_problems == 0, "accepted exceptions do not fail check-mod")
check(type(unused) == "table" and #unused == 6, "unused exceptions are returned")
check(contains(unused, "recycling.obsolete") and contains(unused, "copies.harene-infused-gone.crafting_categories")
	and contains(unused, "unobtainable.obsolete") and contains(unused, "labs.x")
	and contains(unused, "pack_order.y") and contains(unused, "pack_order.z/p"),
	"unused exceptions identify their group and name")

-- Asteroid spawn levels use the gate module's values and re-prepare inferred route levels.
local prepared = false
local asteroid_levels = {
	prepare_routes = function(routes) prepared = routes ~= nil end,
	route_level = function(route, distance) return route.level or distance end,
}
local asteroid_gate = {
	minimum_level = 9,
	orbit_levels = { big = 6, huge = 9 },
	more_asteroids_size = { ["big-rock-asteroid"] = "big", ["huge-rock-asteroid"] = "huge" },
	is_huge = function(definition) return definition.asteroid == "huge-rock-asteroid" end,
	before_railgun_on_crucible_path = function(route) return route.force_all == true end,
	orbit_level = function(name) return name == "low-orbit" and 2 or 10 end,
}
local asteroid_raw = {
	["space-connection"] = {
		low = { level = 2, asteroid_spawn_definitions = { { asteroid = "huge-rock-asteroid",
			spawn_points = { { distance = 4, probability = 0.5 } } } } },
		forced = { force_all = true, asteroid_spawn_definitions = { { asteroid = "huge-rock-asteroid",
			spawn_points = { { distance = 10, probability = 0.1 } } } } },
		clear = { level = 10, asteroid_spawn_definitions = { { asteroid = "huge-rock-asteroid",
			spawn_points = { { distance = 10, probability = 1 } } } } },
	},
	planet = { ["low-orbit"] = { asteroid_spawn_definitions = { { asteroid = "big-rock-asteroid" } } } },
}
local asteroid_warnings, asteroid_used = {}, {}
invariants.asteroid_levels(asteroid_raw, asteroid_levels, asteroid_gate, "balanced", {}, asteroid_warnings, asteroid_used)
check(prepared and #asteroid_warnings == 3 and contains(asteroid_warnings, "low/huge-rock-asteroid")
	and contains(asteroid_warnings, "forced/huge-rock-asteroid") and contains(asteroid_warnings, "low-orbit/big-rock-asteroid"),
	"low route points, every point on the railgun path, and low Razi orbits are found")
asteroid_warnings, asteroid_used = {}, {}
invariants.asteroid_levels(asteroid_raw, asteroid_levels, asteroid_gate, "balanced",
	{ ["low/huge-rock-asteroid"] = "accepted" }, asteroid_warnings, asteroid_used)
check(#asteroid_warnings == 2 and asteroid_used["low/huge-rock-asteroid"], "asteroid exception is used")
asteroid_warnings = {}
invariants.asteroid_levels({ ["space-connection"] = { clear = asteroid_raw["space-connection"].clear }, planet = {} },
	asteroid_levels, asteroid_gate, "balanced", {}, asteroid_warnings)
check(#asteroid_warnings == 0, "high route and orbit levels are clean")

-- Exchange yield accounts for independent probability, fractional extra output, and an amount range.
local exchange_raw = { recipe = {
	source = { ingredients = { { name = "plate", amount = 2 } }, results = { { name = "product", amount = 3 } } },
	tweak = { ingredients = { { name = "plate", amount = 2 } }, results = {
		{ name = "product", amount_min = 1, amount_max = 3, independent_probability = 0.5, extra_count_fraction = 0.5 },
	} },
	clean = { ingredients = { { name = "plate", amount = 2 } }, results = { { name = "product", amount = 3 } } },
} }
local exchange_warnings, exchange_used = {}, {}
invariants.exchanges(exchange_raw, { { name = "tweak", source = "source", product = "product" } }, {},
	exchange_warnings, exchange_used)
check(#exchange_warnings == 1 and contains(exchange_warnings, "tweak"),
	"exchange expected yield uses the midpoint, independent probability, and extra fraction")
exchange_warnings, exchange_used = {}, {}
invariants.exchanges(exchange_raw, { { name = "tweak", source = "source", product = "product" } },
	{ tweak = "accepted" }, exchange_warnings, exchange_used)
check(#exchange_warnings == 0 and exchange_used.tweak, "exchange exception is used")
exchange_raw.recipe.tweak = exchange_raw.recipe.clean
exchange_warnings = {}
invariants.exchanges(exchange_raw, { { name = "tweak", source = "source", product = "product" } }, {}, exchange_warnings)
check(#exchange_warnings == 0, "exchange yield at least equal to the source is clean")
local function exchange_has_finding(source_product, exchange_product)
	local raw_exchange = { recipe = {
		source = { ingredients = { { name = "plate", amount = 1 } }, results = { source_product } },
		alternative = { ingredients = { { name = "plate", amount = 1 } }, results = { exchange_product } },
	} }
	local found = {}
	invariants.exchanges(raw_exchange, { { name = "alternative", source = "source", product = "product" } }, {}, found)
	return #found > 0
end
check(exchange_has_finding({ name = "product", amount = 2 },
	{ name = "product", amount = 4, independent_probability = 0.4 }), "independent probability lowers expected output")
check(not exchange_has_finding({ name = "product", amount = 1.4 },
	{ name = "product", amount = 1, extra_count_fraction = 0.5 }), "extra count fraction contributes expected output")
check(not exchange_has_finding({ name = "product", amount = 3 },
	{ name = "product", amount_min = 2, amount_max = 4 }), "amount range uses its midpoint")
check(exchange_has_finding({ name = "product", amount = 1 },
	{ name = "product", amount = 1, shared_probability = { min = 0.2, max = 0.7 } }),
	"shared probability uses the width of its success interval")

-- Only Razi recipes that return no more of their sole product are findings.
local self_raw = { recipe = {
	["razi-loop"] = { ingredients = { { name = "ore", amount = 2 } }, results = { { name = "ore", amount = 3 } } },
	["razi-equal"] = { ingredients = { { name = "ore", amount = 2 } }, results = { { name = "ore", amount = 2 } } },
	["razi-loss"] = { ingredients = { { name = "ore", amount = 3 } }, results = { { name = "ore", amount = 2 } } },
	["razi-byproduct"] = { ingredients = { { name = "ore", amount = 1 } },
		results = { { name = "ore", amount = 2 }, { name = "slag", amount = 1 } } },
	["other-loop"] = { ingredients = { { name = "ore", amount = 1 } }, results = { { name = "ore", amount = 2 } } },
} }
local self_warnings, self_used = {}, {}
invariants.self_consumption(self_raw, {}, self_warnings, self_used)
check(#self_warnings == 2 and contains(self_warnings, "razi-equal") and contains(self_warnings, "razi-loss")
	and not contains(self_warnings, "razi-loop") and not contains(self_warnings, "razi-byproduct"),
	"equal or lower own-product return is found; increase, byproduct and other-mod recipes are clean")
self_warnings, self_used = {}, {}
invariants.self_consumption(self_raw, { ["razi-equal"] = "accepted" }, self_warnings, self_used)
check(#self_warnings == 1 and self_used["razi-equal"], "self-consumption exception is used")

-- Journal order checks later-stage prerequisites, reverse requires edges and reachability.
local journal_raw = { technology = {
	early = { prerequisites = { "stage-bridge" } }, ["stage-bridge"] = { prerequisites = { "late" } },
	late = { prerequisites = {} },
	forward = { prerequisites = {} }, reverse_bridge = { prerequisites = { "forward" } },
	reverse = { prerequisites = { "reverse_bridge" } },
	missing = { prerequisites = {} }, world_bad = { prerequisites = { "late" } }, world_good = { prerequisites = {} },
	hidden_tech = { hidden = true, prerequisites = {} },
} }
local journal_quests = {
	{ id = "early-milestone", chapter = "calidus", tech = "early", requires = {} },
	{ id = "late-milestone", chapter = "finale", tech = "late", requires = {} },
	{ id = "forward-milestone", chapter = "calidus", tech = "forward", requires = { "reverse-milestone" } },
	{ id = "reverse-milestone", chapter = "solaris", tech = "reverse", requires = {} },
	{ id = "unreachable-milestone", chapter = "solaris", tech = "missing", requires = {} },
	{ id = "world-milestone", chapter = "calidus", world = "world", requires = {} },
	{ id = "hidden-milestone", chapter = "solaris", tech = "hidden_tech", requires = {} },
	{ id = "first-signal", chapter = "solaris", tech = "hidden_tech", requires = {} },
}
journal_raw.technology.world_bad.effects = { { type = "unlock-space-location", space_location = "world" } }
journal_raw.technology.world_good.effects = { { type = "unlock-space-location", space_location = "world" } }
local chapter_data = { { id = "calidus" }, { id = "solaris" }, { id = "nyxaris" }, { id = "vibrant" },
	{ id = "vespera" }, { id = "beetlejuice" }, { id = "umbra" }, { id = "finale" } }
local journal_computed = { technologies = { early = true, late = true, forward = true, reverse = true, world_good = true } }
local journal_warnings, journal_used = {}, {}
invariants.journal_order(journal_raw, journal_computed, journal_quests, chapter_data, {}, journal_warnings, journal_used)
check(#journal_warnings == 4 and contains(journal_warnings, "early-milestone")
	and contains(journal_warnings, "forward-milestone") and contains(journal_warnings, "requires its own milestone")
	and contains(journal_warnings, "unreachable-milestone") and contains(journal_warnings, "first-signal")
	and not contains(journal_warnings, "world-milestone") and not contains(journal_warnings, "hidden-milestone"),
	"each journal rule reports and a world milestone passes when one discovery technology is clean: "
		.. table.concat(journal_warnings, " | "))
journal_warnings = {}
invariants.journal_order(journal_raw, journal_computed, journal_quests,
	{ { id = "calidus" }, { id = "solaris" }, { id = "nyxaris" }, { id = "vibrant" },
		{ id = "vespera" }, { id = "beetlejuice" }, { id = "umbra" } }, {}, journal_warnings)
check(contains(journal_warnings, "finale: campaign chapter is missing"), "a missing campaign chapter is found")
journal_warnings, journal_used = {}, {}
invariants.journal_order(journal_raw, journal_computed, journal_quests, chapter_data,
	{ ["unreachable-milestone"] = "accepted" }, journal_warnings, journal_used)
check(#journal_warnings == 3 and journal_used["unreachable-milestone"] and contains(journal_warnings, "first-signal"),
	"journal exception is used while first-signal stays checked")

-- Multi-technology milestones only violate a requires edge when every option on both sides does.
local multi_raw = { technology = {
	c1 = { effects = { { type = "unlock-space-location", space_location = "current" } } },
	c2 = { effects = { { type = "unlock-space-location", space_location = "current" } } },
	r1 = { prerequisites = { "c1", "c2" }, effects = { { type = "unlock-space-location", space_location = "required" } } },
	r2 = { prerequisites = { "c1" }, effects = { { type = "unlock-space-location", space_location = "required" } } },
} }
local multi_quests = {
	{ id = "current", chapter = "echoes", world = "current", requires = { "required" } },
	{ id = "required", chapter = "echoes", world = "required", requires = {} },
}
local multi_computed = { technologies = { c1 = true, c2 = true, r1 = true, r2 = true } }
journal_warnings = {}
invariants.journal_order(multi_raw, multi_computed, multi_quests, chapter_data, {}, journal_warnings)
check(#journal_warnings == 0,
	"one clean option on either side keeps the multi-technology requires edge clean: " .. table.concat(journal_warnings, " | "))
multi_raw.technology.r2.prerequisites = { "c1", "c2" }
journal_warnings = {}
invariants.journal_order(multi_raw, multi_computed, multi_quests, chapter_data, {}, journal_warnings)
check(#journal_warnings == 1 and contains(journal_warnings, "current") and contains(journal_warnings, "r1")
	and contains(journal_warnings, "r2"), "all technology pairs violating requires are reported")

print("test_load_check_invariants: ok")
