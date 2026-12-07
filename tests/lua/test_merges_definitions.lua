-- The merge table pins target ownership, save migrations, and the reviewed decisions for the six shipped pairs.
package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(ok, message)
	if not ok then
		error(message, 2)
	end
end

local function read(path)
	local file = assert(io.open(path, "r"), "Cannot read " .. path)
	local content = file:read("*a")
	file:close()
	return content
end

local definitions = require("prototypes.compatibility.common.merges.definitions")
local info = read("info.json")
local dependency_block = assert(info:match('"dependencies"%s*:%s*(%b[])'), "info.json has no dependencies")
local required = {}
for dependency in dependency_block:gmatch('"([^"]+)"') do
	local prefix = dependency:sub(1, 1)
	local name = dependency
	if prefix == "~" or prefix == "?" or prefix == "+" then
		name = dependency:sub(2)
	end
	if prefix ~= "?" and prefix ~= "+" then
		local mod_name = name:match("^%s*([^%s]+)")
		if mod_name then
			required[mod_name] = true
		end
	end
end

-- Crushing Industry depends on PlanetAthos, and Krastorio2-spaced-out depends on Krastorio2.
local indirect_dependencies = {
	["crushing-industry"] = "PlanetAthos",
	Krastorio2 = "Krastorio2-spaced-out",
}

for _, kind in ipairs({"items", "fluids"}) do
	for _, pair in ipairs(definitions[kind]) do
		check(type(pair.from) == "string" and type(pair.to) == "string", kind .. " pair has no from/to")
		check(type(pair.target_mod) == "string" and pair.target_mod ~= "", pair.from .. " has no target_mod")
		check(type(pair.migration) == "string" and pair.migration ~= "", pair.from .. " has no migration")
		if kind == "fluids" then
			check(pair.barrels == "retire" or pair.barrels == "drain", pair.from .. " has no barrel policy")
		end
		local owner = indirect_dependencies[pair.target_mod]
		check(required[pair.target_mod] or owner and required[owner], pair.from .. " targets non-required mod " .. pair.target_mod)
		local migration = read("migrations/" .. pair.migration)
		local entry = '["' .. pair.from .. '", "' .. pair.to .. '"]'
		check(migration:find(entry, 1, true), pair.migration .. " does not rename " .. pair.from .. " to " .. pair.to)
	end
end

local expected_keep = {
	"el_ALK", "el_ceramic", "el_ceramic_1", "fi_ceramic", "fi_rich_powder",
	"ske_graphite", "ske_high_density_structure", "ske_prometheum_plate",
	"acidthrower-ammo", "acidworking-science-pack-activation", "aqua-regia", "artificial-lichen-colony",
	"artificial-muriatic-soil", "casting-lead", "casting-lead-pellets", "casting-pickled-copper",
	"casting-pickled-copper-cable", "casting-pickled-iron", "casting-pickled-iron-gear-wheel",
	"casting-pickled-iron-stick", "casting-pickled-steel", "holmium-chloride", "hydrogen-chloride",
	"hydrogen-chloride-explosives", "hydrogen-chloride-from-biter-egg", "hydrogen-chloride-from-spoilage",
	"hydrogen-chloride-lead-battery", "hydrogen-chloride-oxidation", "igrys-acidworking-science-pack-activation-enhanced",
	"inert-acidworking-science-pack", "sulfur-chloride-salt-redox", "toxic-rounds-magazine",
}
for _, name in ipairs(expected_keep) do
	local decision = definitions.recipes[name]
	if type(decision) == "table" then
		decision = decision.decision
	end
	check(decision == "keep", name .. " should have a keep decision")
end
local crushed_decision = definitions.recipes.fi_crushed_stone
if crushed_decision then
	crushed_decision = crushed_decision.decision or crushed_decision
end
check(type(crushed_decision) == "table" and crushed_decision.set, "fi_crushed_stone should have a set decision")
for _, name in ipairs({"empty-fu_hydrogen-barrel", "fu_hydrogen-barrel", "fu_hydrogen-flaring", "fu_hydrogen-outlet",
	"kr-burn-fu_hydrogen", "maraxsis-fluid-void-fu_hydrogen", "usnr_aperture_control_ske_graphite"}) do
	check(definitions.recipes[name] == nil, name .. " is a generated recipe and should not need a decision")
end
check(definitions.triggers.ske_gas_giant_platform == "confirm", "ceramic's target trigger should be confirmed")
check(definitions.triggers["graphite-usage"] == "confirm", "graphite's target trigger should be confirmed")
check(definitions.triggers.promethium_plate == "rename", "graphite's source trigger should be renamed")
check(definitions.items[1].stack == "max", "el_ceramic should take the larger stack")

-- Exited migrations remain byte-for-byte frozen (including the titanium barrel pairs).
local expected_merged = [=[{
  "fluid": [
    ["fu_hydrogen", "kr-hydrogen"],
    ["fu_oxygen", "kr-oxygen"]
  ],
  "item": [
    ["fu_hydrogen-barrel", "kr-hydrogen-barrel"],
    ["fu_oxygen-barrel", "kr-oxygen-barrel"],
    ["fu_hydrogen-titanium-barrel", "kr-hydrogen-titanium-barrel"],
    ["fu_oxygen-titanium-barrel", "kr-oxygen-titanium-barrel"],
    ["el_ceramic", "ceramic"],
    ["fi_crushed_stone", "stone-crushed"],
    ["ske_graphite", "graphite"]
  ]
}
]=]
local expected_shared = [=[{
  "fluid": [
    ["hydrogen-chloride", "kr-hydrogen-chloride"]
  ],
  "item": [
    ["hydrogen-chloride-barrel", "kr-hydrogen-chloride-barrel"],
    ["hydrogen-chloride-titanium-barrel", "kr-hydrogen-chloride-titanium-barrel"]
  ]
}
]=]
check(read("migrations/merged-materials.json") == expected_merged, "merged-materials.json changed")
check(read("migrations/shared-fluids.json") == expected_shared, "shared-fluids.json changed")

print("test_merges_definitions: ok")
