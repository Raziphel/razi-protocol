package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(value, message)
	if not value then error(message, 2) end
end

local logged = {}
rawset(_G, "log", function(message) logged[#logged + 1] = message end)

local function entity(name, kind, force)
	local result = {name = name, type = kind, force = force or "enemy", valid = true, destroyed = false}
	function result.destroy()
		check(not result.destroyed, name .. " was destroyed more than once")
		result.destroyed = true
		result.valid = false
	end
	return result
end

local function prepare(active_mods, entities, has_castra_surface)
	local searches = 0
	---@type {force?: string}|nil
	local last_filter
	local surface = {
		find_entities_filtered = function(filter)
			searches = searches + 1
			last_filter = filter
			check(#filter.type == 3 and filter.type[1] == "unit-spawner"
				and filter.type[2] == "turret" and filter.type[3] == "unit",
				"migration should search for spawners, turrets and units")
			local found = {}
			for _, candidate in pairs(entities) do
				if filter.force == nil or candidate.force == filter.force then
					found[#found + 1] = candidate
				end
			end
			return found
		end
	}
	rawset(_G, "storage", {})
	rawset(_G, "script", {active_mods = active_mods})
	rawset(_G, "game", {surfaces = has_castra_surface and {castra = surface} or {}})
	return function() return searches end, function() return last_filter end
end

-- Castra Prime's own spawner, tank and collector units must survive the cleanup.
do
	local biter_spawner = entity("biter-spawner", "unit-spawner")
	local worm = entity("small-worm-turret", "turret")
	local biter = entity("small-biter", "unit")
	local collector = entity("data-collector", "unit-spawner")
	local tank = entity("castra-enemy-tank", "unit")
	local collector_unit = entity("data-collector-1", "unit")
	local entities = {biter_spawner, worm, biter, collector, tank, collector_unit}
	local searches, last_filter = prepare({["castra-prime"] = "0.9.5"}, entities, true)

	dofile("migrations/castra-expansion-nests.lua")
	check(storage.castra_expansion_nests_cleared == true, "migration should mark the cleanup complete")
	check(biter_spawner.destroyed and worm.destroyed and biter.destroyed,
		"vanilla spawner, worm and unit should be removed")
	check(not collector.destroyed and not tank.destroyed and not collector_unit.destroyed,
		"Castra Prime's collector and units should survive")
	check(searches() == 1, "migration should search Castra once")
	local migration_filter = last_filter()
	if migration_filter == nil then
		error("migration should search Castra")
	end
	check(migration_filter.force == "enemy", "migration should search only the enemy force")
	check(#logged == 1 and logged[1] == "razi-protocol: removed 3 spawners, worms and units that enemy expansion built on Castra",
		"migration should log the number of removed entities")

	dofile("migrations/castra-expansion-nests.lua")
	check(searches() == 1, "a repeated migration should not search Castra again")
	check(#logged == 1, "a repeated migration should not log again")
end

-- Without Castra Prime, there is nothing for this compatibility migration to clean up.
do
	local biter_spawner = entity("biter-spawner", "unit-spawner")
	local searches = prepare({}, {biter_spawner}, true)
	dofile("migrations/castra-expansion-nests.lua")
	check(not biter_spawner.destroyed and searches() == 0,
		"migration should do nothing when Castra Prime is not active")
	check(storage.castra_expansion_nests_cleared == nil,
		"migration should not mark the cleanup complete without Castra Prime")
	check(#logged == 1, "migration without Castra Prime should not log")
end

-- The completion flag is still set when Castra is not present in the save.
do
	local searches = prepare({["castra-prime"] = "0.9.5"}, {}, false)
	dofile("migrations/castra-expansion-nests.lua")
	check(storage.castra_expansion_nests_cleared == true,
		"migration should mark cleanup complete when Castra is absent")
	check(searches() == 0 and #logged == 1, "missing Castra surface should be a silent no-op")
end

-- K2's hidden turrets are not enemy expansion entities and must survive the cleanup.
do
	local teleporter_turret = entity("kr-planetary-teleporter-turret", "turret", "kr-internal-turrets")
	local tesla_turret = entity("kr-tesla-coil-turret", "turret", "kr-internal-turrets")
	local worm = entity("small-worm-turret", "turret")
	local searches = prepare({["castra-prime"] = "0.9.5"}, {teleporter_turret, tesla_turret, worm}, true)

	dofile("migrations/castra-expansion-nests.lua")
	check(worm.destroyed and not teleporter_turret.destroyed and not tesla_turret.destroyed,
		"migration should remove the enemy worm and preserve K2's hidden turrets")
	check(searches() == 1, "migration should search Castra once")
	check(logged[#logged] == "razi-protocol: removed 1 spawners, worms and units that enemy expansion built on Castra",
		"migration should log only the removed enemy worm")
end

print("test_castra_nests_migration ok")
