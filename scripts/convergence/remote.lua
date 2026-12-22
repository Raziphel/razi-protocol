local M = {}

local INTERFACE = "razi-convergence"

---@param force LuaForce|string|uint?
---@return uint?
local function force_index(force)
	local kind = type(force)
	if kind == "string" then
		local resolved = game and game.forces and game.forces[force]
		return resolved and resolved.index
	end
	if kind == "number" then
		if not game or not game.forces then
			return nil
		end
		for _, resolved in pairs(game.forces) do
			if resolved.index == force then
				return force
			end
		end
		return nil
	end
	if kind ~= "table" and kind ~= "userdata" then
		return nil
	end

	local ok, object_name = pcall(function() return force.object_name end)
	if not ok or object_name ~= "LuaForce" then
		return nil
	end
	local valid_ok, valid = pcall(function() return force.valid end)
	if not valid_ok or valid ~= true then
		return nil
	end
	local index_ok, index = pcall(function() return force.index end)
	if not index_ok or type(index) ~= "number" then
		return nil
	end
	return index
end

---@param force LuaForce|string|uint?
---@return table?
local function record_for(force)
	local index = force_index(force)
	local records = storage and storage.razi_convergence
	return index and records and records[index]
end

---@param force LuaForce|string|uint?
---@return boolean
function M.is_won(force)
	local record = record_for(force)
	return record ~= nil and record.victory == true or false
end

---@param force LuaForce|string|uint?
---@return uint?
function M.won_tick(force)
	local record = record_for(force)
	if record and record.victory == true and type(record.victory_tick) == "number" then
		local tick = record.victory_tick
		---@cast tick uint
		return tick
	end
	return nil
end

function M.register()
	if not remote or type(remote.add_interface) ~= "function" then
		return
	end
	remote.add_interface(INTERFACE, {
		is_won = M.is_won,
		won_tick = M.won_tick,
	})
end

return M
