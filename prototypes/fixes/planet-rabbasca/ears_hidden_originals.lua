-- Cerys hides E.A.R.S. originals after Rabbasca copies them (Cerys-Moon-of-Fulgora/compat/krastorio-2-final-fixes.lua:26-30).
local ears_hidden_originals = {}
local PREFIX = "harene-infused-"

local function item_prototype(name)
	local item_types = defines and defines.prototypes and defines.prototypes.item or {}
	for type_name in pairs(item_types) do
		local prototype = (data.raw[type_name] or {})[name]
		if prototype then return prototype end
	end
	return nil
end

local function hide(prototype, description)
	if prototype and prototype.hidden ~= true then
		prototype.hidden = true
		log("razi-protocol: hid " .. description)
	end
end

function ears_hidden_originals.data_final_fixes()
	if not (data and data.raw and defines and defines.prototypes and defines.prototypes.entity) then return end
	local entity_types = {}
	for type_name in pairs(defines.prototypes.entity) do entity_types[#entity_types + 1] = type_name end
	table.sort(entity_types)
	for _, type_name in ipairs(entity_types) do
		local prototypes = data.raw[type_name] or {}
		local names = {}
		for name in pairs(prototypes) do
			if name:sub(1, #PREFIX) == PREFIX then names[#names + 1] = name end
		end
		table.sort(names)
		for _, name in ipairs(names) do
			local copy = prototypes[name]
			local base_name = name:sub(#PREFIX + 1)
			local base = prototypes[base_name]
			local item = item_prototype(base_name)
			local recipe = (data.raw.recipe or {})[base_name]
			if base and copy.factoriopedia_alternative == base.name and item and recipe
				and item.hidden == true and recipe.hidden == true and base.hidden == true then
				local copy_item = item_prototype(name)
				local copy_recipe = (data.raw.recipe or {})[name]
				hide(copy_item, "item " .. name .. " whose original is hidden")
				hide(copy_recipe, "recipe " .. name .. " whose original is hidden")
				hide(copy, "entity " .. name .. " whose original is hidden")
				if copy.next_upgrade then
					copy.next_upgrade = nil
					log("razi-protocol: removed next upgrade from hidden E.A.R.S. copy " .. name)
				end
				for technology_name, technology in pairs(data.raw.technology or {}) do
					local effects = technology.effects or {}
					local removed = 0
					for index = #effects, 1, -1 do
						local effect = effects[index]
						if effect and effect.type == "unlock-recipe" and effect.recipe == name then
							table.remove(effects, index)
							removed = removed + 1
						end
					end
					if removed > 0 then
						log("razi-protocol: removed " .. removed .. " unlocks for hidden E.A.R.S. recipe " .. name .. " from " .. technology_name)
					end
				end
			end
		end
	end
end

return ears_hidden_originals
