-- Solar-Halo_1.2.4/modules/data-updates.lua:17-79 copies every module, including
-- hidden service modules such as Rabbasca's rabbasca-pylon-speedup-module-1..7
-- (planet-rabbasca_0.24.4/prototypes/remote.lua:34-52), and unlocks them in halo-module.
-- A copy of a hidden module cannot be crafted.
-- Disable charged recipes;
-- hide charged Ferrum, module-upgrade, Panglia and hidden-module copies and remove their unlocks.
local charged_recipes = {}

local function starts_with(value, prefix)
	return value:sub(1, #prefix) == prefix
end

local function ends_with(value, suffix)
	return value:sub(-#suffix) == suffix
end

local function is_module_copy(name)
	return starts_with(name, "halo-charged-ferrum-fabricator-dock-")
		or starts_with(name, "halo-charged-mupgrade-module-")
		or name == "halo-charged-panglia_hidden_beacon_module"
end

local function is_hidden_module_copy(name, modules)
	if not starts_with(name, "halo-charged-") then
		return false
	end

	local module = modules[name:sub(#"halo-charged-" + 1)]
	return module ~= nil and module.hidden == true
end

local function is_excluded_copy(name)
	return ends_with(name, "-recycling") or ends_with(name, "-macerating")
end

function charged_recipes.data_final_fixes()
	if not (mods and mods["Solar-Halo"]) then
		return
	end

	local raw = data and data.raw or {}
	local recipes = raw.recipe or {}
	local charged_count = 0
	for name, recipe in pairs(recipes) do
		if starts_with(name, "halo-charged-") and not recipe.hidden and recipe.enabled ~= false then
			recipe.enabled = false
			charged_count = charged_count + 1
		end
	end
	if charged_count > 0 then
		log("razi-protocol: Solar Halo: disabled " .. charged_count .. " charged recipes")
	end

	local copy_names = {}
	for name, recipe in pairs(recipes) do
		if (is_module_copy(name) or is_hidden_module_copy(name, raw.module or {}))
			and not is_excluded_copy(name) and not recipe.hidden then
			copy_names[#copy_names + 1] = name
			recipe.hidden = true
		end
	end
	table.sort(copy_names)

	local technology = (raw.technology or {})["halo-module"]
	local effects = technology and technology.effects
	local removed_unlocks = 0
	if type(effects) == "table" then
		local module_copies = {}
		for _, name in ipairs(copy_names) do
			module_copies[name] = true
		end
		for index = #effects, 1, -1 do
			local effect = effects[index]
			if effect.type == "unlock-recipe" and module_copies[effect.recipe] then
				table.remove(effects, index)
				removed_unlocks = removed_unlocks + 1
			end
		end
	end
	if #copy_names > 0 or removed_unlocks > 0 then
		log("razi-protocol: Solar Halo: hid " .. #copy_names .. " module-copy recipes and removed "
			.. removed_unlocks .. " halo-module unlocks")
	end
end

return charged_recipes
