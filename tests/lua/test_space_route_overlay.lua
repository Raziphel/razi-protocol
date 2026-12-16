---@diagnostic disable: missing-fields, assign-type-mismatch, need-check-nil, param-type-mismatch, undefined-field
-- Space Route Overlay gets a SRO_connections_definition with the level style rp1-rp10 on every route
-- (prototypes/compatibility/space-route-overlay/danger_definitions.lua).
-- Run from the mod root:
--   lua5.2 tests/lua/test_space_route_overlay.lua
package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(ok, message)
	if not ok then
		error(message, 2)
	end
end

local logs = {}
rawset(_G, "log", function(message) logs[#logs + 1] = message end)
local route_levels = { ["a-b"] = 3, ["b-c"] = 12, ["c-d"] = 0, ["aegis-bellicos-connection"] = 7,
	["gargante-black-hole-to-white-hole"] = 5 }
local foreign_definition = {
	name = "gargante-black-hole-to-white-hole",
	style = "p5",
	scale = 0.15,
	resolution_increase = 0.2,
	patterns = {{type = "chevron", amp = 0.6, stretch = 1, offset = 0, deg_amount = 0.8}},
}
rawset(_G, "data", {raw = {
	["space-connection"] = {
		["a-b"] = {name = "a-b", from = "a", to = "b"},
		["b-c"] = {name = "b-c", from = "b", to = "c"},
		["c-d"] = {name = "c-d", from = "c", to = "d"},
		["aegis-bellicos-connection"] = {name = "aegis-bellicos-connection", from = "x", to = "y"},
		["gargante-black-hole-to-white-hole"] = {
			name = "gargante-black-hole-to-white-hole", from = "gargante-black-hole", to = "gargante-white-hole",
			SRO_connections_definition = foreign_definition,
		},
	},
	["utility-sprites"] = {default = {starmap_star = {layers = {{filename = "__core__/graphics/icons/starmap-star.png"}}}}},
}})

local definitions = require("prototypes.compatibility.space-route-overlay.danger_definitions")

check(definitions.style(1) == "rp1" and definitions.style(10) == "rp10", "levels 1 and 10")
check(definitions.style(0) == "rp1" and definitions.style(14) == "rp10" and definitions.style(nil) == "rp1", "clamped")
check(definitions.style(4.6) == "rp4", "fraction rounds down")

local owner = {route_color_level = function(route) return route_levels[route.name] end}
local routes = data.raw["space-connection"]
local startup = {}
rawset(_G, "settings", {startup = startup})
rawset(_G, "mods", {["bellicos-and-aegis"] = "0.4.7"})
local count = definitions.data_final_fixes(owner)
check(routes["gargante-black-hole-to-white-hole"].SRO_connections_definition == foreign_definition, "the foreign definition is kept intact")
check(foreign_definition.style == "p5" and foreign_definition.patterns[1].type == "chevron", "foreign style and patterns are preserved")
check(count == 3, "three routes handed over, got " .. count)
check(routes["aegis-bellicos-connection"].SRO_connections_definition == nil, "Aegis routes keep the art of Space Route Overlay")
check(routes["a-b"].SRO_connections_definition.style == "rp3", "level 3")
check(routes["b-c"].SRO_connections_definition.style == "rp10", "level above 10")
check(routes["c-d"].SRO_connections_definition.name == "c-d", "definition names its route")
check(routes["a-b"].SRO_connections_definition.shape == nil, "shape comes from the route")
check(logs[1] == "razi-protocol: Space Route Overlay kept 1 foreign route definitions: gargante-black-hole-to-white-hole", "foreign route is named in one log line")
check(logs[2] == "razi-protocol: Space Route Overlay draws 3 routes in the colours of their levels 1-10", "summary counts only Razi definitions")

route_levels["a-b"] = 8
check(definitions.data_final_fixes(owner) == 3, "second pass hands over Razi routes")
check(routes["a-b"].SRO_connections_definition.style == "rp8", "second pass refreshes Razi definitions")
check(routes["gargante-black-hole-to-white-hole"].SRO_connections_definition == foreign_definition, "second pass keeps the foreign definition")

-- in library mode Space Route Overlay draws only definitions, so the Aegis routes get one too
startup["SRO-use-as-library"] = {value = true}
check(definitions.data_final_fixes(owner) == 4, "library mode: every route without a foreign definition")
check(routes["aegis-bellicos-connection"].SRO_connections_definition.style == "rp7", "library mode: Aegis level")
check(routes["gargante-black-hole-to-white-hole"].SRO_connections_definition == foreign_definition, "library mode keeps the foreign definition")

print("test_space_route_overlay: ok")
