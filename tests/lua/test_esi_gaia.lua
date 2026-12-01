---@diagnostic disable: missing-fields, need-check-nil, undefined-field
-- Exotic Space Industries' Gaia orbits Fulgora and stays optional on the required path
-- (prototypes/compatibility/exotic-space-industries-razi/gaia_orbit.lua, prototypes/world/systems/optional_worlds.lua).
-- Run from the mod root:
--   lua5.2 tests/lua/test_esi_gaia.lua
package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(ok, message)
	if not ok then
		error(message, 2)
	end
end

local module_name = "prototypes.compatibility.exotic-space-industries-razi.gaia_orbit"

local function world(options)
	local planets = {}
	if not options.no_gaia then
		planets.Gaia = {
			name = "Gaia",
			distance = 10,
			orientation = 0.75,
			orbit = { parent = { type = "space-location", name = "star" } },
		}
	end
	if not options.no_fulgora then
		planets.fulgora = { name = "fulgora" }
	end
	if options.gaia_orbit and planets.Gaia then
		planets.Gaia.orbit = options.gaia_orbit
	end

	local calls, logs = {}, {}
	rawset(_G, "data", { raw = { planet = planets } })
	rawset(_G, "mods", options.no_mod and {} or { ["exotic-space-industries-razi"] = "3.2.1" })
	rawset(_G, "log", function(message)
		logs[#logs + 1] = message
	end)
	rawset(_G, "PlanetsLib", {
		update = function(_, updates)
			for _, update in ipairs(updates) do
				calls[#calls + 1] = update
			end
		end,
	})
	package.loaded[module_name] = nil
	return require(module_name), calls, logs
end

local gaia_orbit, calls, logs = world({})
gaia_orbit.data_updates()
check(#calls == 1, "Gaia from the star should get one orbit update")
local update = calls[1]
check(update.type == "planet" and update.name == "Gaia", "the update targets the Gaia planet")
check(update.orbit.parent.type == "planet" and update.orbit.parent.name == "fulgora",
	"Gaia should orbit Fulgora")
check(update.orbit.distance == 5 and update.orbit.orientation == 0.6,
	"Gaia should use the planned orbit radius and turn")
check(#logs == 1
	and logs[1] == "razi-protocol: esi: Gaia now orbits fulgora at distance 5, turn 0.6",
	"the orbit change should log its planet, hub, distance and turn")

gaia_orbit, calls, logs = world({
	gaia_orbit = { parent = { type = "planet", name = "nauvis" }, distance = 10, orientation = 0.75 },
})
gaia_orbit.data_updates()
check(#calls == 0, "Gaia already orbiting another body should stay in place")
check(#logs == 1 and logs[1]:find("already orbits nauvis", 1, true),
	"the existing Gaia orbit should be logged")

gaia_orbit, calls = world({ no_mod = true })
gaia_orbit.data_updates()
check(#calls == 0, "without the ESI fork Gaia should not move")

gaia_orbit, calls = world({ no_gaia = true })
gaia_orbit.data_updates()
check(#calls == 0, "without Gaia nothing moves")

gaia_orbit, calls = world({ no_fulgora = true })
gaia_orbit.data_updates()
check(#calls == 0, "without Fulgora nothing moves")

print("test_esi_gaia: ok")
