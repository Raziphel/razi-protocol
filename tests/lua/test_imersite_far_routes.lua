-- Imersite-Asteroids' belts on the far routes, on a mocked data.raw.
package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(ok, message)
	if not ok then
		error(message, 2)
	end
end

if not table.deepcopy then
	local function deepcopy(value)
		if type(value) ~= "table" then
			return value
		end
		local copy = {}
		for key, entry in pairs(value) do
			copy[key] = deepcopy(entry)
		end
		return copy
	end
	table.deepcopy = deepcopy -- luacheck: ignore 122
end

local logs = {}
rawset(_G, "log", function(message) logs[#logs + 1] = message end)
rawset(_G, "mods", {["Imersite-Asteroids"] = "1.3.0"})
package.loaded["__Imersite-Asteroids__.imersite-asteroids-spawn-definitions"] = {
	inner_imersite_asteroid_belt = "inner",
	outer_imersite_asteroid_belt = "outer",
	inner_planet_asteroids = "orbit",
	spawn_definitions = function(profile)
		return {{type = "asteroid-chunk", asteroid = "imersite-asteroid-chunk", profile = profile}}
	end,
}

local function route(from, to)
	return {from = from, to = to, asteroid_spawn_definitions = {{type = "asteroid", asteroid = "small-metallic-asteroid"}}}
end

local function belt(connection)
	for _, definition in ipairs(connection.asteroid_spawn_definitions) do
		if definition.asteroid == "imersite-asteroid-chunk" then
			return definition.profile
		end
	end
end

-- The routes as they are before the route reconciler (prototypes/world/systems/beetlejuice.lua).
local routes = {
	["sye-beetlejuice-cubium"] = route("sye-beetlejuice", "cubium"),
	["secretas-frozeta"] = route("secretas", "frozeta"),
	["tenebris-crucible-orbit"] = route("tenebris", "crucible-orbit"),
	["crucible-orbit-vesta"] = route("crucible-orbit", "vesta"),
	["cubium-secretas"] = route("cubium", "secretas"),
	["solar-system-edge-nexus"] = route("solar-system-edge", "nexus"),
}
rawset(_G, "data", {raw = {["space-connection"] = routes, planet = {}, ["space-location"] = {}}})
local far_space_belts = require("prototypes.compatibility.Imersite-Asteroids.far_space_belts")
far_space_belts.data_final_fixes()
for _, name in ipairs({"sye-beetlejuice-cubium", "secretas-frozeta", "tenebris-crucible-orbit"}) do
	check(belt(routes[name]) == "inner", name .. " has the inner imersite belt")
end
check(belt(routes["crucible-orbit-vesta"]) == "inner",
	"crucible-orbit-vesta has the belt that the route reconciler moves to the Umbra crossing")
check(belt(routes["solar-system-edge-nexus"]) == "outer", "the way to Nexus has the outer imersite belt")
check(belt(routes["cubium-secretas"]) == nil, "Cubium to Secretas has no imersite belt")

print("test_imersite_far_routes: ok")
