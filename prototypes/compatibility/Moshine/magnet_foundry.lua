-- Moshine 1.0 puts its magnet recipe in electromagnetics
-- (Moshine/prototypes/recipes.lua:328). Keep Ferrum's extra category and
-- make the magnet research wait until its foundry is available.
local magnet_foundry = {}

local MAGNET_RECIPE = "magnet"
local MAGNET_TECHNOLOGY = "moshine-tech-magnet"
local FOUNDRY_TECHNOLOGY = "foundry"

local function requires(technologies, start, name)
	local seen = {}
	local queue = {start}
	local cursor = 1

	while cursor <= #queue do
		local technology = technologies[queue[cursor]]
		cursor = cursor + 1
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

local function replace_category(recipe, old_category, new_category)
	local categories = recipe.categories
	if not categories then
		return false
	end

	local has_old, has_new = false, false
	for _, category in ipairs(categories) do
		has_old = has_old or category == old_category
		has_new = has_new or category == new_category
	end
	if not (has_old and not has_new) then
		return false
	end

	for index, category in ipairs(categories) do
		if category == old_category then
			categories[index] = new_category
		end
	end
	return true
end

function magnet_foundry.data_final_fixes()
	if not (mods and mods["Moshine"]) then
		return
	end

	local raw = data and data.raw or {}
	local recipe = raw.recipe and raw.recipe[MAGNET_RECIPE]
	if recipe and replace_category(recipe, "electromagnetics", "metallurgy") then
		log("razi-protocol: Moshine magnet recipe replaces electromagnetics with metallurgy")
	end

	local technologies = raw.technology or {}
	local technology = technologies[MAGNET_TECHNOLOGY]
	if not (technology and technologies[FOUNDRY_TECHNOLOGY]) then
		return
	end
	if requires(technologies, MAGNET_TECHNOLOGY, FOUNDRY_TECHNOLOGY)
		or requires(technologies, FOUNDRY_TECHNOLOGY, MAGNET_TECHNOLOGY) then
		return
	end

	technology.prerequisites = technology.prerequisites or {}
	table.insert(technology.prerequisites, FOUNDRY_TECHNOLOGY)
	log("razi-protocol: moshine-tech-magnet requires foundry: its magnet is cast there")
end

return magnet_foundry
