-- Tier the system cards across the EXISTING laboratories of other mods.
-- This module defines no entities, items, recipes or labs and does not touch lab recipes.
local TechnologyGraph = require("__razi_lib__/lib/technology_graph")
local RecipeIndex = require("prototypes.industry.cards.recipe_index")

local M = {}

local cards = {
	"calidus-tech-card", "solaris-tech-card", "nyxaris-tech-card",
	"vibrant-tech-card", "vespera-tech-card", "beetlejuice-tech-card",
	"umbra-tech-card", "deep-space-tech-card"
}
M.cards = cards

M.rank = {
	["calidus-tech-card"] = 1,
	["solaris-tech-card"] = 2, ["nyxaris-tech-card"] = 2,
	["vibrant-tech-card"] = 3, ["vespera-tech-card"] = 3,
	["beetlejuice-tech-card"] = 4, ["umbra-tech-card"] = 4,
	["deep-space-tech-card"] = 5
}

-- Each name belongs to its original mod. Moshine's thermodynamics lab gives the middle pair
-- its own tier; if it is absent, K2SO's advanced lab takes that tier instead of a new machine.
-- Exotic Space Industries' big lab is a tier-2 lab (exotic-space-industries-razi/prototypes/computer_age/big-lab.lua:9,82).
M.native = {
	["lab"] = 1, ["biolab"] = 2, ["kr-advanced-lab"] = 2,
	["thermodynamics-lab"] = 3,
	["pressure-lab"] = 4, ["kr-singularity-lab"] = 4, ["omega-lab"] = 5,
	["ei-big-lab"] = 2,
	-- Foliax 3.0.13 copies biolab for both prototypes (prototypes/entity.lua:144-150,271-278).
	["foliax-burner-biolab"] = 2, ["foliax-burner-biolab-mk2"] = 2,
	["circular-collider-lab"] = 4,
}

-- Foliax research kept its packs before these cards were added. Splitting it truncates saved
-- levels above five before scripts run.
M.split_neutral = {
	["foliax-burner-biolab"] = true, ["foliax-burner-biolab-mk2"] = true
}

-- Lab order for the fallback in restore_science (native lab names only).
local fallback_labs = {
	"thermodynamics-lab", "kr-advanced-lab", "kr-singularity-lab",
	"pressure-lab", "omega-lab", "biolab", "lab"
}

local research_lab_priority = {
	"pressure-lab", "kr-singularity-lab", "cryolab", "omega-lab"
}

local function tool(name)
	return (data.raw.tool or {})[name]
end

