package.path = "./?.lua;./?/init.lua;" .. package.path

---@param ok boolean
---@param message string
local function check(ok, message)
	if not ok then
		error(message, 2)
	end
end

local api = require("scripts.convergence.remote")

rawset(_G, "remote", { interfaces = {} })
check(api.register() == nil, "Registration without remote.add_interface must be harmless")

---@type any
local player_force = { object_name = "LuaForce", valid = true, index = 1 }
---@type any
local quiet_force = { object_name = "LuaForce", valid = true, index = 2 }
rawset(_G, "game", { forces = { player = player_force, quiet = quiet_force } })
local player_record = { victory = true, victory_tick = 4321 }
local quiet_record = { victory = false, victory_tick = 9876 }
local saved_records = { [1] = player_record, [2] = quiet_record }
rawset(_G, "storage", { razi_convergence = saved_records })

---@class ConvergenceRemoteMethods
---@field is_won fun(force: LuaForce|string|uint?): boolean
---@field won_tick fun(force: LuaForce|string|uint?): uint?
---@type {name: string, methods: ConvergenceRemoteMethods}?
local registered
rawset(_G, "remote", {
	interfaces = {},
	add_interface = function(name, methods)
		registered = { name = name, methods = methods }
	end,
})
api.register()
check(registered ~= nil and registered.name == "razi-convergence",
	"Register the public Convergence interface under its documented name")
local methods = assert(registered).methods
check(methods.is_won(player_force) and methods.is_won("player")
	and methods.is_won(1), "Read victories by LuaForce, force name and force index")
check(methods.won_tick(player_force) == 4321
	and methods.won_tick("player") == 4321
	and methods.won_tick(1) == 4321,
	"Read the victory tick by LuaForce, force name and force index")
check(not methods.is_won(quiet_force) and methods.won_tick(quiet_force) == nil,
	"A force without a victory must report false and no tick")
check(not methods.is_won() and methods.won_tick() == nil,
	"Calls without a force must return false and nil")
check(not methods.is_won(3) and methods.won_tick(3) == nil,
	"An unknown force index must return false and nil")
---@type any
local other_object = { object_name = "LuaPlayer", valid = true, index = 1 }
check(not methods.is_won(other_object) and methods.won_tick(other_object) == nil,
	"A different LuaObject with an index must not read a force record")

local invalid_force_fields = {}
---@type any
local invalid_force = setmetatable({}, {
	__index = function(_, key)
		invalid_force_fields[#invalid_force_fields + 1] = key
		if key == "object_name" then return "LuaForce" end
		if key == "valid" then return false end
		error("invalid LuaForce field read: " .. tostring(key))
	end,
})
check(not methods.is_won(invalid_force) and methods.won_tick(invalid_force) == nil,
	"An invalid LuaForce must be rejected before reading its index")
check(#invalid_force_fields == 4
	and invalid_force_fields[1] == "object_name" and invalid_force_fields[2] == "valid"
	and invalid_force_fields[3] == "object_name" and invalid_force_fields[4] == "valid",
	"Both methods must check only object_name and valid on an invalid LuaForce")

---@type any
local no_tick = { object_name = "LuaForce", valid = true, index = 4 }
game.forces.no_tick = no_tick
saved_records[4] = { victory = true }
check(methods.is_won(no_tick) and methods.won_tick(no_tick) == nil,
	"A won record without a saved tick must return true and nil")

local records_before = storage.razi_convergence
local player_record_before = player_record.victory_tick
rawset(_G, "game", nil)
check(not methods.is_won("player") and methods.won_tick("player") == nil,
	"Force names must be safe when game is unavailable")
check(storage.razi_convergence == records_before and player_record.victory_tick == player_record_before
	and player_record.victory == true and quiet_record.victory == false,
	"The interface must not create or modify Convergence records")

print("Convergence remote interface: force resolution and read-only records passed")
