-- Data stage: deposits leave Nauvis only when their replacement path is available (data-final-fixes.lua).
-- Run from the mod root: lua5.2 tests/lua/test_nauvis_resources.lua
package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(ok, message)
	if not ok then
		error(message, 2)
	end
end

local function sorted_keys(entries)
	local keys = {}
	for key in pairs(entries or {}) do
		keys[#keys + 1] = key
	end
	table.sort(keys)
	return keys
end

local function same_array(actual, expected, message)
	check(#actual == #expected, message .. ": expected " .. #expected .. " entries, got " .. #actual)
	for index, value in ipairs(expected) do
		check(actual[index] == value, message .. ": unexpected entry at " .. index .. ": " .. tostring(actual[index]))
	end
end

local function signature(value)
	if type(value) ~= "table" then
		return tostring(value)
	end
	local keys = sorted_keys(value)
	local parts = {}
	for _, key in ipairs(keys) do
		parts[#parts + 1] = tostring(key) .. "=" .. signature(value[key])
	end
	return "{" .. table.concat(parts, ",") .. "}"
end

local resources = require("lib.nauvis_resources")
local data_fixes = require("prototypes.compatibility.common.nauvis_resources")
local expected_kept = {
	"coal", "copper-ore", "crude-oil", "iron-ore", "stone", "uranium-ore",
	"kr-rare-metal-ore", "lead-ore", "tin-ore", "titanium-ore", "ei-gold-patch",
}

same_array(resources.kept, expected_kept, "the shared Nauvis whitelist")

local all_mods = {
	["Krastorio2-spaced-out"] = "1",
	["Imersite-Asteroids"] = "1",
	bzzirconium = "1",
	bzcarbon = "1",
	["exotic-space-industries-razi"] = "1",
	bzlead = "1",
}

local entry = {name = "kr-imersite", mods = {"Krastorio2-spaced-out", "Imersite-Asteroids"}}
check(resources.is_moved(entry, all_mods, { ["kr-imersite"] = {type = "resource"} }, nil),
	"all required mods and the resource are enough when no recipe is required")
check(not resources.is_moved(entry, { ["Krastorio2-spaced-out"] = "1" }, { ["kr-imersite"] = {type = "resource"} }, nil),
	"a missing required mod keeps the resource")
check(not resources.is_moved(entry, all_mods, {}, nil), "a missing resource keeps the resource")
check(not resources.is_moved(entry, all_mods, { ["kr-imersite"] = {type = "item"} }, nil),
	"a prototype that is not a resource is rejected")
check(not resources.is_moved({name = "zircon", mods = {"bzzirconium"}, recipe = "razi-zircon-from-sand"},
	all_mods, {zircon = {type = "resource"}}, {}), "a missing replacement recipe keeps the resource")
check(resources.is_moved({name = "zircon", mods = {"bzzirconium"}}, all_mods,
	{zircon = {type = "resource"}}, nil), "entries without a recipe do not require a recipe table")
check(not resources.is_moved({name = "ei-lead-patch", mods = {"bzlead"}, recipe = "ei-molten-lead-plate",
	ingredient = "lead-plate"}, all_mods, { ["ei-lead-patch"] = {type = "resource"} },
	{["ei-molten-lead-plate"] = {ingredients = {{name = "ei-lead-ingot"}}}}),
	"the ESI deposit stays when the bridge recipe still uses ei-lead-ingot")
check(not resources.is_moved({name = "ei-lead-patch", mods = {"bzlead"}, recipe = "ei-molten-lead-plate",
	ingredient = "lead-plate"}, all_mods, { ["ei-lead-patch"] = {type = "resource"} },
	{["ei-molten-lead-plate"] = {ingredients = {{type = "fluid", name = "lead-plate"}}}}),
	"a same-named fluid is not the replacement item")
check(resources.is_moved({name = "ei-lead-patch", mods = {"bzlead"}, recipe = "ei-molten-lead-plate",
	ingredient = "lead-plate"}, all_mods, { ["ei-lead-patch"] = {type = "resource"} },
	{["ei-molten-lead-plate"] = {ingredients = {{type = "item", name = "lead-plate"}}}}),
	"the ESI deposit can move when the bridge recipe uses lead-plate")

local nauvis_resource_names = {
	"coal", "copper-ore", "crude-oil", "iron-ore", "stone", "uranium-ore", "kr-rare-metal-ore",
	"kr-mineral-water", "kr-imersite", "lead-ore", "tin-ore", "titanium-ore", "zircon", "graphite",
	"ei-gold-patch", "ei-lead-patch",
}

local function make_world(options)
	options = options or {}
	local logs = {}
	local active_mods = {}
	for name, version in pairs(all_mods) do
		if name ~= options.missing_mod then
			active_mods[name] = version
		end
	end

	local raw = {resource = {}, item = {}, recipe = {}, planet = {}, ["autoplace-control"] = { ["kr-imersite"] = {type = "autoplace-control"} }}
	local nauvis_controls = {}
	local nauvis_entities = {}
	for _, name in ipairs(nauvis_resource_names) do
		raw.resource[name] = {type = "resource", name = name, autoplace = {probability_expression = "1"}}
		nauvis_controls[name] = {frequency = 1}
		nauvis_entities[name] = {frequency = 1}
	end

	for _, recipe_name in ipairs({"razi-zircon-from-sand", "razi-graphite-from-coke", "razi-mineral-water"}) do
		raw.recipe[recipe_name] = {ingredients = {{type = "item", name = "some-input"}}}
	end
	raw.item["ei-lead-chunk"] = {type = "item", name = "ei-lead-chunk"}
	for _, recipe_name in ipairs({"ei-lead-ingot", "ei-lead-ingot-metalworks", "ei-lead-chunk-purifier"}) do
		raw.recipe[recipe_name] = {ingredients = {{type = "item", name = "ei-lead-chunk"}}}
	end
	if options.missing_recipe ~= "razi-zircon-from-sand" then
		raw.recipe["razi-zircon-from-sand"] = {ingredients = {{type = "item", name = "kr-sand"}}}
	else
		raw.recipe["razi-zircon-from-sand"] = nil
	end
	raw.recipe["ei-molten-lead-plate"] = {
		ingredients = {{type = "item", name = options.lead_ingredient or "lead-plate"}},
	}

	raw.planet.nauvis = {
		map_gen_settings = {
			autoplace_controls = nauvis_controls,
			autoplace_settings = {entity = {settings = nauvis_entities}},
		},
	}
	if not options.no_fulgora then
		raw.planet.fulgora = options.sparse_fulgora and {} or {
			map_gen_settings = {
				autoplace_controls = {},
				autoplace_settings = {entity = {settings = {}}},
			},
		}
	end

	rawset(_G, "mods", active_mods)
	rawset(_G, "data", {raw = raw})
	rawset(_G, "log", function(message) logs[#logs + 1] = message end)
	return {raw = raw, logs = logs}
end

local function fulgora_map_settings(world)
	local fulgora_planet = world.raw.planet.fulgora
	if not fulgora_planet then
		error("the test world must include Fulgora")
	end
	return assert(fulgora_planet.map_gen_settings)
end

local function nauvis_controls(world)
	return world.raw.planet.nauvis.map_gen_settings.autoplace_controls
end

local function nauvis_entity_settings(world)
	return world.raw.planet.nauvis.map_gen_settings.autoplace_settings.entity.settings
end

local function assert_nauvis_keeps(world, expected, message)
	same_array(sorted_keys(nauvis_controls(world)), expected, message .. " controls")
	same_array(sorted_keys(nauvis_entity_settings(world)), expected, message .. " entity placements")
	for name in pairs(nauvis_entity_settings(world)) do
		check(world.raw.resource[name] and world.raw.resource[name].type == "resource", message .. ": " .. name .. " is a resource")
	end
end

-- With every recommended mod and replacement, Nauvis keeps exactly the approved resources and Fulgora gains Imersite.
local world = make_world()
local imersite_autoplace = world.raw.resource["kr-imersite"].autoplace
data_fixes.data_final_fixes()
assert_nauvis_keeps(world, sorted_keys((function()
	local result = {}
	for _, name in ipairs(expected_kept) do result[name] = true end
	return result
end)()), "the complete world")
local imersite_name = "kr-imersite"
local fulgora = fulgora_map_settings(world)
local fulgora_entity_settings = assert(rawget(fulgora["autoplace_settings"], "entity"))["settings"]
check(fulgora["autoplace_controls"][imersite_name] ~= nil
	and rawget(fulgora_entity_settings, imersite_name) ~= nil,
	"Fulgora receives Imersite in both map generation tables")
check(#sorted_keys(fulgora["autoplace_controls"]) == 1
	and #sorted_keys(fulgora_entity_settings) == 1,
	"the Fulgora transfer adds no other resources")
check(world.raw.resource["kr-imersite"].autoplace == imersite_autoplace,
	"the source resource autoplace formula stays untouched")
check(#world.logs == 14, "each Nauvis removal, Fulgora addition and hidden Factoriopedia entry is logged")
for _, name in ipairs({"kr-imersite", "zircon", "graphite", "kr-mineral-water", "ei-lead-patch"}) do
	local found = false
	for _, message in ipairs(world.logs) do
		if message:find(name, 1, true) then found = true end
	end
	check(found, "the log includes " .. name)
end
for _, name in ipairs({"zircon", "graphite", "kr-mineral-water", "ei-lead-patch"}) do
	check(world.raw.resource[name].hidden_in_factoriopedia == true, name .. " is hidden in Factoriopedia")
	check(world.raw.resource[name].hidden == nil, name .. " stays usable")
end
check(world.raw.resource["kr-imersite"].hidden_in_factoriopedia == nil, "Imersite stays visible on Fulgora")
check(world.raw.item["ei-lead-chunk"].hidden_in_factoriopedia == true, "the lead chunk is hidden in Factoriopedia")
check(world.raw.item["ei-lead-chunk"].hidden == nil, "the lead chunk stays usable")
for _, name in ipairs({"ei-lead-ingot", "ei-lead-ingot-metalworks", "ei-lead-chunk-purifier"}) do
	check(world.raw.recipe[name].hidden_in_factoriopedia == true, name .. " is hidden in Factoriopedia")
	check(world.raw.recipe[name].hidden == nil, name .. " stays usable")
end

local after_first_pass = signature(world.raw.planet)
local log_count = #world.logs
data_fixes.data_final_fixes()
check(signature(world.raw.planet) == after_first_pass and #world.logs == log_count,
	"a repeated pass makes no changes and emits no duplicate logs")

-- Without Imersite-Asteroids, Imersite stays on Nauvis and Fulgora is untouched.
world = make_world({missing_mod = "Imersite-Asteroids"})
data_fixes.data_final_fixes()
check(nauvis_controls(world)["kr-imersite"] and nauvis_entity_settings(world)["kr-imersite"],
	"Imersite stays on Nauvis without Imersite-Asteroids")
fulgora = fulgora_map_settings(world)
check(next(fulgora.autoplace_controls) == nil
	and next(fulgora.autoplace_settings.entity.settings) == nil,
	"Fulgora stays untouched without Imersite-Asteroids")

-- Lead remains when bzlead is absent or the ESI bridge still consumes its native ingot.
world = make_world({missing_mod = "bzlead"})
data_fixes.data_final_fixes()
check(nauvis_controls(world)["ei-lead-patch"] and nauvis_entity_settings(world)["ei-lead-patch"],
	"the ESI lead deposit stays without bzlead")

world = make_world({lead_ingredient = "ei-lead-ingot"})
data_fixes.data_final_fixes()
check(nauvis_controls(world)["ei-lead-patch"] and nauvis_entity_settings(world)["ei-lead-patch"],
	"the ESI lead deposit stays when the bridge has not switched to lead-plate")
check(world.raw.resource["ei-lead-patch"].hidden_in_factoriopedia == nil,
	"the ESI lead deposit stays visible while the bridge takes ei-lead-ingot")
check(world.raw.item["ei-lead-chunk"].hidden_in_factoriopedia == nil,
	"the lead chunk stays visible while the bridge takes ei-lead-ingot")
for _, name in ipairs({"ei-lead-ingot", "ei-lead-ingot-metalworks", "ei-lead-chunk-purifier"}) do
	check(world.raw.recipe[name].hidden_in_factoriopedia == nil,
		name .. " stays visible while the bridge takes ei-lead-ingot")
end

world = make_world({lead_ingredient = "lead-plate"})
data_fixes.data_final_fixes()
check(nauvis_controls(world)["ei-lead-patch"] == nil and nauvis_entity_settings(world)["ei-lead-patch"] == nil,
	"the ESI lead deposit moves when the bridge uses lead-plate")

-- A moved resource is visible if either planet map-gen table still places it.
world = make_world()
world.raw.planet.fulgora.map_gen_settings.autoplace_settings.entity.settings.zircon = {}
data_fixes.data_final_fixes()
check(world.raw.resource.zircon.hidden_in_factoriopedia == nil
	and world.raw.resource.graphite.hidden_in_factoriopedia == true,
	"zircon on another planet's entity settings stays visible while graphite is hidden")

world = make_world()
world.raw.planet.fulgora.map_gen_settings.autoplace_controls.zircon = {}
data_fixes.data_final_fixes()
check(world.raw.resource.zircon.hidden_in_factoriopedia == nil
	and world.raw.resource.graphite.hidden_in_factoriopedia == true,
	"zircon on another planet's autoplace controls stays visible while graphite is hidden")

-- Without BZ Lead the deposit and every lead leftover stay visible.
world = make_world({missing_mod = "bzlead"})
data_fixes.data_final_fixes()
check(world.raw.resource["ei-lead-patch"].hidden_in_factoriopedia == nil
	and world.raw.item["ei-lead-chunk"].hidden_in_factoriopedia == nil,
	"the lead deposit and chunk stay visible without bzlead")
for _, name in ipairs({"ei-lead-ingot", "ei-lead-ingot-metalworks", "ei-lead-chunk-purifier"}) do
	check(world.raw.recipe[name].hidden_in_factoriopedia == nil, name .. " stays visible without bzlead")
end

-- Prototypes hidden by another data-stage pass are not changed or logged again.
world = make_world()
world.raw.resource.zircon.hidden_in_factoriopedia = true
world.raw.item["ei-lead-chunk"].hidden = true
data_fixes.data_final_fixes()
check(world.raw.resource.zircon.hidden_in_factoriopedia == true, "an already hidden resource stays hidden")
check(world.raw.item["ei-lead-chunk"].hidden == true
	and world.raw.item["ei-lead-chunk"].hidden_in_factoriopedia == nil,
	"an already hidden item does not gain hidden_in_factoriopedia")
for _, message in ipairs(world.logs) do
	check(message ~= "razi-protocol: nauvis resources: zircon (resource) is hidden in Factoriopedia",
		"an already hidden resource is not logged")
	check(message ~= "razi-protocol: nauvis resources: ei-lead-chunk (item) is hidden in Factoriopedia",
		"an already hidden item is not logged")
end

-- Entries may declare only one leftover prototype type.
world = make_world()
world.raw.resource["test-recipe-only-resource"] = {type = "resource"}
world.raw.recipe["test-recipe-only"] = {}
resources.moved[#resources.moved + 1] = {
	name = "test-recipe-only-resource",
	leftovers = {recipe = {"test-recipe-only", "test-missing-recipe-only"}},
}
data_fixes.data_final_fixes()
check(world.raw.recipe["test-recipe-only"].hidden_in_factoriopedia == true,
	"a recipe-only leftover is hidden")
table.remove(resources.moved)

world.raw.resource["test-item-only-resource"] = {type = "resource"}
world.raw.item["test-item-only"] = {}
resources.moved[#resources.moved + 1] = {
	name = "test-item-only-resource",
	leftovers = {item = {"test-item-only", "test-missing-item-only"}},
}
data_fixes.data_final_fixes()
check(world.raw.item["test-item-only"].hidden_in_factoriopedia == true,
	"an item-only leftover is hidden")
table.remove(resources.moved)

world = make_world({missing_recipe = "razi-zircon-from-sand"})
data_fixes.data_final_fixes()
check(nauvis_controls(world).zircon and nauvis_entity_settings(world).zircon,
	"zircon stays when its replacement recipe is missing")

world = make_world({sparse_fulgora = true})
data_fixes.data_final_fixes()
fulgora = fulgora_map_settings(world)
check(fulgora.autoplace_controls["kr-imersite"]
	and fulgora.autoplace_settings.entity.settings["kr-imersite"],
	"missing Fulgora map settings tables are created for Imersite")

world = make_world()
world.raw["autoplace-control"]["kr-imersite"] = nil
data_fixes.data_final_fixes()
check(nauvis_controls(world)["kr-imersite"] == nil and nauvis_entity_settings(world)["kr-imersite"] == nil,
	"Imersite leaves Nauvis even if its Fulgora control prototype is absent")
fulgora = fulgora_map_settings(world)
check(next(fulgora.autoplace_controls) == nil
	and next(fulgora.autoplace_settings.entity.settings) == nil,
	"Imersite is not added to Fulgora without its autoplace-control prototype")

-- Imersite still leaves Nauvis when Fulgora is not present in the prototype set.
world = make_world({no_fulgora = true})
data_fixes.data_final_fixes()
check(nauvis_controls(world)["kr-imersite"] == nil and nauvis_entity_settings(world)["kr-imersite"] == nil,
	"Imersite is removed from Nauvis without a Fulgora prototype")

rawset(_G, "mods", nil)
rawset(_G, "data", nil)
rawset(_G, "log", nil)
print("test_nauvis_resources: ok")
