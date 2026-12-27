-- Research that asks for a product, or gives a recipe, whose ingredient comes from another technology. The player got
-- the task or the recipe and nothing in the tree told what is missing, so the technology in front requires the source.
-- A pair works only while the recipe still has the ingredient.
local material_gates = {}

local Graph = require("__razi_lib__/lib/technology_graph")

local GATES = {
	-- Electromagnetic science data takes accumulators. Fulgora required them in the base game
	-- (space-age/prototypes/technology.lua:451), the seven-system gates replaced its prerequisites.
	{technology = "planet-discovery-fulgora", source = "electric-energy-accumulators",
		recipe = "kr-electromagnetic-research-data", ingredient = "accumulator"},
	-- The exchanges follow the technology of the native magnet recipe, but its iridium comes later.
	{technology = "razi-modded-vesta-rare-earth-supermagnets", source = "s1_iridium_plate",
		recipe = "razi-modded-vesta-rare-earth-supermagnets", ingredient = "iridium-plate"},
	{technology = "razi-network-lattice-vesta-magnets", source = "s1_iridium_plate",
		recipe = "razi-network-lattice-vesta-magnets", ingredient = "iridium-plate"},
}

local function takes(recipe, ingredient_name)
	for _, ingredient in ipairs(recipe and recipe.ingredients or {}) do
		if ingredient.name == ingredient_name then return true end
	end
	return false
end

function material_gates.data_final_fixes()
	local technologies, recipes = data.raw.technology or {}, data.raw.recipe or {}
	for _, gate in ipairs(GATES) do
		if takes(recipes[gate.recipe], gate.ingredient)
			and Graph.add_prerequisite(technologies, gate.technology, gate.source) then
			log("razi-protocol: " .. gate.technology .. " requires " .. gate.source .. ", " .. gate.recipe
				.. " takes " .. gate.ingredient)
		end
	end
end

return material_gates
