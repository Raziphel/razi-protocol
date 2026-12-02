if not mods["moon-eneas"] then
	return
end

if not (data.raw.planet and data.raw.planet["eneas"]) then
	return
end

PlanetsLib:update({
	{
		type = "planet",
		name = "eneas",
		distance = nil,
		orientation = nil,
		orbit = {
			parent = {
				type = "planet",
				name = "nauvis",
			},
			distance = 7,
			orientation = 0.82,
		},
	},
})

require("util")
local profiles = require("prototypes.world.asteroids.asteroid_profiles")

deleteRoutesBetween("nauvis", "eneas")

data:extend({
	{
		type = "space-connection",
		name = "nauvis-eneas",
		from = "nauvis",
		to = "eneas",
		length = 8000,
		asteroid_spawn_definitions = profiles.create("starter")
	},
})
