local common = require("scripts.migration.runtime_merges.common")

local M = {}

---@class RaziRuntimeMergeSurfaceEntry
---@field surface LuaSurface
---@field entities LuaEntity[]

local wanted_types = {
	"agricultural-tower", "ammo-turret", "artillery-turret", "artillery-wagon", "assembling-machine",
	"asteroid-collector", "boiler", "burner-generator", "cargo-landing-pad", "cargo-pod", "cargo-wagon",
	"car", "character", "character-corpse", "constant-combinator", "construction-robot", "container", "electric-turret",
	"entity-ghost", "fluid-turret", "fluid-wagon", "furnace", "fusion-generator", "fusion-reactor", "generator",
	"infinity-cargo-wagon", "infinity-pipe",
	"infinity-container", "inserter", "item-entity", "item-request-proxy", "lab", "lane-splitter",
	"linked-belt", "linked-container", "loader", "loader-1x1", "logistic-container", "logistic-robot",
	"locomotive", "mining-drill", "offshore-pump", "pump", "reactor", "roboport", "rocket-silo",
	"pipe", "pipe-to-ground", "simple-entity", "space-platform-hub", "spider-vehicle", "splitter", "storage-tank",
	"temporary-container", "thruster", "transport-belt", "turret", "underground-belt", "valve",
}

local wanted = {}
for _, entity_type in ipairs(wanted_types) do
	wanted[entity_type] = true
end

---@return string[]
local function available_types()
	local present = {}
	for _, prototype in pairs(prototypes.entity) do
		if wanted[prototype.type] then
			present[prototype.type] = true
		end
	end
	for _, entity_type in ipairs({"cargo-pod", "entity-ghost", "item-entity", "item-request-proxy"}) do
		present[entity_type] = true
	end
	local result = {}
	for entity_type in pairs(present) do
		result[#result + 1] = entity_type
	end
	table.sort(result)
	return result
end

---@param entity LuaEntity
---@return string
local function entity_name(entity)
	return entity.name or entity.ghost_name or ""
end

---@param entity LuaEntity
---@param field "x"|"y"
---@return number
local function position_value(entity, field)
	local position = entity.position
	return position and position[field] or 0
end

---@param left LuaEntity
---@param right LuaEntity
---@return boolean
local function entity_less(left, right)
	local left_unit, right_unit = left.unit_number or 0, right.unit_number or 0
	if left_unit ~= right_unit then
		return left_unit < right_unit
	end
	if entity_name(left) ~= entity_name(right) then
		return entity_name(left) < entity_name(right)
	end
	if position_value(left, "y") ~= position_value(right, "y") then
		return position_value(left, "y") < position_value(right, "y")
	end
	if position_value(left, "x") ~= position_value(right, "x") then
		return position_value(left, "x") < position_value(right, "x")
	end
	return left.type < right.type
end

---@param types string[]? entity types to search, everything that can hold a merged material by default
---@return RaziRuntimeMergeSurfaceEntry[]
function M.collect(types)
	types = types or available_types()
	local surfaces = common.sorted_values(game.surfaces, function(left, right)
		return left.index < right.index
	end)
	local result = {}
	for _, surface in ipairs(surfaces) do
		local entities = {}
		if #types > 0 then
			entities = surface.find_entities_filtered({type = types})
			table.sort(entities, entity_less)
		end
		result[#result + 1] = {surface = surface, entities = entities}
	end
	return result
end

return M
