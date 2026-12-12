-- Writes the prototypes whose names a player tells apart (items, fluids, resources, map generator controls, recipes,
-- technologies, entities) to
-- script-output/razi-load-check/names.json when tests/load/run.sh creates the map. tests/load/names.py pairs them with
-- the names of `--dump-prototype-locale` and fails on two prototypes that show the same name.
-- Writes razi-owned names to script-output/razi-load-check/own-names.json; tests/load/own_names.py checks them against the baseline.

---@param map table<string, boolean>
---@return string[]
local function sorted_keys(map)
	local keys = {}
	for key in pairs(map) do
		keys[#keys + 1] = key
	end
	table.sort(keys)
	return keys
end

-- planets by map generator control and by resource, from the map generator settings of each space location
---@return table<string, table<string, boolean>>, table<string, table<string, boolean>>
local function planets_of()
	local by_control, by_entity = {}, {}
	for name, location in pairs(prototypes.space_location) do
		local settings = location.map_gen_settings
		if settings then
			for control in pairs(settings.autoplace_controls or {}) do
				by_control[control] = by_control[control] or {}
				by_control[control][name] = true
			end
			local entities = settings.autoplace_settings and settings.autoplace_settings.entity
			for entity in pairs(entities and entities.settings or {}) do
				by_entity[entity] = by_entity[entity] or {}
				by_entity[entity][name] = true
			end
		end
	end
	return by_control, by_entity
end

---@param prototype LuaItemPrototype|LuaFluidPrototype|LuaEntityPrototype|LuaAutoplaceControlPrototype|LuaRecipePrototype|LuaTechnologyPrototype
---@param kind string "item", "fluid", "resource", "autoplace-control", "recipe", "technology" or "entity"
---@return table
local function entry(prototype, kind)
	local history = prototypes.get_history(prototype.type, prototype.name)
	local row = {
		kind = kind,
		type = prototype.type,
		name = prototype.name,
		mod = history and history.created or "?",
	}
	if kind ~= "autoplace-control" then
		row.hidden = prototype.hidden or nil
		row.hidden_in_factoriopedia = prototype.hidden_in_factoriopedia or nil
		row.parameter = prototype.parameter or nil
		row.subgroup = prototype.subgroup and prototype.subgroup.name or nil
	end
	if kind == "technology" and not prototype.enabled then
		row.hidden = true
	end
	if kind == "item" and prototype.place_result then
		row.place_result = prototype.place_result.name
		row.place_type = prototype.place_result.type
	end
	return row
end

local function write_names()
	local by_control, by_entity = planets_of()
	local rows = {}
	for _, item in pairs(prototypes.item) do
		rows[#rows + 1] = entry(item, "item")
	end
	for _, fluid in pairs(prototypes.fluid) do
		rows[#rows + 1] = entry(fluid, "fluid")
	end
	for _, resource in pairs(prototypes.get_entity_filtered({ { filter = "type", type = "resource" } })) do
		local row = entry(resource, "resource")
		local planets = {}
		for planet in pairs(by_entity[resource.name] or {}) do
			planets[planet] = true
		end
		local autoplace = resource.autoplace_specification
		for planet in pairs(autoplace and autoplace.control and by_control[autoplace.control] or {}) do
			planets[planet] = true
		end
		row.planets = sorted_keys(planets)
		rows[#rows + 1] = row
	end
	for _, recipe in pairs(prototypes.recipe) do
		local row = entry(recipe, "recipe")
		local product = recipe.main_product or (#recipe.products == 1 and recipe.products[1]) or nil
		if product then
			row.product = product.type .. ":" .. product.name
		elseif #recipe.ingredients == 1 then
			-- a recipe without a product (burning a fluid) is named after what it takes
			row.product = recipe.ingredients[1].type .. ":" .. recipe.ingredients[1].name
		end
		rows[#rows + 1] = row
	end
	for _, technology in pairs(prototypes.technology) do
		rows[#rows + 1] = entry(technology, "technology")
	end
	for _, entity in pairs(prototypes.entity) do
		if entity.type ~= "resource" then
			local row = entry(entity, "entity")
			row.has_item = #(entity.items_to_place_this or {}) > 0 or nil
			rows[#rows + 1] = row
		end
	end
	for _, control in pairs(prototypes.autoplace_control) do
		local row = entry(control, "autoplace-control")
		row.planets = sorted_keys(by_control[control.name] or {})
		rows[#rows + 1] = row
	end
	helpers.write_file("razi-load-check/names.json", helpers.table_to_json(rows))
end

local function write_own_names()
	local names = {}
	local function add_owned(category, collection)
		for _, prototype in pairs(collection or {}) do
			local history = prototypes.get_history(prototype.type, prototype.name)
			if history and history.created == "razi-protocol" then
				names[#names + 1] = category .. "/" .. prototype.name
			end
		end
	end
	add_owned("item", prototypes.item)
	add_owned("fluid", prototypes.fluid)
	add_owned("recipe", prototypes.recipe)
	add_owned("technology", prototypes.technology)
	add_owned("entity", prototypes.entity)
	add_owned("space-location", prototypes.space_location)
	add_owned("asteroid-chunk", prototypes.asteroid_chunk)
	add_owned("custom-input", prototypes.custom_input)
	add_owned("fuel-category", prototypes.fuel_category)
	for _, setting in pairs(prototypes.mod_setting or {}) do
		if setting.mod == "razi-protocol" then
			names[#names + 1] = "mod-setting/" .. setting.name
		end
	end
	table.sort(names)
	local merge_data = prototypes.mod_data and prototypes.mod_data["razi-merges"]
	local raw_holders = type(merge_data and merge_data.data) == "table" and merge_data.data.holders or nil
	local holders = {}
	if type(raw_holders) == "table" then
		for _, name in ipairs(raw_holders) do
			if prototypes.item and prototypes.item[name] then
				holders[#holders + 1] = "item/" .. name
			end
			if prototypes.fluid and prototypes.fluid[name] then
				holders[#holders + 1] = "fluid/" .. name
			end
		end
	end
	helpers.write_file("razi-load-check/own-names.json", helpers.table_to_json({names = names, holders = holders}))
end

script.on_init(function()
	write_names()
	write_own_names()
end)
