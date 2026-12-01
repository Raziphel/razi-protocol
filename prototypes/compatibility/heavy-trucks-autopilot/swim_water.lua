-- Noxys Swimming takes the player layer off the water tiles a character swims in (Noxys_Swimming-Updated/data.lua:10-13),
-- so a car's mask (player, car, train, is_object) no longer meets them and vehicles drive into lakes. The autopilot of
-- Heavy Trucks asks the pathfinder for a route with the truck's own mask (heavy-trucks-autopilot scripts/drive.lua:841),
-- which then crosses the water, while its route check stops for every tile with the water_tile layer
-- (scripts/drive.lua:326-338): the truck brakes, asks again, gets the same route through the water and wanders.
-- The swimming water gets its own layer, and the trucks the autopilot drives collide with it: their routes go round the
-- lakes again. Characters still swim, other vehicles are unchanged.
local swim_water = {}

local LAYER = "razi-swim-water"
local NOXYS_WATER = {"water", "water-green", "water-wube", "deepwater", "deepwater-green"}

local function swimmable(tile)
	local layers = tile and tile.collision_mask and tile.collision_mask.layers
	return layers ~= nil and layers.water_tile == true and not layers.player
end

local function car_mask(car)
	if car.collision_mask then
		return car.collision_mask
	end
	-- the default mask of a car (core/lualib/collision-mask-defaults.lua)
	car.collision_mask = {layers = {player = true, car = true, train = true, is_object = true}, consider_tile_transitions = true}
	return car.collision_mask
end

function swim_water.data_final_fixes()
	if not (mods["Noxys_Swimming-Updated"] and mods["heavy-trucks-autopilot"]) then
		return
	end
	local registry = data.raw["mod-data"] and data.raw["mod-data"]["heavy-trucks-autopilot"]
	local vehicles = registry and registry.data and registry.data.vehicles --[[@as table<string, table>?]]
	if not vehicles or not data.raw.car or not data.raw.tile then
		return
	end

	local tiles = {}
	for _, name in ipairs(NOXYS_WATER) do
		local tile = data.raw.tile[name]
		if swimmable(tile) and not tile.collision_mask.layers[LAYER] then
			tiles[#tiles + 1] = name
		end
	end
	local cars = {}
	for name in pairs(vehicles) do
		local car = data.raw.car[name]
		local layers = car and (car.collision_mask and car.collision_mask.layers or {player = true})
		if layers and layers.player and not layers[LAYER] then
			cars[#cars + 1] = name
		end
	end
	if #tiles == 0 and #cars == 0 then
		return
	end
	table.sort(cars)

	if not (data.raw["collision-layer"] and data.raw["collision-layer"][LAYER]) then
		data:extend({{type = "collision-layer", name = LAYER}})
	end
	for _, name in ipairs(tiles) do
		data.raw.tile[name].collision_mask.layers[LAYER] = true
	end
	for _, name in ipairs(cars) do
		car_mask(data.raw.car[name]).layers[LAYER] = true
	end
	log("razi-protocol: " .. LAYER .. " on tiles " .. table.concat(tiles, ", ") .. " and autopilot trucks " .. table.concat(cars, ", "))
end

return swim_water
