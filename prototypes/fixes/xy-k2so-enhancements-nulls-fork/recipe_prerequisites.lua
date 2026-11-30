-- xy-k2so-enhancements-nulls-fork 0.8.6 puts Krastorio items into recipes of other mods without the research they need:
-- - the advanced chemical plant into the recipe of the Paracelsin electrochemical plant (patches/entity.lua:47-53). The
--   mod makes planet-discovery-paracelsin require its technology (patches/technology.lua:35), but the progression of this
--   mod sets the prerequisites of planet-discovery-paracelsin anew (prototypes/technology/systems/progression.lua);
-- - the superior inserter into the recipe of the Secretas hyper inserter (fixes/recipe.lua:172-178). The mod only moves
--   hyper-inserter behind golden-science-pack (patches/technology.lua:38-63), and kr-superior-inserters is not on that path.
-- Either machine could be researched before the item its recipe needs. Its technology then requires the technology of
-- that item when nothing before it does.
local recipe_prerequisites = {}

local CASES = {
	{technology = "electrochemical-plant", recipe = "electrochemical-plant", ingredient = "kr-advanced-chemical-plant",
		required = "kr-advanced-chemical-plant"},
	{technology = "hyper-inserter", recipe = "hyper-inserter", ingredient = "kr-superior-inserter",
		required = "kr-superior-inserters"},
}

local function needs_ingredient(recipe_name, ingredient_name)
	local recipe = data.raw.recipe and data.raw.recipe[recipe_name]
	for _, ingredient in ipairs(recipe and recipe.ingredients or {}) do
		if ingredient.name == ingredient_name then
			return true
		end
	end

	return false
end

-- Whether the technology requires `name`, directly or through its prerequisites.
local function requires(technologies, start, name)
	local seen, queue = {}, {start}
	while #queue > 0 do
		local technology = technologies[table.remove(queue)]
		for _, prerequisite in ipairs(technology and technology.prerequisites or {}) do
			if prerequisite == name then
				return true
			end
			if not seen[prerequisite] then
				seen[prerequisite] = true
				queue[#queue + 1] = prerequisite
			end
		end
	end

	return false
end

function recipe_prerequisites.data_final_fixes()
	local technologies = data.raw.technology or {}
	for _, case in ipairs(CASES) do
		local technology = technologies[case.technology]
		if technology and technologies[case.required] and needs_ingredient(case.recipe, case.ingredient)
			and not requires(technologies, case.technology, case.required) then
			technology.prerequisites = technology.prerequisites or {}
			table.insert(technology.prerequisites, case.required)
			log("razi-protocol: " .. case.technology .. " requires " .. case.required .. ", which its recipe needs")
		end
	end
end

return recipe_prerequisites