local function add(inputs, name, seen)
	if not seen[name] then
		inputs[#inputs + 1] = name
		seen[name] = true
	end
end

local function accepts(lab, science)
	if not (lab and lab.inputs) then return false end
	local present = {}
	for _, id in ipairs(lab.inputs) do present[id] = true end
	for _, id in ipairs(science) do
		if not present[id] then return false end
	end
	return true
end

-- A lab keeps every non-Razi input and only the system cards up to its own tier.
local function assign_labs()
	local labs = data.raw.lab or {}
	if not labs["thermodynamics-lab"] then
		M.native["kr-advanced-lab"] = 3
	end
	for name, tier in pairs(M.native) do
		local lab = labs[name]
		if lab and lab.inputs then
			local fresh, seen = {}, {}
			for _, input in ipairs(lab.inputs) do
				local level = M.rank[input]
				if not level or level <= tier then add(fresh, input, seen) end
			end
			for _, card in ipairs(cards) do
				if M.rank[card] <= tier and tool(card) then
					add(fresh, card, seen)
				end
			end
			lab.inputs = fresh
		end
	end
end

-- Every technology that costs a system card must be researchable in some lab that accepts
-- ALL of its packs. If none does, give the cards to the nearest native lab that already
-- accepts all the non-Razi packs (preferring the card's tier and above).
local function restore_science()
	local labs = data.raw.lab or {}
	local names = {}
	for name in pairs(data.raw.technology or {}) do names[#names + 1] = name end
	table.sort(names)
	for _, tech_name in ipairs(names) do
		local tech = data.raw.technology[tech_name]
		local unit = tech.unit
		if tech.enabled ~= false and not tech.hidden
			and unit and unit.ingredients and #unit.ingredients > 0 then
			local all, own, other = {}, {}, {}
			local tier = 1
			for _, part in ipairs(unit.ingredients) do
				---@cast part table
				local name = part.name or part[1]
				if name then
					all[#all + 1] = name
					if M.rank[name] then
						own[#own + 1] = name
						tier = math.max(tier, M.rank[name])
					else
						other[#other + 1] = name
					end
				end
			end
			if #own > 0 then
				local satisfied = false
				for _, lab in pairs(labs) do
					if accepts(lab, all) then satisfied = true break end
				end
				if not satisfied then
					local ordered = {}
					for level = tier, 5 do ordered[#ordered + 1] = level end
					for level = tier - 1, 1, -1 do ordered[#ordered + 1] = level end
					local selection
					for _, level in ipairs(ordered) do
						for _, name in ipairs(fallback_labs) do
							if M.native[name] == level and accepts(labs[name], other) then
								selection = labs[name]
								break
							end
						end
						if selection then break end
					end
					if selection then
						local seen = {}
						for _, name in ipairs(selection.inputs) do seen[name] = true end
						for _, name in ipairs(own) do add(selection.inputs, name, seen) end
						log("Razi science: " .. tech_name .. " needs cards that no lab took, widened "
							.. selection.name)
					else
						log("Razi science: no installed lab accepts all native packs for " .. tech_name)
					end
				end
			end
		end
	end
end

-- Recycling returns the lab, it does not make one: a recycling recipe is no way to get the lab.
local function is_recycling(recipe)
	if recipe.category == "recycling" then return true end
	for _, category in ipairs(recipe.categories or {}) do
		if category == "recycling" then return true end
	end
	return false
end

local function lab_recipes(lab_name, recipes_by_product)
	local recipes, found, names = data.raw.recipe or {}, {}, {}
	local function add_recipe(name)
		if recipes[name] and not found[name] then
			found[name] = true
			names[#names + 1] = name
		end
	end
	local item_names = {}
	for _, item_type in ipairs({"item", "item-with-entity-data"}) do
		for name, item in pairs(data.raw[item_type] or {}) do
			if item.place_result == lab_name then item_names[name] = true end
		end
	end
	local function consumes_lab_item(recipe)
		if RecipeIndex.consumes(recipe, lab_name) then return true end
		for item_name in pairs(item_names) do
			if RecipeIndex.consumes(recipe, item_name) then return true end
		end
		return false
	end
	if recipes[lab_name] and not is_recycling(recipes[lab_name])
		and not consumes_lab_item(recipes[lab_name]) then
		add_recipe(lab_name)
	end
	for item_name in pairs(item_names) do
		for _, entry in ipairs(recipes_by_product[item_name] or {}) do
			if not is_recycling(entry.recipe) and not RecipeIndex.consumes(entry.recipe, item_name) then
				add_recipe(entry.name)
			end
		end
	end
	table.sort(names, function(a, b)
		if a == b then return false end
		if a == lab_name then return true end
		if b == lab_name then return false end
		return a < b
	end)
	return names
end

local function recipe_available_from_start(recipe)
	if recipe.enabled ~= nil then return recipe.enabled ~= false end
	local variant = recipe.normal or recipe.expensive
	return not variant or variant.enabled ~= false
end

-- A rank-four card is useless until a lab taking every pack is available to the player.
-- Prefer the Pressure laboratory, then K2's singularity lab when both can run the research.
local function require_accessible_card_lab()
	local technologies, labs = data.raw.technology or {}, data.raw.lab or {}
	local recipes_by_product = RecipeIndex.build(data.raw.recipe or {})
	local unlocks = TechnologyGraph.unlock_index(technologies)
	local rank_priority = {}
	for index, name in ipairs(research_lab_priority) do rank_priority[name] = index end

	local lab_names = {}
	for name in pairs(labs) do lab_names[#lab_names + 1] = name end
	table.sort(lab_names, function(a, b)
		local a_priority, b_priority = rank_priority[a] or (#research_lab_priority + 1),
			rank_priority[b] or (#research_lab_priority + 1)
		if a_priority ~= b_priority then return a_priority < b_priority end
		return a < b
	end)

	local recipes_by_lab, unlockers_by_lab, available_by_lab = {}, {}, {}
	local function lab_access(lab_name)
		if not recipes_by_lab[lab_name] then
			recipes_by_lab[lab_name] = lab_recipes(lab_name, recipes_by_product)
		end
		if available_by_lab[lab_name] == nil then
			available_by_lab[lab_name] = false
			for _, recipe_name in ipairs(recipes_by_lab[lab_name]) do
				if recipe_available_from_start(data.raw.recipe[recipe_name]) then
					available_by_lab[lab_name] = true
					break
				end
			end
		end
		if unlockers_by_lab[lab_name] == nil then
			local unlockers, seen = {}, {}
			for _, recipe_name in ipairs(recipes_by_lab[lab_name]) do
				for _, name in ipairs(unlocks[recipe_name] or {}) do
					local technology = technologies[name]
					if technology and technology.enabled ~= false and not technology.hidden and not seen[name] then
						seen[name] = true
						unlockers[#unlockers + 1] = name
					end
				end
			end
			table.sort(unlockers)
			unlockers_by_lab[lab_name] = unlockers
		end
		return available_by_lab[lab_name], unlockers_by_lab[lab_name]
	end

	local technology_names = {}
	for name in pairs(technologies) do technology_names[#technology_names + 1] = name end
	table.sort(technology_names)
	for _, technology_name in ipairs(technology_names) do
		local technology = technologies[technology_name]
		local unit = technology.unit
		if technology.enabled ~= false and not technology.hidden
			and unit and unit.ingredients and #unit.ingredients > 0 then
			local ingredients, has_system_card = {}, false
			for _, ingredient in ipairs(unit.ingredients) do
				---@cast ingredient table
				local name = ingredient.name or ingredient[1]
				if name then
					ingredients[#ingredients + 1] = name
					if M.rank[name] then has_system_card = true end
				end
			end
			if has_system_card then
				local candidates = {}
				for _, lab_name in ipairs(lab_names) do
					if accepts(labs[lab_name], ingredients) then
						local available, unlockers = lab_access(lab_name)
						candidates[#candidates + 1] = {
							name = lab_name, available = available, unlockers = unlockers
						}
					end
				end

				local already_accessible = false
				for _, candidate in ipairs(candidates) do
					if candidate.available then
						already_accessible = true
						break
					end
					for _, unlocker in ipairs(candidate.unlockers) do
						if technology_name ~= unlocker
							and TechnologyGraph.reaches(technologies, technology_name, unlocker) then
							already_accessible = true
							break
						end
					end
					if already_accessible then break end
				end

				if not already_accessible then
					local added = false
					for _, candidate in ipairs(candidates) do
						for _, unlocker in ipairs(candidate.unlockers) do
							if TechnologyGraph.reaches(technologies, unlocker, technology_name) then
								log("[Razi Protocol/system-cards] skipped " .. technology_name .. " -> " .. unlocker
									.. ": it would create a cycle")
							elseif TechnologyGraph.add_prerequisite(technologies, technology_name, unlocker) then
								log("[Razi Protocol/system-cards] " .. technology_name .. " now requires " .. unlocker
									.. ": it unlocks " .. candidate.name)
								added = true
								break
							end
						end
						if added then break end
					end
					if not added then
						log("[Razi Protocol/system-cards] " .. technology_name .. ": no lab that takes its packs can be"
							.. " unlocked before it" .. (#candidates == 0 and " (no lab takes them)" or ""))
					end
				end
			end
		end
	end
end

function M.data_final_fixes()
	assign_labs()
	restore_science()
	require_accessible_card_lab()
end

return M
