-- One fluid per substance. Muria and Krastorio 2 both make hydrogen chloride: Muria as hydrogen-chloride
-- (Muria/prototypes/items.lua:77), K2 as kr-hydrogen-chloride (Krastorio2/prototypes/fluids.lua). Both are called
-- "Hydrogen chloride" in the game, but they do not mix, so one chain cannot feed the other and the player sees the
-- same gas twice. K2SO folds the materials it shares with other mods into the kr- names, chlorine among them
-- (Krastorio2-spaced-out/prototypes/final-fixes/enforce-k2-items.lua), but not hydrogen chloride. Here every recipe,
-- fluid turret, fluid box, tile, resource and research trigger takes K2's fluid instead of Muria's, as K2SO does
-- for its list, and Muria's fluid is hidden. A save keeps the fluid in its pipes: migrations/shared-fluids.json.
--
-- 248k Redux has its own hydrogen and oxygen (fu_hydrogen, fu_oxygen: prototypes/248k_elements.lua:12, :27). With K2
-- its electrolysis recipes already make K2's gases (scripts/krastorio2/data-final-fixes.lua:22-163), but the output
-- pipes of its boiler and charger still filter its own (prototypes/fusion/fu_boiler.lua:81, :93,
-- prototypes/electronic/el_charger.lua:74, :88, :102), and its burner still takes its own oxygen
-- (prototypes/fu_burner_fluid_recipes.lua:15). They take K2's gases here too, and the 248k gases are retired. Neither
-- K2 gas has a fuel value, and the 248k burner is an electric furnace that only voids its input, so no gas starts to
-- burn anywhere. A save keeps them in its pipes: migrations/merged-materials.json.
--
-- A retired fluid (Muria's hydrogen chloride, and the chlorine and other materials K2SO hid) keeps the recipes other
-- mods generate for every fluid: flaring (Flare Stack), the outlet (Linox), voiding (Maraxsis), burning (K2), and
-- its barrels with everything made of them (filling, emptying, crushing, recycling). Nothing makes the fluid any
-- more, so these recipes, the barrels and their unlocks are hidden too.
local shared_fluids = {}

-- Retired fluid -> the fluid that replaces it.
local merged = {
	["hydrogen-chloride"] = "kr-hydrogen-chloride",
	["fu_hydrogen"] = "kr-hydrogen",
	["fu_oxygen"] = "kr-oxygen",
}

-- Materials K2SO renames to kr-<name> and hides (enforce-k2-items.lua:3-12).
local k2so_materials = {"oxygen", "hydrogen", "chlorine", "ammonia", "lithium"}

-- The per-fluid recipes other mods generate, "%s" is the fluid.
local service_recipes = {
	"%s-flaring",
	"%s-outlet",
	"maraxsis-fluid-void-%s",
	"kr-burn-%s",
}

local function visible(prototype)
	return prototype and not prototype.hidden
end

local function hide(prototype)
	if prototype.hidden and prototype.hidden_in_factoriopedia then
		return false
	end
	prototype.hidden = true
	prototype.hidden_in_factoriopedia = true
	return true
end

local function rename_entries(entries, renamed)
	local changed = false
	for _, entry in pairs(entries or {}) do
		if entry.type == "fluid" and renamed[entry.name] then
			entry.name = renamed[entry.name]
			changed = true
		end
	end
	return changed
end

local function rename_fluid_box(box, renamed)
	if type(box) == "table" and box.filter and renamed[box.filter] then
		box.filter = renamed[box.filter]
		return true
	end
	return false
end

-- The keys of a prototype that hold one fluid box.
local fluid_box_keys = {"fluid_box", "input_fluid_box", "output_fluid_box"}

-- Every place a prototype names a fluid that the game reads in this set of mods.
local function rename_everywhere(renamed, skipped)
	local recipes, others = 0, 0
	for name, recipe in pairs(data.raw.recipe or {}) do
		if not skipped[name] then
			local changed = rename_entries(recipe.ingredients, renamed)
			changed = rename_entries(recipe.results, renamed) or changed
			if recipe.main_product and renamed[recipe.main_product] then
				recipe.main_product = renamed[recipe.main_product]
				changed = true
			end
			if changed then
				recipes = recipes + 1
			end
		end
	end

	for _, turret in pairs(data.raw["fluid-turret"] or {}) do
		local attack = turret.attack_parameters
		for _, ammo in pairs(attack and attack.fluids or {}) do
			if renamed[ammo.type] then
				ammo.type = renamed[ammo.type]
				others = others + 1
			end
		end
	end

	for _, prototypes in pairs(data.raw) do
		for _, prototype in pairs(prototypes) do
			if type(prototype) == "table" then
				for _, key in ipairs(fluid_box_keys) do
					if rename_fluid_box(prototype[key], renamed) then
						others = others + 1
					end
				end
				for _, box in pairs(type(prototype.fluid_boxes) == "table" and prototype.fluid_boxes or {}) do
					if rename_fluid_box(box, renamed) then
						others = others + 1
					end
				end
				if type(prototype.energy_source) == "table" and rename_fluid_box(prototype.energy_source.fluid_box, renamed) then
					others = others + 1
				end
			end
		end
	end

	for _, tile in pairs(data.raw.tile or {}) do
		if tile.fluid and renamed[tile.fluid] then
			tile.fluid = renamed[tile.fluid]
			others = others + 1
		end
	end

	for _, resource in pairs(data.raw.resource or {}) do
		local minable = resource.minable
		if minable then
			if minable.required_fluid and renamed[minable.required_fluid] then
				minable.required_fluid = renamed[minable.required_fluid]
				others = others + 1
			end
			if rename_entries(minable.results, renamed) then
				others = others + 1
			end
		end
	end

	for _, technology in pairs(data.raw.technology or {}) do
		local trigger = technology.research_trigger
		if trigger and trigger.fluid and renamed[trigger.fluid] then
			trigger.fluid = renamed[trigger.fluid]
			others = others + 1
		end
	end

	return recipes, others
end

-- Items named after the fluid that are made of it: hydrogen-chloride-barrel, hydrogen-chloride-titanium-barrel.
local function barrel_items(fluid)
	local items = {}
	for _, name in ipairs({fluid .. "-barrel", fluid .. "-titanium-barrel"}) do
		if data.raw.item and data.raw.item[name] then
			items[name] = true
		end
	end
	return items
end

local function add_users(users, entries, recipe_name)
	for _, entry in pairs(entries or {}) do
		local set = users[entry.name]
		if set then
			set[recipe_name] = true
		end
	end
end

-- One pass over the recipes for all fluids: a pass for each fluid cost about a second in a pack of 60k recipes.
-- users: barrel -> the recipes with the barrel as an ingredient or a result.
-- makers: fluid -> the recipes with the fluid as a result, in the order of pairs, so that the first visible one is
-- the one a scan finds. Whether a maker is visible is asked when it is needed: retiring a fluid hides recipes.
-- Retiring removes no recipe and changes no ingredient or result, so the index holds while the fluids retire.
local function recipe_index(barrels, fluids)
	local users, makers = {}, {}
	for barrel in pairs(barrels) do
		users[barrel] = {}
	end
	for fluid in pairs(fluids) do
		makers[fluid] = {}
	end
	if not (next(users) or next(makers)) then
		return {users = users, makers = makers}
	end
	local any_users = next(users) ~= nil
	for name, recipe in pairs(data.raw.recipe or {}) do
		if any_users then
			add_users(users, recipe.ingredients, name)
			add_users(users, recipe.results, name)
		end
		for _, result in pairs(recipe.results or {}) do
			local list = result.type == "fluid" and makers[result.name]
			-- a recipe that makes the fluid twice is listed once
			if list and list[#list] ~= name then
				list[#list + 1] = name
			end
		end
	end
	return {users = users, makers = makers}
end

-- The recipes that only exist for the retired fluid: the per-fluid service recipes and every recipe with its
-- barrels as an ingredient or a result.
local function retired_recipes(fluid, barrels, index)
	local recipes = {}
	for _, pattern in ipairs(service_recipes) do
		local name = string.format(pattern, fluid)
		if data.raw.recipe and data.raw.recipe[name] then
			recipes[name] = true
		end
	end
	for barrel in pairs(barrels) do
		for name in pairs(index.users[barrel]) do
			recipes[name] = true
		end
	end
	return recipes
end

local function remove_unlocks(recipes)
	local removed = 0
	for _, technology in pairs(data.raw.technology or {}) do
		local effects = technology.effects
		if effects then
			for index = #effects, 1, -1 do
				local effect = effects[index]
				if effect.type == "unlock-recipe" and recipes[effect.recipe] then
					table.remove(effects, index)
					removed = removed + 1
				end
			end
		end
	end
	return removed
end

-- Nothing but the retired recipes makes the fluid, so nothing else needs them.
local function made_elsewhere(fluid, retired, index)
	for _, name in ipairs(index.makers[fluid]) do
		if not retired[name] and visible(data.raw.recipe[name]) then
			return name
		end
	end
	return nil
end

local function retire(fluid, index)
	local barrels = barrel_items(fluid)
	local recipes = retired_recipes(fluid, barrels, index)
	local maker = made_elsewhere(fluid, recipes, index)
	if maker then
		log("razi-protocol: " .. fluid .. " is still made by " .. maker .. ", its flaring, voiding and barrels stay")
		return
	end
	local hidden = 0
	for name in pairs(recipes) do
		if hide(data.raw.recipe[name]) then
			hidden = hidden + 1
		end
	end
	for name in pairs(barrels) do
		if hide(data.raw.item[name]) then
			hidden = hidden + 1
		end
	end
	local unlocks = remove_unlocks(recipes)
	if hidden > 0 or unlocks > 0 then
		log("razi-protocol: retired fluid " .. fluid .. ": hid " .. hidden .. " recipes and barrels, removed " .. unlocks
			.. " unlocks")
	end
end

function shared_fluids.data_final_fixes()
	local fluids = data.raw.fluid or {}
	local renamed = {}
	for old, new in pairs(merged) do
		if visible(fluids[old]) and visible(fluids[new]) then
			renamed[old] = new
		end
	end

	-- The retired fluid's own barrel and service recipes are hidden below, not renamed: renamed, they would be
	-- second barrels and flare recipes of the K2 fluid.
	local skipped = {}
	local renamed_barrels = {}
	for old in pairs(renamed) do
		for barrel in pairs(barrel_items(old)) do
			renamed_barrels[barrel] = true
		end
	end
	local before_renaming = recipe_index(renamed_barrels, {})
	for old in pairs(renamed) do
		for name in pairs(retired_recipes(old, barrel_items(old), before_renaming)) do
			skipped[name] = true
		end
	end

	if next(renamed) then
		local recipes, others = rename_everywhere(renamed, skipped)
		for old, new in pairs(renamed) do
			hide(fluids[old])
			log("razi-protocol: " .. old .. " is " .. new .. " now: " .. recipes .. " recipes and " .. others
				.. " other prototypes changed")
		end
	end

	if not mods["Krastorio2-spaced-out"] then
		return
	end
	local retired = {}
	for old in pairs(renamed) do
		retired[#retired + 1] = old
	end
	for _, material in ipairs(k2so_materials) do
		local old = fluids[material]
		if old and old.hidden and visible(fluids["kr-" .. material]) then
			retired[#retired + 1] = material
		end
	end
	table.sort(retired)
	local barrels, retiring = {}, {}
	for _, fluid in ipairs(retired) do
		retiring[fluid] = true
		for barrel in pairs(barrel_items(fluid)) do
			barrels[barrel] = true
		end
	end
	local index = recipe_index(barrels, retiring)
	for _, fluid in ipairs(retired) do
		retire(fluid, index)
	end
end

return shared_fluids
