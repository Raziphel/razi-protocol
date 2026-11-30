local M = {}

M.PLANET = "Gaia"
M.HUB = "fulgora"
M.RADIUS = 5
M.TURN = 0.6

local function note(message)
	if log then
		log("razi-protocol: esi: " .. message)
	end
end

-- ESI defines Gaia from the star and adds a Nauvis shortcut
-- (exotic-space-industries-razi/prototypes/alien_structures/gaia-planet.lua:5-9, 103-111).
-- Razi places the planet with its approved Fulgora side route.
function M.data_updates()
	if not (mods and mods["exotic-space-industries-razi"]) then
		return
	end

	local planets = data.raw.planet or {}
	local gaia, hub = planets[M.PLANET], planets[M.HUB]
	if not (gaia and hub) then
		return
	end

	local orbit = rawget(gaia, "orbit")
	local parent = orbit and orbit.parent
	if parent and parent.name ~= "star" then
		note("Gaia already orbits " .. tostring(parent.name) .. "; left in place")
		return
	end

	PlanetsLib:update({{
		type = "planet",
		name = M.PLANET,
		orbit = {
			parent = { type = "planet", name = M.HUB },
			distance = M.RADIUS,
			orientation = M.TURN,
		},
	}})
	note(string.format("%s now orbits %s at distance %g, turn %g",
		M.PLANET, M.HUB, M.RADIUS, M.TURN))
end

return M
