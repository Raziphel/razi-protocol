package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(value, message)
	if not value then error(message, 2) end
end

local logs = {}
rawset(_G, "log", function(message) logs[#logs + 1] = message end)

local function setup(raw, entity_types)
	logs = {}
	rawset(_G, "data", {raw = raw})
	rawset(_G, "defines", {prototypes = {entity = entity_types}})
end

local tile_rules = require("prototypes.fixes.maraxsis.tile_rules")

local machine_rule = {
	is_maraxsis_rule = true,
	required_tiles = {layers = {ground_tile = true, water_tile = true}},
	colliding_tiles = {layers = {maraxsis_coral_collision_mask = true}},
}
local balack_rule = {required_tiles = {layers = {bm_bio_cube_pool = true}},
	colliding_tiles = {layers = {bm_bio_cube_pool = true}}}
local machine = {tile_buildability_rules = {machine_rule}}
local cube = {tile_buildability_rules = {machine_rule, balack_rule}}
local shared_a = {tile_buildability_rules = {machine_rule}}
local shared_b = {tile_buildability_rules = shared_a.tile_buildability_rules}
local empty_rule = {is_maraxsis_rule = true, required_tiles = {}}
local empty_rule_entity = {tile_buildability_rules = {empty_rule}}
setup({["assembling-machine"] = {machine = machine, cube = cube, shared_a = shared_a, shared_b = shared_b,
	empty_rule_entity = empty_rule_entity}}, {["assembling-machine"] = true})
tile_rules.data_final_fixes()
check(machine_rule.required_tiles == nil, "Maraxsis required tiles stay on the machine")
check(machine_rule.colliding_tiles.layers.maraxsis_coral_collision_mask and machine_rule.is_maraxsis_rule,
	"the Maraxsis collision mask and marker must stay")
check(cube.tile_buildability_rules[2] == balack_rule and balack_rule.required_tiles.layers.bm_bio_cube_pool,
	"the Balack rule changed")
check(empty_rule.required_tiles and next(empty_rule.required_tiles) == nil,
	"an empty required_tiles list should stay unchanged")
check(logs[1] == "razi-protocol: machines under Maraxsis rules may stand on tiles of other mods (4 prototypes)",
	"the shared rule must count both prototypes in one summary line")
check(#logs == 1, "the shared rule should produce one summary line")
tile_rules.data_final_fixes()
check(#logs == 1, "a repeated pass should not log again")

local common_rule = {is_maraxsis_rule = true,
	required_tiles = {layers = {ground_tile = true, water_tile = true}}}
local common_rules = {common_rule}
setup({["assembling-machine"] = {
	first = {tile_buildability_rules = common_rules},
	second = {tile_buildability_rules = common_rules},
}}, {["assembling-machine"] = true})
tile_rules.data_final_fixes()
check(#logs == 1 and logs[1]:find("(2 prototypes)", 1, true),
	"a shared rule must count both prototypes that use the same rules table")

setup({["assembling-machine"] = {plain = {}}}, {["assembling-machine"] = true})
tile_rules.data_final_fixes()
check(#logs == 0, "a prototype without rules should not log")

local single_rule = {is_maraxsis_rule = true,
	required_tiles = {layers = {ground_tile = true, water_tile = true}}}
setup({["assembling-machine"] = {single = {tile_buildability_rules = {single_rule}}}},
	{["assembling-machine"] = true})
tile_rules.data_final_fixes()
check(#logs == 1 and logs[1]:find("(1 prototypes)", 1, true),
	"one changed prototype should produce a summary log")

setup({}, {item = true})
tile_rules.data_final_fixes()
check(#logs == 0, "data without entity types should be ignored")

print("test_maraxsis_tile_rules: ok")
