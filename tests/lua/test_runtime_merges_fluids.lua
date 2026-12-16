-- Runtime fluid merges update storage, shared pipe segments, and filters on load.
package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(ok, message)
	if not ok then
		error(message, 2)
	end
end

local old_fluid = "old-coolant"
local new_fluid = "new-coolant"
local segment = {name = old_fluid, amount = 200, temperature = 900}
local segment_set_calls = 0
local segment_get_calls = 0
local filters_ready = false

local function segment_entity(name, entity_type, unit_number)
	return {
		name = name,
		type = entity_type,
		unit_number = unit_number,
		surface = {index = 1},
		position = {x = unit_number, y = 0},
		fluids_count = 1,
		has_fluid_segment = function(index)
			check(index == 1, name .. " should use fluid storage index 1")
			return true
		end,
		get_fluid_segment_id = function(index)
			check(index == 1, name .. " should get segment id at index 1")
			return 77
		end,
		get_fluid_segment_fluid = function(index)
			check(index == 1, name .. " should read segment fluid at index 1")
			segment_get_calls = segment_get_calls + 1
			return segment
		end,
		set_fluid_segment_fluid = function(index, fluid)
			check(filters_ready, "pump filters should move before fluid segments")
			check(index == 1 and fluid.name == new_fluid and fluid.amount == 200 and fluid.temperature == 900,
				"segment migration should use index-first arguments and preserve amount and temperature")
			segment_set_calls = segment_set_calls + 1
			segment = {name = fluid.name, amount = fluid.amount, temperature = math.min(fluid.temperature, 500)}
			return fluid.amount
		end,
		get_fluid_filter = function(index)
			check(index == 1, name .. " should read its filter at index 1")
			return nil
		end,
	}
end

local pipe_a = segment_entity("pipe-a", "pipe", 1)
local pipe_b = segment_entity("pipe-b", "pipe", 2)
local pump_filter = {name = old_fluid}
local pump = segment_entity("pump", "pump", 3)
pump.get_fluid_filter = function(index)
	check(index == 1, "pump should read its filter at index 1")
	return pump_filter
end
pump.set_fluid_filter = function(index, filter)
	check(index == 1 and filter == new_fluid, "pump filter migration should use index-first arguments")
	pump_filter = {name = filter}
	filters_ready = true
	return true
end

local stored = {name = old_fluid, amount = 20, temperature = 400}
local tank = {
	name = "tank",
	type = "storage-tank",
	unit_number = 4,
	surface = {index = 1},
	position = {x = 4, y = 0},
	fluids_count = 1,
	has_fluid_segment = function() return false end,
	get_fluid = function(index)
		check(index == 1, "tank should read fluid storage index 1")
		return stored
	end,
	set_fluid = function(index, fluid)
		check(index == 1 and fluid.name == new_fluid and fluid.amount == 20 and fluid.temperature == 400,
			"tank migration should use index-first arguments and preserve amount and temperature")
		stored = {name = fluid.name, amount = fluid.amount, temperature = fluid.temperature}
		return fluid.amount
	end,
	get_fluid_filter = function() return nil end,
}

local partial = {name = old_fluid, amount = 11, temperature = 900}
local limited_tank = {
	name = "limited-tank",
	type = "storage-tank",
	unit_number = 5,
	surface = {index = 1},
	position = {x = 5, y = 0},
	fluids_count = 1,
	has_fluid_segment = function() return false end,
	get_fluid = function() return partial end,
	set_fluid = function(index, fluid)
		check(index == 1 and fluid.name == new_fluid, "limited tank should receive the target fluid")
		partial = {name = fluid.name, amount = 4, temperature = fluid.temperature}
		return 4
	end,
	get_fluid_filter = function() return nil end,
}

local entities = {pipe_a, pipe_b, pump, tank, limited_tank}
local surface = {
	index = 1,
	find_entities_filtered = function(filter)
		local accepted = {}
		local types = {}
		for _, entity_type in ipairs(filter.type or {}) do types[entity_type] = true end
		check(types.thruster, "fluid migration should include platform thrusters")
		for _, entity in ipairs(entities) do
			if types[entity.type] then accepted[#accepted + 1] = entity end
		end
		return accepted
	end,
}

local logs = {}
rawset(_G, "storage", {})
rawset(_G, "prototypes", {
	entity = {
		pipe = {name = "pipe", type = "pipe"},
		pump = {name = "pump", type = "pump"},
		thruster = {name = "thruster", type = "thruster"},
		["storage-tank"] = {name = "storage-tank", type = "storage-tank"},
	},
	item = {},
	recipe = {},
	mod_data = { ["razi-merges"] = {data = {runtime_pairs = {{
		kind = "fluids", from = old_fluid, to = new_fluid, chain = new_fluid .. ">" .. old_fluid,
	}}}}},
})
rawset(_G, "defines", {
	inventory = {fuel = 0, character_main = 1, crafter_input = 1},
	logistic_group_type = {with_trash = 1, roboport = 2},
	logistic_mode = {none = 0, storage = 1},
	transport_line = {left_line = 1},
	events = {on_configuration_changed = 1},
})
rawset(_G, "game", {forces = {}, players = {}, surfaces = {[surface.index] = surface}})
rawset(_G, "log", function(message) logs[#logs + 1] = message end)

local migration = require("scripts.migration.runtime_merges")
migration.on_configuration_changed({name = 0 --[[@as defines.events]], tick = 0})

check(segment_set_calls == 1 and segment_get_calls == 1,
	"a shared pipe segment should be read and updated once across its entities")
check(segment.name == new_fluid and segment.amount == 200 and segment.temperature == 500,
	"the engine stub should cap source temperature to the target fluid limit")
check(pump_filter.name == new_fluid, "pump filters should follow the selected fluid")
check(stored.name == new_fluid and stored.amount == 20 and stored.temperature == 400,
	"unsegmented fluid storage should move with its amount and temperature")
check(partial.name == new_fluid and partial.amount == 4,
	"the accepted portion of a limited fluid box should be retained")
local state = storage.razi_runtime_merges["fluids:" .. old_fluid]
check(state and state.chain == new_fluid .. ">" .. old_fluid and state.failures == 1 and state.status == nil,
	"a partial fluid transfer should record a retryable remainder against the selected chain")
check(logs[1] and logs[1]:find("7", 1, true), "the migration log should report the refused fluid volume")

print("test_runtime_merges_fluids: ok")
