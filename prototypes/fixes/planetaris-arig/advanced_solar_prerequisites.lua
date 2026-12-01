-- planetaris-arig 1.1.47 makes the advanced solar panel from a solar panel in the electromagnetic plant
-- (prototypes/recipe.lua:642-655), but its technology requires neither solar-energy nor electromagnetic-plant
-- (prototypes/technology.lua:541-551). Arig comes before Fulgora in the progression of this mod, so the panel and the supported
-- panel after it could be researched long before the machine their recipes need. The technology requires each of them
-- when its recipe still needs it and nothing before the technology requires it already.
-- Idea from Solar Tech Chain by Kryzeth (prototypes/solar-changes.lua).
local advanced_solar_prerequisites = {}

local TECHNOLOGY = "planetaris-advanced-solar-panel"
local RECIPE = "planetaris-advanced-solar-panel"

-- Categories of the electromagnetic plant recipes. Ferrum adds its fabricator to them, and the fabricator comes later
-- than the electromagnetic plant.
local PLANT_CATEGORIES = {
	["electromagnetics"] = true,
	["ferrum-fabrication"] = true,
}

local function has_ingredient(recipe, name)
	for _, ingredient in ipairs(recipe.ingredients or {}) do
		if ingredient.name == name then
			return true
		end
	end

	return false
end

local function needs_plant(recipe)
	local categories = recipe.categories or {recipe.category or "crafting"}
	if #categories == 0 then
		return false
	end
	for _, category in ipairs(categories) do
		if not PLANT_CATEGORIES[category] then
			return false
		end
	end

	return true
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

function advanced_solar_prerequisites.data_final_fixes()
	local technologies = data.raw.technology
	local technology = technologies and technologies[TECHNOLOGY]
	local recipe = data.raw.recipe and data.raw.recipe[RECIPE]
	if not (technology and recipe) then
		return
	end

	local required = {
		{name = "solar-energy", needed = has_ingredient(recipe, "solar-panel"), reason = "solar panels"},
		{name = "electromagnetic-plant", needed = needs_plant(recipe), reason = "the electromagnetic plant"},
	}
	for _, entry in ipairs(required) do
		if entry.needed and technologies[entry.name] and not requires(technologies, TECHNOLOGY, entry.name) then
			technology.prerequisites = technology.prerequisites or {}
			table.insert(technology.prerequisites, entry.name)
			log("razi-protocol: " .. TECHNOLOGY .. " requires " .. entry.name .. ": its recipe needs " .. entry.reason)
		end
	end
end

return advanced_solar_prerequisites
