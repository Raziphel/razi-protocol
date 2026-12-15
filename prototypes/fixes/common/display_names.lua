local display_names = {}

local function find_prototype(name, prototype_types)
	if type(name) ~= "string" then
		return nil
	end
	local raw = data and data.raw or {}
	for type_name in pairs(prototype_types or {}) do
		local prototypes = raw[type_name]
		local prototype = prototypes and prototypes[name]
		if prototype then
			return prototype
		end
	end
end

local function prototype_name(prototype, kind)
	if prototype.localised_name ~= nil then
		return table.deepcopy(prototype.localised_name)
	end
	return {kind .. "-name." .. prototype.name}
end

function display_names.item(item)
	if item.localised_name ~= nil then
		return table.deepcopy(item.localised_name)
	end

	local prototype_types = defines and defines.prototypes or {}
	local entity = find_prototype(item.place_result, prototype_types.entity)
	if entity then
		return {"?", {"item-name." .. item.name}, prototype_name(entity, "entity"), item.name}
	end

	local equipment = find_prototype(item.place_as_equipment_result, prototype_types.equipment)
	if equipment then
		return {"?", {"item-name." .. item.name}, prototype_name(equipment, "equipment"), item.name}
	end

	return {"?", {"item-name." .. item.name}, item.name}
end

function display_names.fluid(fluid)
	if fluid.localised_name ~= nil then
		return table.deepcopy(fluid.localised_name)
	end
	return {"fluid-name." .. fluid.name}
end

return display_names
