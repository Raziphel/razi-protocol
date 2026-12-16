package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(ok, message)
	if not ok then
		error(message, 2)
	end
end

local function has_condition(conditions, property)
	for _, condition in pairs(conditions or {}) do
		if condition.property == property then
			return condition
		end
	end
end

local function has_log(logs, expected)
	for _, message in ipairs(logs) do
		if message == expected then
			return true
		end
	end
	return false
end

local function space_item(result)
	return {
		place_as_tile = {
			result = result,
			invert = true,
			condition = { layers = { empty_space = true } },
		},
	}
end

local nuclear_rule = {
	area = {{-0.4, -0.4}, {0.4, 0.4}},
	colliding_tiles = { layers = { forbid_space_train = true } },
}

local function make_world(options)
	options = options or {}
	local raw = {
		["collision-layer"] = options.no_layer and {} or { forbid_space_train = { name = "forbid_space_train" } },
		["surface-property"] = options.no_cerys and {} or {
			["cerys-ambient-radiation"] = { name = "cerys-ambient-radiation" },
		},
		tile = {
			["space-platform-foundation"] = {
				collision_mask = { layers = { ground_tile = true, forbid_space_train = true } },
			},
			["low-density-space-platform-foundation"] = {
				collision_mask = { layers = { ground_tile = true, custom_layer = true } },
			},
			["haronite-plate"] = { collision_mask = { layers = { ground_tile = true } } },
			["heavy-space-platform-foundation"] = { collision_mask = { layers = { ground_tile = true } } },
			landfill = { collision_mask = { layers = { ground_tile = true } } },
			["tile-with-default-mask"] = {},
		},
		item = {
			["space-platform-foundation"] = space_item("space-platform-foundation"),
			["low-density-space-platform-foundation"] = space_item("low-density-space-platform-foundation"),
			["haronite-plate"] = space_item("haronite-plate"),
			["also-low-density-foundation"] = space_item("low-density-space-platform-foundation"),
			["heavy-space-platform-foundation"] = {
				place_as_tile = {
					result = "heavy-space-platform-foundation",
					invert = true,
					condition = { layers = { allow_heavy_space_platform_foundation = true } },
				},
			},
			landfill = { tile_condition = { "water" }, place_as_tile = { result = "landfill" } },
			["tile-with-default-mask"] = space_item("tile-with-default-mask"),
		},
		locomotive = {
			locomotive = { tile_buildability_rules = { nuclear_rule }, surface_conditions = {} },
			yir_loco_fut_red = {
				tile_buildability_rules = { nuclear_rule },
				surface_conditions = { { property = "rubia-wind-speed", max = 100 } },
			},
			with_gravity = {
				tile_buildability_rules = { nuclear_rule },
				surface_conditions = { { property = "gravity", min = 1 } },
			},
			with_radiation = {
				tile_buildability_rules = { nuclear_rule },
				surface_conditions = { { property = "cerys-ambient-radiation", max = 200 } },
			},
		},
		["straight-rail"] = {
			["straight-rail"] = {
				name = "straight-rail",
				tile_buildability_rules = { nuclear_rule, { is_maraxsis_rule = true } },
				surface_conditions = {},
			},
			["straight-rail-minimal"] = {
				name = "straight-rail-minimal",
				tile_buildability_rules = {},
				surface_conditions = {{property = "gravity", min = 0.1}},
			},
		},
		["curved-rail-a"] = {
			["curved-rail-a"] = {name = "curved-rail-a", tile_buildability_rules = {nuclear_rule}, surface_conditions = {}},
			["curved-rail-a-minimal"] = {name = "curved-rail-a-minimal", tile_buildability_rules = {},
				surface_conditions = {{property = "gravity", min = 0.1}}},
		},
		["curved-rail-b"] = {
			["curved-rail-b"] = {name = "curved-rail-b", tile_buildability_rules = {nuclear_rule}, surface_conditions = {}},
			["curved-rail-b-minimal"] = {name = "curved-rail-b-minimal", tile_buildability_rules = {},
				surface_conditions = {{property = "gravity", min = 0.1}}},
		},
		["half-diagonal-rail"] = {
			["half-diagonal-rail"] = {name = "half-diagonal-rail", tile_buildability_rules = {nuclear_rule}, surface_conditions = {}},
			["half-diagonal-rail-minimal"] = {name = "half-diagonal-rail-minimal", tile_buildability_rules = {},
				surface_conditions = {{property = "gravity", min = 0.1}}},
		},
		["cargo-wagon"] = {
			["space-cargo-wagon"] = {
				tile_buildability_rules = { nuclear_rule },
				surface_conditions = { { property = "gravity", min = 1 } },
			},
		},
		["fluid-wagon"] = { ["fluid-wagon"] = { surface_conditions = {} } },
		["elevated-straight-rail"] = {
			["elevated-straight-rail"] = {
				name = "elevated-straight-rail", tile_buildability_rules = {},
				surface_conditions = {{property = "gravity", min = 1}},
			},
			["elevated-straight-rail-minimal"] = {
				name = "elevated-straight-rail-minimal", tile_buildability_rules = {},
				surface_conditions = {{property = "gravity", min = 0.1}},
			},
		},
	}

	local entity_types = {
		"locomotive",
		"cargo-wagon",
		"fluid-wagon",
		"artillery-wagon",
		"train-stop",
		"rail-signal",
		"rail-chain-signal",
		"straight-rail",
		"half-diagonal-rail",
		"curved-rail-a",
		"curved-rail-b",
		"legacy-straight-rail",
		"legacy-curved-rail",
	}
	for _, entity_type in ipairs(entity_types) do
		if entity_type ~= "locomotive" and entity_type ~= "straight-rail" then
			raw[entity_type] = raw[entity_type] or {}
			raw[entity_type]["test-" .. entity_type] = {
				tile_buildability_rules = { nuclear_rule },
				surface_conditions = {},
			}
		end
	end

	local logs = {}
	rawset(_G, "data", { raw = raw })
	local enabled_mods = {}
	if not options.no_mod then enabled_mods["nuclear-steps"] = "0.4.3" end
	if not options.no_minimalist_rails then enabled_mods["minimalist-rails"] = "2.0.9" end
	rawset(_G, "mods", enabled_mods)
	rawset(_G, "log", function(message)
		logs[#logs + 1] = message
	end)
	package.loaded["prototypes.compatibility.nuclear-steps.space_trains"] = nil
	return { raw = raw, logs = logs }
end

-- The copied minimal rails need the radiation condition added by Nuclear Steps before they sync with vanilla rails.
local integration = assert(io.open("data-final-fixes.lua", "r"))
local integration_source = integration:read("*a")
integration:close()
local trains_at = assert(integration_source:find(
	'require("prototypes.compatibility.nuclear-steps.space_trains").data_final_fixes()', 1, true))
local sync_at = integration_source:find(
	'require("prototypes.fixes.common.variant_surface_conditions").sync_minimal_rails()', trains_at, true)
check(sync_at and sync_at > trains_at, "minimal rails sync after Nuclear Steps adds its Cerys condition")

local function run()
	require("prototypes.compatibility.nuclear-steps.space_trains").data_final_fixes()
end

local world = make_world()
local sync_minimal_rails = require("prototypes.fixes.common.variant_surface_conditions").sync_minimal_rails
sync_minimal_rails()
run()
sync_minimal_rails()

-- Nuclear Steps 0.4.3 gives the platform tiles of every mod its layer itself; this pass leaves tiles alone.
local tiles = world.raw.tile
check(tiles["low-density-space-platform-foundation"].collision_mask.layers.forbid_space_train == nil,
	"platform tiles of other mods are left to Nuclear Steps")
check(tiles["haronite-plate"].collision_mask.layers.forbid_space_train == nil,
	"the Rabbasca platform tile is left to Nuclear Steps")
check(tiles["space-platform-foundation"].collision_mask.layers.forbid_space_train == true,
	"the vanilla foundation keeps its layer")

-- Cerys has 400 and Nulla 320: the condition keeps trains off Cerys and on Nulla.
local function off_cerys_on_nulla(condition)
	return condition ~= nil and condition.max ~= nil and condition.max < 400 and condition.max >= 320
end

local entities = world.raw
local locomotive = entities.locomotive
local vanilla_radiation = has_condition(locomotive.locomotive.surface_conditions, "cerys-ambient-radiation")
check(off_cerys_on_nulla(vanilla_radiation),
	"the vanilla locomotive gets the Cerys condition")
local yir_radiation = has_condition(locomotive.yir_loco_fut_red.surface_conditions, "cerys-ambient-radiation")
check(off_cerys_on_nulla(yir_radiation)
	and has_condition(locomotive.yir_loco_fut_red.surface_conditions, "rubia-wind-speed"),
	"YIR locomotives keep their other condition and gain the Cerys condition")
check(has_condition(locomotive.with_gravity.surface_conditions, "cerys-ambient-radiation") == nil,
	"an existing gravity condition prevents adding the Cerys condition")
local existing_radiation = has_condition(locomotive.with_radiation.surface_conditions, "cerys-ambient-radiation")
check(existing_radiation and existing_radiation.max == 200,
	"an existing Cerys condition stays unchanged")
local rail_rules = entities["straight-rail"]["straight-rail"].tile_buildability_rules
check(#rail_rules == 2 and rail_rules[1] == nuclear_rule and rail_rules[2].is_maraxsis_rule == true,
	"Nuclear Steps and Maraxsis tile rules stay intact")
local rail_radiation = has_condition(entities["straight-rail"]["straight-rail"].surface_conditions,
	"cerys-ambient-radiation")
check(off_cerys_on_nulla(rail_radiation), "the straight rail gets the Cerys condition")
local minimal_rail = entities["straight-rail"]["straight-rail-minimal"]
local function condition_signature(conditions)
	local values = {}
	for _, condition in pairs(conditions or {}) do
		values[#values + 1] = table.concat({condition.property or "", condition.min or "", condition.max or ""}, ":")
	end
	table.sort(values)
	return table.concat(values, ",")
end
check(condition_signature(minimal_rail.surface_conditions)
	== condition_signature(entities["straight-rail"]["straight-rail"].surface_conditions),
	"Minimal straight rails get the same surface conditions as vanilla rails")
local function forbidden_rule_count(rail)
	local count = 0
	for _, rule in pairs(rail.tile_buildability_rules or {}) do
		if rule.colliding_tiles and rule.colliding_tiles.layers
			and rule.colliding_tiles.layers.forbid_space_train == true then
			count = count + 1
		end
	end
	return count
end
check(forbidden_rule_count(minimal_rail) == 1,
	"Minimal straight rails copy one Nuclear Steps foundation rule across repeated syncs")
for _, rail_type in ipairs({"curved-rail-a", "curved-rail-b", "half-diagonal-rail"}) do
	local base = entities[rail_type][rail_type]
	local minimal = assert(entities[rail_type][rail_type .. "-minimal"], "missing minimal " .. rail_type)
	check(condition_signature(minimal.surface_conditions) == condition_signature(base.surface_conditions),
		"Minimal " .. rail_type .. " has the vanilla surface conditions")
	check(forbidden_rule_count(minimal) == 1,
		"Minimal " .. rail_type .. " gets the Nuclear Steps foundation rule")
end
local elevated_minimal = entities["elevated-straight-rail"]["elevated-straight-rail-minimal"]
check(has_condition(elevated_minimal.surface_conditions, "gravity").min == 0.1,
	"Elevated minimal rails keep their minimum gravity")
check(forbidden_rule_count(elevated_minimal) == 0,
	"Elevated minimal rails do not copy the Nuclear Steps foundation rule")
check(has_condition(entities["cargo-wagon"]["space-cargo-wagon"].surface_conditions,
	"cerys-ambient-radiation") == nil, "a cargo wagon with gravity stays unchanged")
check(has_condition(entities["elevated-straight-rail"]["elevated-straight-rail"].surface_conditions,
	"cerys-ambient-radiation") == nil, "an elevated rail outside the supported types stays unchanged")
check(has_condition(entities["fluid-wagon"]["fluid-wagon"].surface_conditions,
	"cerys-ambient-radiation") == nil, "a fluid wagon without a Nuclear Steps rule stays unchanged")
check(has_log(world.logs, "razi-protocol: nuclear-steps: locomotive: off Cerys for 2 prototypes"),
	"the locomotive changes are counted in the log")

for _, entity_type in ipairs({
	"cargo-wagon", "fluid-wagon", "artillery-wagon", "train-stop", "rail-signal", "rail-chain-signal",
	"half-diagonal-rail", "curved-rail-a", "curved-rail-b", "legacy-straight-rail", "legacy-curved-rail",
}) do
	local entity = world.raw[entity_type]["test-" .. entity_type]
	if not entity then
		error("missing test prototype for " .. entity_type, 2)
	end
	local condition = has_condition(entity.surface_conditions, "cerys-ambient-radiation")
	check(off_cerys_on_nulla(condition),
		"Nuclear Steps prototype type " .. entity_type .. " gets the Cerys condition")
end

-- Without Cerys, train surface conditions stay untouched.
world = make_world({ no_cerys = true })
run()
check(has_condition(world.raw.locomotive.locomotive.surface_conditions, "cerys-ambient-radiation") == nil,
	"train surface conditions stay unchanged without Cerys")
check(not has_log(world.logs, "razi-protocol: nuclear-steps: locomotive: off Cerys for 2 prototypes"),
	"no Cerys surface-property means no Cerys log")

-- Without Nuclear Steps or its collision layer, both passes are inert.
for _, options in ipairs({ { no_mod = true }, { no_layer = true } }) do
	world = make_world(options)
	run()
	check(world.raw.tile["low-density-space-platform-foundation"].collision_mask.layers.forbid_space_train == nil,
		"foundation tiles stay unchanged without Nuclear Steps and its layer")
	check(has_condition(world.raw.locomotive.locomotive.surface_conditions, "cerys-ambient-radiation") == nil,
		"train surface conditions stay unchanged without Nuclear Steps and its layer")
	check(#world.logs == 0, "the pass is silent without Nuclear Steps and its layer")
end

world = make_world({ no_minimalist_rails = true })
entities = world.raw
run()
sync_minimal_rails()
check(has_condition(entities["straight-rail"]["straight-rail-minimal"].surface_conditions, "gravity").min == 0.1
	and forbidden_rule_count(entities["straight-rail"]["straight-rail-minimal"]) == 0,
	"Without Minimalist Rails, its prototypes are left unchanged")

print("test_nuclear_steps_space_trains: ok")
