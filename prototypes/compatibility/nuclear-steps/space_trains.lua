local M = {}

-- Nuclear Steps lets rails and trains onto space platforms only on its heavy foundation: it clears their surface
-- conditions and adds a tile_buildability_rules check for forbid_space_train (data-updates/rail-network-in-space.lua).
-- Since 0.4.3 it gives that layer to the platform tiles of every mod (mod-compatibility/automatic.lua) and to the tiles
-- of the cerys-tiles subgroup (mod-compatibility/cerys-moon-of-fulgora.lua). Tiles a player lays on Cerys (concrete,
-- landfill, artificial soils) are not in that subgroup and still take rails, so trains get their own
-- cerys-ambient-radiation < 400 condition: Cerys has 400 (prototypes/planet/planet.lua:56), other worlds 10, and Nulla
-- 320, which puts it under the Cerys machine limit of 300 (common.lua:11; nulla/prototypes/compat/cerys-ambient-radiation.lua:34)
-- but must keep its trains.
local TRAIN_RADIATION_MAX = 399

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

local function note(message)
	if log then
		log("razi-protocol: nuclear-steps: " .. message)
	end
end

local function has_surface_condition(conditions, property)
	for _, condition in pairs(conditions or {}) do
		if condition.property == property then
			return true
		end
	end

	return false
end

local function has_forbid_space_train_rule(rules)
	for _, rule in pairs(rules or {}) do
		local layers = rule.colliding_tiles and rule.colliding_tiles.layers
		if layers and layers.forbid_space_train == true then
			return true
		end
	end

	return false
end

local function keep_trains_off_cerys()
	if not (data.raw["surface-property"] and data.raw["surface-property"]["cerys-ambient-radiation"]) then
		return
	end

	for _, entity_type in ipairs(entity_types) do
		local changed = 0
		for _, entity in pairs(data.raw[entity_type] or {}) do
			if has_forbid_space_train_rule(entity.tile_buildability_rules)
				and not has_surface_condition(entity.surface_conditions, "gravity")
				and not has_surface_condition(entity.surface_conditions, "cerys-ambient-radiation") then
				entity.surface_conditions = entity.surface_conditions or {}
				entity.surface_conditions[#entity.surface_conditions + 1] = {
					property = "cerys-ambient-radiation",
					max = TRAIN_RADIATION_MAX,
				}
				changed = changed + 1
			end
		end

		if changed > 0 then
			note(entity_type .. ": off Cerys for " .. changed .. " prototypes")
		end
	end
end

function M.data_final_fixes()
	if not (mods and mods["nuclear-steps"] and data.raw["collision-layer"]
		and data.raw["collision-layer"].forbid_space_train) then
		return
	end

	keep_trains_off_cerys()
end

return M
