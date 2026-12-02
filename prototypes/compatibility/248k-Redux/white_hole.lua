local M = {}

-- 248k generates one cycle recipe per stackable item; this module removes them.
-- migrations/248k-white-hole-disable.lua disabled them in saves that already had the mod. Its separate gr_white recipe uses the fusor category, not the
-- white-hole furnace (248k-Redux/scripts/gravitation/gr_make_white_hole_recipes.lua:5-31;
-- 248k-Redux/prototypes/gr_recipes.lua:574-588).
local recipe_prefix = "gr_white_hole_cycle_"
local white_hole_technology = "gr_white_hole_tech"
local data_technology = "gr_data_tech"
local charger_technology = "gr_charger_tech"

local function note(message)
	if log then
		log("razi-protocol: 248k: " .. message)
	end
end

local function has_recipe_prefix(name)
	return name:sub(1, #recipe_prefix) == recipe_prefix
end

local function ancestor(start, wanted, seen)
	if start == wanted then
		return true
	end

	local technology = (data.raw.technology or {})[start]
	if not technology then
		return false
	end

	seen = seen or {}
	if seen[start] then
		return false
	end
	seen[start] = true

	for _, prerequisite in ipairs(technology.prerequisites or {}) do
		if ancestor(prerequisite, wanted, seen) then
			return true
		end
	end

	return false
end

local function hide_white_hole_prototypes()
	local technology = (data.raw.technology or {})[white_hole_technology]
	if technology and technology.hidden ~= true then
		technology.hidden = true
		note(white_hole_technology .. " hidden")
	end

	local recipe = (data.raw.recipe or {}).gr_white_hole
	if recipe and recipe.hidden ~= true then
		recipe.hidden = true
		note("gr_white_hole recipe hidden")
	end
end

local function replace_data_prerequisite()
	local technologies = data.raw.technology or {}
	local white_hole = technologies[white_hole_technology]
	local data_research = technologies[data_technology]
	local charger = technologies[charger_technology]
	if not (white_hole and data_research and charger) then
		return
	end

	local original = data_research.prerequisites or {}
	local remaining = {}
	local insert_at
	local removed = 0
	for _, prerequisite in ipairs(original) do
		if prerequisite == white_hole_technology then
			removed = removed + 1
			insert_at = insert_at or (#remaining + 1)
		else
			remaining[#remaining + 1] = prerequisite
		end
	end
	if removed == 0 then
		return
	end

	data_research.prerequisites = remaining
	local added = false
	if not ancestor(data_technology, charger_technology) then
		if ancestor(charger_technology, data_technology) then
			data_research.prerequisites = original
			return
		end
		local position = insert_at
		if position == nil then
			position = #remaining + 1
		end
		table.insert(remaining, position, charger_technology)
		added = true
	end

	if added then
		note(data_technology .. " replaced " .. white_hole_technology .. " with " .. charger_technology)
	else
		note(data_technology .. " removed " .. white_hole_technology .. "; " .. charger_technology .. " remains an ancestor")
	end
end

function M.data_final_fixes()
	if not (mods and mods["248k-Redux"]) then
		return
	end

	local recipes = data.raw.recipe or {}
	local cycle_recipes = {}
	local cycle_recipe_names = {}
	for name in pairs(recipes) do
		if has_recipe_prefix(name) then
			cycle_recipes[#cycle_recipes + 1] = name
			cycle_recipe_names[name] = true
		end
	end
	for _, name in ipairs(cycle_recipes) do
		recipes[name] = nil
	end

	local removed_effects = 0
	for _, technology in pairs(data.raw.technology or {}) do
		local effects = technology.effects or {}
		for index = #effects, 1, -1 do
			local effect = effects[index]
			if effect and effect.recipe and cycle_recipe_names[effect.recipe] then
				table.remove(effects, index)
				removed_effects = removed_effects + 1
			end
		end
	end

	note("removed " .. #cycle_recipes .. " white-hole cycle recipes and " .. removed_effects .. " technology effects")
	hide_white_hole_prototypes()
	replace_data_prerequisite()
end

return M
