local crusher_2_name = {}

-- Muluna names its second crusher item and recipe {"", {"item-name.crusher"}, " 2"} (planet-muluna
-- prototypes/item/entity-items.lua:42, prototypes/recipe/entity-recipe.lua:58). Crushing Industry renames only the
-- building and the technology to "Space crusher 2" (prototypes/compat/planet-muluna-updates.lua:31, 39), so the item,
-- the recipe and every name copied from them keep the old name: Tenebris' bioluminescent building and bioinfusion
-- recipe, recycling, K2 crushing, Renai yeeting and the Rabbasca harene-infused crusher. The item and the recipe are
-- fixed upstream by https://github.com/SafTheLamb/fm-crushing-industry/pull/25; the copies made before Crushing
-- Industry's data-updates stay, so the old name is replaced wherever it appears in a localised name.

local BUILDING_NAME = {"entity-name.space-crusher-n", "2"}

local function same_value(left, right)
	if type(left) ~= type(right) then
		return false
	end
	if type(left) ~= "table" then
		return left == right
	end
	if #left ~= #right then
		return false
	end
	for index = 1, #left do
		if not same_value(left[index], right[index]) then
			return false
		end
	end
	return true
end

local function is_muluna_name(name)
	return same_value(name, {"", {"item-name.crusher"}, " 2"})
end

-- The game reads at most 20 levels of a localised string.
local MAX_DEPTH = 20

-- Returns the name with every Muluna crusher 2 name replaced, or nil when there is none.
local function renamed(name, depth)
	depth = depth or 1
	if type(name) ~= "table" or depth > MAX_DEPTH then
		return nil
	end
	if is_muluna_name(name) then
		return table.deepcopy(BUILDING_NAME)
	end
	local copy
	for index = 1, #name do
		local part = renamed(name[index], depth + 1)
		if part then
			copy = copy or table.deepcopy(name)
			copy[index] = part
		end
	end
	return copy
end

function crusher_2_name.data_final_fixes()
	local building = (data.raw["assembling-machine"] or {})["crusher-2"]
	if not building or not same_value(building.localised_name, BUILDING_NAME) then
		return
	end
	local count = 0
	for _, prototypes in pairs(data.raw) do
		for _, prototype in pairs(prototypes) do
			local name = renamed(prototype.localised_name)
			if name then
				prototype.localised_name = name
				count = count + 1
			end
		end
	end
	if count > 0 then
		log("razi-protocol: " .. count .. " names of Muluna's crusher 2 follow Space crusher 2")
	end
end

return crusher_2_name
