---@diagnostic disable: missing-fields
package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(condition, message)
	if not condition then
		error(message, 2)
	end
end

local logs = {}
rawset(_G, "log", function(line)
	logs[#logs + 1] = line
end)

local fix = require("prototypes.fixes.common.upgrade_loops")

rawset(_G, "data", {raw = {
	["lane-splitter"] = {
		wood = {speed = 1, next_upgrade = "yellow"},
		yellow = {speed = 2, next_upgrade = "superior"},
		superior = {speed = 12, next_upgrade = "wood"},
	},
	["assembling-machine"] = {
		miner_1 = {crafting_speed = 1, next_upgrade = "miner_2"},
		miner_2 = {crafting_speed = 2, next_upgrade = "miner_4"},
		miner_4 = {crafting_speed = 8, next_upgrade = "miner_2"},
		-- Slower, but no loop: the author's own choice.
		burner = {crafting_speed = 1.25, next_upgrade = "electric"},
		electric = {crafting_speed = 1},
		itself = {crafting_speed = 1, next_upgrade = "itself"},
	},
}})
fix.data_final_fixes()

local splitters, machines = data.raw["lane-splitter"], data.raw["assembling-machine"]
check(splitters.superior.next_upgrade == nil, "The best lane splitter does not upgrade to the wooden one")
check(splitters.wood.next_upgrade == "yellow" and splitters.yellow.next_upgrade == "superior", "The rest of the chain stays")
check(machines.miner_4.next_upgrade == nil, "The best miner does not upgrade to the second one")
check(machines.miner_1.next_upgrade == "miner_2" and machines.miner_2.next_upgrade == "miner_4", "The miners still upgrade up")
check(machines.burner.next_upgrade == "electric", "A slower target without a loop stays")
check(machines.itself.next_upgrade == "itself", "A machine that names itself is left alone")
check(#logs == 2, "Each cut link is logged")

fix.data_final_fixes()
check(#logs == 2, "A second run changes nothing")

rawset(_G, "data", {raw = {}})
fix.data_final_fixes()

print("test_mod_fixes_upgrade_loops: ok")
