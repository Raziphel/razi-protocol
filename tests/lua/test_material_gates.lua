---@diagnostic disable: missing-fields, need-check-nil, inject-field
-- A technology requires the source of the material that its task or its recipe takes.
-- Run from the mod root with the library bootstrap: tests/run.sh
package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(ok, message)
	if not ok then
		error(message, 2)
	end
end

local logs = {}
rawset(_G, "log", function(line)
	logs[#logs + 1] = line
end)

local gates = require("prototypes.technology.gates.material_gates")

local function run(technologies, recipes)
	logs = {}
	rawset(_G, "data", {raw = {technology = technologies, recipe = recipes}})
	gates.data_final_fixes()
end

local function prerequisites(technologies, name)
	return table.concat(technologies[name].prerequisites or {}, ",")
end

local function recipe(ingredient)
	return {ingredients = {{type = "item", name = "iron-plate", amount = 1}, {type = "item", name = ingredient, amount = 1}}}
end

local expected = {
	{"planet-discovery-fulgora", "electric-energy-accumulators", "kr-electromagnetic-research-data", "accumulator"},
	{"razi-modded-vesta-rare-earth-supermagnets", "s1_iridium_plate",
		"razi-modded-vesta-rare-earth-supermagnets", "iridium-plate"},
	{"razi-network-lattice-vesta-magnets", "s1_iridium_plate", "razi-network-lattice-vesta-magnets", "iridium-plate"},
}

for _, gate in ipairs(expected) do
	local name, source, recipe_name, ingredient = gate[1], gate[2], gate[3], gate[4]
	local technologies = {[name] = {prerequisites = {"start"}}, [source] = {}, start = {}}
	run(technologies, {[recipe_name] = recipe(ingredient)})
	check(prerequisites(technologies, name) == "start," .. source, name .. " requires " .. source)
	check(#logs == 1, name .. " is logged")
	run(technologies, {[recipe_name] = recipe(ingredient)})
	check(#logs == 0, name .. ": a second run changes nothing")

	technologies = {[name] = {}, [source] = {}}
	run(technologies, {[recipe_name] = recipe("copper-plate")})
	check(prerequisites(technologies, name) == "", name .. ": the recipe no longer takes " .. ingredient)
	run(technologies, {})
	check(prerequisites(technologies, name) == "", name .. ": no recipe, no change")

	technologies = {[name] = {}}
	run(technologies, {[recipe_name] = recipe(ingredient)})
	check(prerequisites(technologies, name) == "", name .. ": no source, no change")

	-- The source behind the technology itself, also through a third one, would close a loop.
	technologies = {[name] = {}, middle = {prerequisites = {name}}, [source] = {prerequisites = {"middle"}}}
	run(technologies, {[recipe_name] = recipe(ingredient)})
	check(prerequisites(technologies, name) == "" and #logs == 0, name .. ": no loop")
end

run({}, nil)
check(#logs == 0, "nothing happens without the optional mods")

print("test_material_gates: ok")
