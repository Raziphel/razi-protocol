local bioluminescent_names = {}

-- Tenebris Prime copies the item of each machine it makes bioluminescent (prototypes/bioluminescent.lua:127-137,
-- table.deepcopy(item)). The entity gets the name "Bioluminescent <name>" (:95), the item keeps whatever localised_name
-- the item of its base had. So the copy of an item that names itself (the heat inserters, the Tellus and Muluna
-- machines, the condensing agricultural tower, the maglev locomotive...) shows the very name of its base, and the two
-- cannot be told apart in a recipe or a filter.
--
-- 1. A copied item whose localised_name is still the one of its base gets the name of the bioluminescent entity:
--    "Bioluminescent " and the name of the base item.
--
-- 2. Tenebris also copies machines whose item another mod hides (bioluminescent_copies.lua, point 3: Flare Stack's
--    flare-stack under K2SO, planetaris-assembling-machine-4). Their copies cannot be made, but stay in Factoriopedia
--    under the same name as the copy of the machine that replaced them ("Bioluminescent Flare stack" twice). The copy of
--    a hidden item is hidden in Factoriopedia like its base, the item and the entity.
--
-- 3. Tenebris names every copy with one Russian template, "Биолюминесцентный __1__" (locale/ru/tenebris.cfg:37),
--    which does not agree with a feminine, neuter or plural name ("Биолюминесцентный Дробилка 2"). A copy whose base
--    has such a name (bioluminescent_genders.lua, generated from the Russian names by
--    tests/load/bioluminescent_genders.py) takes the razi template of that gender, also where another mod wraps the
--    name ("... (Режим строительства)"). The English templates stay "Bioluminescent __1__".

local ITEM_TYPES = { "item", "item-with-entity-data" }
local TEMPLATE = "entity-name.bioluminescent-entity"
local PREFIX = "bioluminescent-"
local genders = require("prototypes.fixes.tenebris-prime.bioluminescent_genders")

-- Deep comparison of two prototype values (tables of tables, strings, numbers, booleans).
local function same_value(left, right)
	if type(left) ~= "table" or type(right) ~= "table" then
		return left == right
	end
	for key, value in pairs(left) do
		if not same_value(value, right[key]) then
			return false
		end
	end
	for key in pairs(right) do
		if left[key] == nil then
			return false
		end
	end

	return true
end

-- The bioluminescent entity that the copied item places, or nil when the item is not a copy of Tenebris.
local function copied_entity(copy)
	local place_result = copy.place_result
	if type(place_result) ~= "string" then
		return nil
	end
	for _, entries in pairs(data.raw) do
		local entity = entries[place_result]
		if type(entity) == "table" and entity.bioluminescent then
			return entity
		end
	end

	return nil
end

-- Replaces the Tenebris template in a localised string (and in the strings it nests) with the one of gender; true
-- when something changed.
local function regender(name, gender)
	if type(name) ~= "table" then
		return false
	end
	if name[1] == "?" and type(name[2]) == "table" and type(name[2][1]) == "string"
		and name[2][1]:sub(1, #"razi-bioluminescent.") == "razi-bioluminescent." then
		return false
	end
	local changed = false
	for index = 2, #name do
		changed = regender(name[index], gender) or changed
	end
	if name[1] == TEMPLATE then
		-- The gendered keys are in locale/ru only: other languages fall back to the Tenebris template, which Tenebris
		-- translates (tenebris-prime/locale/*/tenebris.cfg).
		local gendered = table.deepcopy(name)
		gendered[1] = "razi-bioluminescent." .. gender
		local original = table.deepcopy(name)
		for index = #name, 1, -1 do
			name[index] = nil
		end
		name[1] = "?"
		name[2] = gendered
		name[3] = original
		changed = true
	end

	return changed
end

-- The base machine of a copy: the entity that the copy (or the entity the copy item places) was made from.
local function base_of(name, prototype)
	local own = name:match("^" .. PREFIX:gsub("%-", "%%-") .. "(.+)$")
	if own and genders[own] then
		return own
	end
	local place_result = type(prototype.place_result) == "string" and prototype.place_result or nil
	return place_result and place_result:match("^" .. PREFIX:gsub("%-", "%%-") .. "(.+)$") or own
end

function bioluminescent_names.data_final_fixes()
	if not mods["tenebris-prime"] then
		return
	end

	for _, type_name in ipairs(ITEM_TYPES) do
		for name, copy in pairs(data.raw[type_name] or {}) do
			local base_name = name:match("^bioluminescent%-(.+)$")
			local base = base_name and data.raw[type_name][base_name]
			local entity = base and copied_entity(copy)

			if entity then
				if copy.localised_name ~= nil and same_value(copy.localised_name, base.localised_name) then
					copy.localised_name = { "entity-name.bioluminescent-entity", table.deepcopy(base.localised_name) }
					log("razi-protocol: " .. type_name .. "/" .. name .. " is named after its base " .. base_name
						.. " with the bioluminescent prefix")
				end

				if base.hidden and not copy.hidden_in_factoriopedia then
					copy.hidden_in_factoriopedia = true
					entity.hidden_in_factoriopedia = true
					log("razi-protocol: " .. type_name .. "/" .. name .. " is hidden in Factoriopedia like its hidden base "
						.. base_name)
				end
			end
		end
	end

	for type_name, entries in pairs(data.raw) do
		for name, prototype in pairs(entries) do
			local base = type(prototype) == "table" and name:sub(1, #PREFIX) == PREFIX and base_of(name, prototype)
			local gender = base and genders[base]
			if gender and regender(prototype.localised_name, gender) then
				log("razi-protocol: " .. type_name .. "/" .. name .. " takes the Russian bioluminescent name of gender "
					.. gender)
			end
		end
	end
end

return bioluminescent_names
