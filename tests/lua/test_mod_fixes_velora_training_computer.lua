---@diagnostic disable: missing-fields
-- Velora's training computer points its Muluna data input inward (prototypes/training-computer.lua:106).
package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(ok, message)
	if not ok then
		error(message, 2)
	end
end

local logs = {}
rawset(_G, "log", function(message)
	logs[#logs + 1] = message
end)
rawset(_G, "defines", {direction = {south = 8, north = 0}})

local fix = require("prototypes.fixes.Velora.training_computer_input")

local function box(position, direction)
	return {pipe_connections = {{position = position, direction = direction}}}
end

local function world(installed, machines)
	logs = {}
	rawset(_G, "mods", installed or {Velora = "2.4.2"})
	rawset(_G, "data", {raw = {['assembling-machine'] = machines or {}}})
	return data.raw["assembling-machine"]
end

local function connection_of(machines, name, index)
	local machine = assert(machines[name], name .. " exists")
	local fluid_box = assert(machine.fluid_boxes and machine.fluid_boxes[1], name .. " has a fluid box")
	return assert(fluid_box.pipe_connections and fluid_box.pipe_connections[index or 1], name .. " has a pipe connection")
end

local machines = world(nil, {
	["training-computer"] = {fluid_boxes = {box({0.5, -0.5}, defines.direction.south)}},
	["bioluminescent-training-computer"] = {fluid_boxes = {box({0.5, -0.5}, defines.direction.south)}},
	["harene-infused-training-computer"] = {fluid_boxes = {box({0.5, -0.5}, defines.direction.south)}},
})
fix.data_final_fixes()
for _, name in ipairs({"training-computer", "bioluminescent-training-computer", "harene-infused-training-computer"}) do
	local position = assert(connection_of(machines, name).position)
	check(position[1] == 0.5 and position[2] == 0.5,
		name .. " input points out of the machine")
end
check(#logs == 3, "each corrected machine is logged")
for _, line in ipairs(logs) do
	check(line:find("^razi%-protocol: "), "the prototype change is logged")
end

machines = world(nil, {
	["training-computer"] = {fluid_boxes = {{pipe_connections = {
		{position = {0.5, 0.5}, direction = defines.direction.north},
		{position = {0.25, -0.5}, direction = defines.direction.south},
	}}}},
})
fix.data_final_fixes()
local first_position = assert(connection_of(machines, "training-computer", 1).position)
local second_position = assert(connection_of(machines, "training-computer", 2).position)
check(first_position[2] == 0.5 and second_position[1] == 0.25 and #logs == 0,
	"a different position or direction is left alone")

world(nil, {['training-computer'] = {}})
fix.data_final_fixes()
check(#logs == 0, "without Muluna fluid boxes nothing changes")

machines = world({}, {
	["training-computer"] = {fluid_boxes = {box({0.5, -0.5}, defines.direction.south)}},
})
fix.data_final_fixes()
local position = assert(connection_of(machines, "training-computer").position)
check(position[2] == -0.5 and #logs == 0,
	"without Velora nothing changes")

print("test_mod_fixes_velora_training_computer: ok")
