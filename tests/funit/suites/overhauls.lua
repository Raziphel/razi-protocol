---@diagnostic disable: undefined-field
-- Checks 248k, ESI and merged materials on the final prototypes (O3).
local stages_248k = require("__razi-protocol__.prototypes.compatibility.248k-Redux.chapter_gates").stages
local esi_chapters = require("__razi-protocol__.prototypes.compatibility.exotic-space-industries-razi.chapter_gates").chapter_prerequisites
local definitions = require("__razi-protocol__.prototypes.compatibility.common.merges.definitions")
local prerequisite_cache = {}

local function prerequisite_closure(start)
	if prerequisite_cache[start] then
		return prerequisite_cache[start]
	end

	local seen, queue = {}, {}
	local technology = prototypes.technology[start]
	for name in pairs(technology and technology.prerequisites or {}) do
		if not seen[name] then
			seen[name] = true
			queue[#queue + 1] = name
		end
	end

	local index = 1
	while queue[index] do
		technology = prototypes.technology[queue[index]]
		index = index + 1
		for name in pairs(technology and technology.prerequisites or {}) do
			if not seen[name] then
				seen[name] = true
				queue[#queue + 1] = name
			end
		end
	end
	prerequisite_cache[start] = seen
	return seen
end

local function sorted(values)
	table.sort(values)
	return values
end

local function ingredient_name(ingredient)
	if type(ingredient) == "table" then
		return ingredient.name or ingredient[1]
	end
	return ingredient
end

local function has_ingredient(ingredients, name)
	for _, ingredient in pairs(ingredients or {}) do
		if ingredient_name(ingredient) == name then
			return true
		end
	end
	return false
end

local function has_prefix_ancestor(ancestors, prefix)
	for name in pairs(ancestors) do
		if name:sub(1, #prefix) == prefix then
			return true
		end
	end
	return false
end

local function lab_accepts_all(lab, ingredients)
	if not lab or not ingredients or #ingredients == 0 then
		return false
	end
	for _, ingredient in pairs(ingredients or {}) do
		if not has_ingredient(lab.lab_inputs, ingredient_name(ingredient)) then
			return false
		end
	end
	return true
end

local function run_248k(runner)
	if not script.active_mods["248k-Redux"] then
		return
	end

	for _, stage in ipairs(stages_248k) do
		runner.test("248k " .. stage.prefix .. " stages wait for their chapter", function()
			if not prototypes.item[stage.card] or not prototypes.technology[stage.gate] then
				-- chapter_gates.lua:process_stage leaves this stage unchanged when its card or gate is missing.
				return
			end

			local names = {}
			for name, technology in pairs(prototypes.technology) do
				if name:sub(1, #stage.prefix) == stage.prefix and not technology.hidden and technology.enabled then
					names[#names + 1] = name
				end
			end
			sorted(names)

			local broken = {}
			for _, name in ipairs(names) do
				local technology = prototypes.technology[name]
				local ancestors = prerequisite_closure(name)
				local exempt = stage.prefix == "fi_" and has_prefix_ancestor(ancestors, "gr_")
				if not exempt then
					if not ancestors[stage.gate] then
						broken[#broken + 1] = name .. " has no " .. stage.gate .. " prerequisite"
					end

					local ingredients = technology.research_unit_ingredients
					if technology.research_trigger == nil and ingredients and #ingredients > 0 then
						local has_own_lab = stage.own_lab
							and lab_accepts_all(prototypes.entity[stage.own_lab], ingredients)
						if not has_own_lab and not has_ingredient(ingredients, stage.card) then
							broken[#broken + 1] = name .. " does not take " .. stage.card
						end
					end
				end
			end
			sorted(broken)
			runner.assert(#broken == 0, table.concat(broken, "; "))
		end)
	end
end

local function run_esi(runner)
	if not script.active_mods["exotic-space-industries-razi"] then
		return
	end

	runner.test("ESI ages wait for their chapter", function()
		local broken = {}
		for _, gate in ipairs(esi_chapters) do
			local technology = prototypes.technology[gate.technology]
			local prerequisite = prototypes.technology[gate.prerequisite]
			if not technology then
				broken[#broken + 1] = gate.technology .. " does not exist"
			elseif technology.enabled == false then
				broken[#broken + 1] = gate.technology .. " is disabled"
			end
			if not prerequisite and not gate.optional then
				broken[#broken + 1] = gate.prerequisite .. " does not exist for " .. gate.technology
			elseif prerequisite and not gate.optional and prerequisite.enabled == false then
				broken[#broken + 1] = gate.prerequisite .. " is disabled"
			end
			if technology and prerequisite and not prerequisite_closure(gate.technology)[gate.prerequisite] then
				broken[#broken + 1] = gate.technology .. " does not require " .. gate.prerequisite
			end
		end
		sorted(broken)
		runner.assert(#broken == 0, table.concat(broken, "; "))
	end)
end

local function prototype_for(kind, name)
	if kind == "items" then
		return prototypes.item[name]
	elseif kind == "fluids" then
		return prototypes.fluid[name]
	end
	return nil
end

local function material_type(kind)
	if kind == "items" then
		return "item"
	elseif kind == "fluids" then
		return "fluid"
	end
	return nil
end

local function add_material(materials, kind, name)
	local type_name = material_type(kind)
	if type_name and type(name) == "string" then
		materials[type_name .. "/" .. name] = { type = type_name, name = name }
	end
end

local function merged_materials()
	local materials = {}
	for _, pair in ipairs(definitions.items or {}) do
		local from = prototypes.item[pair.from]
		local to = prototypes.item[pair.to]
		if from and from.hidden and to and not to.hidden then
			add_material(materials, "items", pair.to)
		end
	end
	for _, pair in ipairs(definitions.fluids or {}) do
		local from = prototypes.fluid[pair.from]
		local to = prototypes.fluid[pair.to]
		if from and from.hidden and to and not to.hidden then
			add_material(materials, "fluids", pair.to)
		end
	end

	local merge_data = prototypes.mod_data and prototypes.mod_data["razi-merges"]
	local data = merge_data and merge_data.data or {}
	local holders = {}
	local holder_names = type(data.holders) == "table" and data.holders or {}
	local runtime_pairs = type(data.runtime_pairs) == "table" and data.runtime_pairs or {}
	for _, name in pairs(holder_names) do
		holders[name] = true
	end
	for _, pair in pairs(runtime_pairs) do
		local target = prototype_for(pair.kind, pair.to)
		if not pair.holder and not holders[pair.from] and (not target or not target.hidden) then
			add_material(materials, pair.kind, pair.to)
		end
	end
	return materials
end

local function available_recipe_index()
	local unlocks = {}
	for _, technology in pairs(prototypes.technology) do
		if not technology.hidden and technology.enabled then
			for _, effect in pairs(technology.effects or {}) do
				if effect.type == "unlock-recipe" and effect.recipe then
					unlocks[effect.recipe] = true
				end
			end
		end
	end

	local makers, users = {}, {}
	for name, recipe in pairs(prototypes.recipe) do
		local subgroup = recipe.subgroup and recipe.subgroup.name
		local ignored_recipe = name:sub(1, #"razi-convert-") == "razi-convert-"
			or subgroup == "fill-barrel" or subgroup == "empty-barrel" or recipe.has_category("recycling")
		-- Barrel recipes exist for any barrelable fluid, recycling recipes are not regular production, and transition
		-- recipes for merged items do not prove that a visible material is made and consumed.
		if not ignored_recipe and not recipe.hidden and (recipe.enabled ~= false or unlocks[name]) then
			for _, product in pairs(recipe.products or {}) do
				local key = (product.type or "item") .. "/" .. product.name
				makers[key] = makers[key] or {}
				makers[key][name] = true
			end
			for _, ingredient in pairs(recipe.ingredients or {}) do
				local key = (ingredient.type or "item") .. "/" .. ingredient.name
				users[key] = users[key] or {}
				users[key][name] = true
			end
		end
	end
	return makers, users
end

-- Direct-use items are consumed by the player or placed, so they need no recipe user.
local direct_use_types = {
	capsule = true,
	ammo = true,
	gun = true,
	armor = true,
	module = true,
	tool = true,
	["repair-tool"] = true,
}

local function has_direct_use(name)
	local item = prototypes.item[name]
	return item ~= nil and (direct_use_types[item.type]
		or item.place_result ~= nil
		or item.place_as_equipment_result ~= nil
		or item.place_as_tile_result ~= nil
		or item.plant_result ~= nil
		or (item.fuel_value or 0) > 0)
end

local function run_merged_materials(runner)
	runner.test("every merged material has a maker and a user", function()
		local materials = merged_materials()
		local makers, users = available_recipe_index()
		local broken = {}
		for key, material in pairs(materials) do
			if not makers[key] then
				broken[#broken + 1] = material.type .. " " .. material.name .. " has no available recipe maker"
			end
			if not users[key] and not (material.type == "item" and has_direct_use(material.name)) then
				broken[#broken + 1] = material.type .. " " .. material.name .. " has no available recipe user"
			end
		end
		sorted(broken)
		runner.assert(#broken == 0, table.concat(broken, "; "))
	end)
end

return function(runner)
	run_248k(runner)
	run_esi(runner)
	run_merged_materials(runner)
end
