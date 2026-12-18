-- Castra Prime 0.9.5 stops enemy expansion on Castra (control.lua:274-298), but nests built
-- before that change remain. Saves that passed through the 3.3.0 cleanup already have the flag.
-- New games on 3.3.0 and dev did not set it because the old handler ran on configuration changes
-- only (scripts/events/enemies.lua:9-10), so this migration cleans them once too.
-- Castra has no legitimate vanilla nests.
local SURFACE = "castra"
local CASTRA_SPAWNER = "data-collector"
local CASTRA_TANK = "castra-enemy-tank"
local COLLECTOR_UNIT_PREFIX = "data-collector-"

if not script.active_mods["castra-prime"] or storage.castra_expansion_nests_cleared then
	return
end

local function built_by_expansion(entity)
	if entity.type == "unit-spawner" then
		return entity.name ~= CASTRA_SPAWNER
	elseif entity.type == "unit" then
		return entity.name ~= CASTRA_TANK and entity.name:sub(1, #COLLECTOR_UNIT_PREFIX) ~= COLLECTOR_UNIT_PREFIX
	end
	-- Only the enemy force is searched: other mods keep hidden parts of type "turret" on their own forces, such as Krastorio 2's teleporter and tesla coil turrets.
	return entity.type == "turret"
end

local function clear_built_nests()
	storage.castra_expansion_nests_cleared = true
	local surface = game.surfaces[SURFACE]
	if not surface then
		return 0
	end

	local removed = 0
	for _, entity in pairs(surface.find_entities_filtered({type = {"unit-spawner", "turret", "unit"}, force = "enemy"})) do
		if entity.valid and built_by_expansion(entity) then
			entity.destroy()
			removed = removed + 1
		end
	end

	if removed > 0 then
		log("razi-protocol: removed " .. removed .. " spawners, worms and units that enemy expansion built on Castra")
	end
	return removed
end

clear_built_nests()
