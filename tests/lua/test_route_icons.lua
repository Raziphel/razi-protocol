-- Route icon requirements and ownership preservation without Factorio.
package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(condition, message)
	if not condition then error(message, 2) end
end

local external_icon = "__external__/graphics/owned.png"
local external_layers = {{icon = "__external__/graphics/layer.png", icon_size = 32}}
package.loaded["prototypes.world.routes.route_reconcile"] = {
	membership = {
		nauvis = "calidus", muluna = "calidus",
		["sye-solaris"] = "solaris", ["sye-nyxaris"] = "nyxaris",
		arig = "solaris", hyarion = "solaris",
		["sye-vibrant"] = "vibrant", ribbonia = "vibrant",
		secretas = "beetlejuice", ["solar-system-edge"] = "deep-space"
	}
}
local systems={
	nauvis="calidus",muluna="calidus",
	["sye-solaris"]="solaris",["sye-nyxaris"]="nyxaris",
	arig="solaris",hyarion="solaris",
	["sye-vibrant"]="vibrant",ribbonia="vibrant",Gaia="vibrant",fulgora="vibrant",
	secretas="beetlejuice",
	["solar-system-edge"]="deep-space",["shattered-planet"]="deep-space",
	skewer_shattered_planet="deep-space",skewer_lost_beyond="deep-space",
	["oort-cloud"]="deep-space",sol="deep-space",
	["black-hole-approach"]="deep-space",["black-hole"]="deep-space",
	["calidus-bellicos-stargate-calidus"]="aegis"
}
package.loaded["lib.galactic_catalog"]={
	system=function(name) return systems[name] or "unassigned" end
}
rawset(_G, "data", {raw = {['space-connection'] = {
	planetary = {from = "nauvis", to = "muluna", length = 15000},
	interstellar = {from = "sye-solaris", to = "sye-nyxaris", shape = "line"},
	local_line = {from = "arig", to = "hyarion", length = 15000, shape = "line"},
	cross_system_arc = {from = "arig", to = "ribbonia", shape = "arc"},
	asteroid = {from = "razi-umbra-belt-inner", to = "razi-umbra-belt-outer"},
	deep = {from = "secretas", to = "solar-system-edge", length = 155000},
	aegis = {from = "sye-solaris", to = "calidus-bellicos-stargate-calidus", length = 112000},
	deep_internal = {from = "skewer_shattered_planet", to = "skewer_lost_beyond", length = 20000},
	oort = {from = "oort-cloud", to = "sol", length = 20000},
	black_hole = {from = "black-hole-approach", to = "black-hole", length = 20000},
	shattered = {from = "shattered-planet", to = "skewer_shattered_planet", length = 20000},
	external = {icon = external_icon, icon_size = 128},
	layered = {icons = external_layers}
}}})

package.loaded["prototypes.world.routes.route_icons"] = nil
local route_icons = require("prototypes.world.routes.route_icons")
route_icons.data_final_fixes()
local routes = data.raw["space-connection"]

for name, route in pairs(routes) do
	check(route.icon or route.icons, "Missing required icon declaration: " .. name)
end
check(routes.planetary.icon == route_icons.icons.planetary, "Wrong planetary icon")
check(routes.interstellar.icon == route_icons.icons.interstellar, "Wrong interstellar icon")
check(routes.local_line.icon == route_icons.icons.planetary,
	"An intra-system line must not receive the interstellar icon")
check(routes.cross_system_arc.icon == route_icons.icons.interstellar,
	"A cross-system route must receive the interstellar icon regardless of shape")
check(routes.asteroid.icon == route_icons.icons.asteroid, "Wrong asteroid crossing icon")
check(routes.deep.icon == route_icons.icons.deep_space, "Wrong deep-space icon")
check(routes.aegis.icon == route_icons.icons.interstellar,
	"The Aegis approach should use catalog system ownership")
check(routes.deep_internal.icon == route_icons.icons.deep_space,
	"A route between Deep Space locations should use the deep-space icon")
for _,name in ipairs({"oort","black_hole","shattered"}) do
	check(routes[name].icon==route_icons.icons.deep_space,
		"Deep Space route should use the deep-space icon: "..name)
end
check(routes.planetary.icon_size == 64, "Route icon_size does not match the PNG")
check(routes.external.icon == external_icon and routes.external.icon_size == 128,
	"Existing external icon metadata was overwritten")
check(routes.layered.icons == external_layers and routes.layered.icon == nil,
	"Existing external layered icons were overwritten")

local gaia_route={from="Gaia",to="fulgora"}
route_icons.assign(gaia_route,"first_crossing")
check(gaia_route.icon==route_icons.icons.planetary,
	"A same-system Gaia–Fulgora route must not inherit an interstellar icon from its profile name")

local first = routes.interstellar.icon
route_icons.data_final_fixes()
check(routes.interstellar.icon == first, "Route icon assignment is not idempotent")

print("route icon regression fixtures passed")
