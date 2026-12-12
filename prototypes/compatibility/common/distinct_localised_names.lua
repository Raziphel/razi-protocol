local distinct_localised_names = {}

local recipes_with_missing_names = {
	["ei-gold-ingot"] = "recipe-name.ei-gold-ingot",
	["ei-lead-ingot"] = "recipe-name.ei-lead-ingot",
	["ei-neodym-ingot"] = "recipe-name.ei-neodym-ingot",
	["foliax-holmium-powder"] = "recipe-name.foliax-holmium-powder",
}

local recipes_with_default_names = {
	["plasma-molten-iron"] = {expected = "recipe-name.iron-ore-melting", replacement = "recipe-name.plasma-molten-iron"},
	["plasma-molten-copper"] = {expected = "recipe-name.copper-ore-melting", replacement = "recipe-name.plasma-molten-copper"},
	["plasma-molten-aluminum"] = {expected = "recipe-name.molten-aluminum", replacement = "recipe-name.plasma-molten-aluminum"},
}

local technologies_with_default_names = {
	["linox-technology_adding-pipeline_samarium"] = "linox-technology_adding-pipeline_samarium",
	["linox-technology_adding-pipeline_dysprosium"] = "linox-technology_adding-pipeline_dysprosium",
	["linox-technology_adding-pipeline_neodymium"] = "linox-technology_adding-pipeline_neodymium",
	["linox-technology_adding-pipeline_erbium"] = "linox-technology_adding-pipeline_erbium",
}

local function log_name_change(kind, name)
	log("razi-protocol: " .. kind .. " " .. name .. " uses its distinct name")
end

local function replace_if_expected(prototype, kind, name, expected, replacement)
	local current_name = prototype and prototype.localised_name
	if type(current_name) == "table" and #current_name == 1 and current_name[1] == expected then
		prototype.localised_name = {replacement}
		log_name_change(kind, name)
	end
end

function distinct_localised_names.data_final_fixes()
	local recipes = data and data.raw and data.raw.recipe or {}
	for name, localised_name in pairs(recipes_with_missing_names) do
		local recipe = recipes[name]
		if recipe and recipe.localised_name == nil then
			recipe.localised_name = {localised_name}
			log_name_change("recipe", name)
		end
	end

	for name, names in pairs(recipes_with_default_names) do
		replace_if_expected(recipes[name], "recipe", name, names.expected, names.replacement)
	end

	local technologies = data and data.raw and data.raw.technology or {}
	for name, suffix in pairs(technologies_with_default_names) do
		replace_if_expected(technologies[name], "technology", name,
			"technology-name.linox-technology_adding-pipeline", "technology-name." .. suffix)
	end

	-- 248k's recipe otherwise inherits the retired capsule's item-name key after the merge.
	if mods and mods["248k-Redux"] and mods["exotic-space-industries-razi"] then
		local recipe = recipes.el_grenade
		if recipe and type(recipe.localised_name) == "table" and #recipe.localised_name == 1
			and recipe.localised_name[1] == "item-name.el_grenade" then
			recipe.localised_name = {"recipe-name.el_grenade"}
		end
	end
end

return distinct_localised_names
