local compat = {}

local xy_k2so_placeholder_connections = {
	{
		name = "nauvis-moshine",
		from = "nauvis",
		to = "moshine",
		length = 25000
	},
	{
		name = "vulcanus-moshine",
		from = "vulcanus",
		to = "moshine",
		length = 10000
	}
}

local function xy_k2so_enhancements_active()
	return mods["xy-k2so-enhancements-nulls-fork"]
end

local function patch_xy_k2so_globals()
	if xy_k2so_enhancements_active() and not sounds then
		sounds = require("__base__.prototypes.entity.sounds")
	end
end

local function route_exists(name)
	return data.raw["space-connection"] and data.raw["space-connection"][name]
end

local function location_exists(name)
	return
		(data.raw.planet and data.raw.planet[name]) or
		(data.raw["space-location"] and data.raw["space-location"][name])
end

local function add_xy_k2so_placeholder_connections()
	if not xy_k2so_enhancements_active() then
		return
	end

	local asteroid_util = require("__space-age__.prototypes.planet.asteroid-spawn-definitions")

	for _, connection in pairs(xy_k2so_placeholder_connections) do
		if not route_exists(connection.name) and location_exists(connection.from) and location_exists(connection.to) then
			data:extend({
				{
					type = "space-connection",
					name = connection.name,
					subgroup = "planet-connections",
					from = connection.from,
					to = connection.to,
					length = connection.length,
					asteroid_spawn_definitions = asteroid_util.spawn_definitions(asteroid_util.nauvis_fulgora)
				}
			})
		end
	end
end

local function remove_xy_k2so_placeholder_connections()
	if not data.raw["space-connection"] then
		return
	end

	for _, connection in pairs(xy_k2so_placeholder_connections) do
		data.raw["space-connection"][connection.name] = nil
	end

	data.raw["space-connection"]["moshine-maraxsis"] = nil
end

local item_exists = require("prototypes.fixes.common.sanity_helpers").item_exists

local function fluid_exists(name)
	return data.raw.fluid and data.raw.fluid[name]
end

local function entry_name(entry)
	return entry and (entry.name or entry[1])
end

local function set_entry_name(entry, name)
	if entry.name then
		entry.name = name
	else
		entry[1] = name
	end
end

local function entry_type(entry)
	return entry and (entry.type or "item")
end

local function replace_recipe_ingredient(recipe_name, from, to)
	local recipe = data.raw.recipe and data.raw.recipe[recipe_name]
	if not recipe then
		return
	end

	local function replace_in_ingredients(ingredients)
		for _, ingredient in pairs(ingredients or {}) do
			if entry_name(ingredient) == from then
				set_entry_name(ingredient, to)
			end
		end
	end

	replace_in_ingredients(recipe.ingredients)
end

local function rename_fluid_entries(entries, renames)
	for _, entry in pairs(entries or {}) do
		if entry_type(entry) == "fluid" then
			local to = renames[entry_name(entry)]
			if to then
				set_entry_name(entry, to)
			end
		end
	end
end

local function replace_missing_magazine_ingredients_globally(from, to)
	if item_exists(from) or not item_exists(to) then
		return
	end

	for recipe_name, _ in pairs(data.raw.recipe or {}) do
		replace_recipe_ingredient(recipe_name, from, to)
	end
end

-- Renames each fluid of `renames` (from -> to) in one pass over the recipes and one over data.raw. No `to` is also a
-- `from`, so the renames do not depend on their order.
local function replace_fluids_globally(renames)
	if not next(renames) then
		return
	end

	for _, recipe in pairs(data.raw.recipe or {}) do
		rename_fluid_entries(recipe.ingredients, renames)
		rename_fluid_entries(recipe.results, renames)

		local main_product = recipe.main_product and renames[recipe.main_product]
		if main_product then
			recipe.main_product = main_product
		end
	end

	for _, prototype_type in pairs(data.raw or {}) do
		for _, prototype in pairs(prototype_type) do
			local minable = prototype.minable
			if minable then
				local result = minable.result and renames[minable.result]
				if result then
					minable.result = result
				end

				for _, entry in pairs(minable.results or {}) do
					local to = renames[entry_name(entry)]
					if to then
						set_entry_name(entry, to)
					end
				end
			end
		end
	end

	for _, tile in pairs(data.raw.tile or {}) do
		local fluid = tile.fluid and renames[tile.fluid]
		if fluid then
			tile.fluid = fluid
		end
	end
end

local function resync_paracelsin_common_gases()
	if not mods["Paracelsin"] or not mods["paracelsin-krastorio-compatibility-plus"] or not mods["nulls-k2so-tweaks"] then
		return
	end

	-- `paracelsin-krastorio-compatibility-plus` intentionally swaps
	-- Paracelsin's native gases to Krastorio's variants, while
	-- `nulls-k2so-tweaks` later standardizes K2 gases back to the common
	-- `nitrogen` / `nitric-acid` prototypes. Re-assert the common fluids in the
	-- final compat pass so Paracelsin lake tiles and any late-touched recipes
	-- agree on the same gas family.
	local renames = {}
	for from, to in pairs({["kr-nitrogen"] = "nitrogen", ["kr-nitric-acid"] = "nitric-acid"}) do
		if fluid_exists(from) and fluid_exists(to) then
			renames[from] = to
		end
	end
	replace_fluids_globally(renames)

	-- `paracelsin-krastorio-compatibility-plus` also hides the common fluids
	-- when it swaps them out. After the swap back they are the ones in use,
	-- but hidden ones cannot be picked in circuit and train conditions or pump
	-- filters, and the signal list offers the unused K2 fluids instead. Show
	-- the used fluids and hide the K2 ones that nothing uses any more.
	local used = {}
	for _, recipe in pairs(data.raw.recipe or {}) do
		for _, entry in pairs(recipe.ingredients or {}) do
			if entry.type == "fluid" then
				used[entry_name(entry)] = true
			end
		end
		for _, entry in pairs(recipe.results or {}) do
			if entry.type == "fluid" then
				used[entry_name(entry)] = true
			end
		end
	end

	for common, k2 in pairs({["nitrogen"] = "kr-nitrogen", ["nitric-acid"] = "kr-nitric-acid"}) do
		local common_fluid, k2_fluid = fluid_exists(common), fluid_exists(k2)
		if common_fluid and used[common] and k2_fluid and not used[k2] then
			local changed = false
			if common_fluid.hidden then
				common_fluid.hidden = nil
				changed = true
			end
			if common_fluid.hidden_in_factoriopedia ~= false then
				common_fluid.hidden_in_factoriopedia = false
				changed = true
			end
			if not k2_fluid.hidden then
				k2_fluid.hidden = true
				changed = true
			end
			if changed then
				log("razi-protocol: showed common fluid " .. common .. " in Factoriopedia and hid " .. k2)
			end
		end
	end
end

function compat.data()
	patch_xy_k2so_globals()
	add_xy_k2so_placeholder_connections()
end

function compat.data_updates()
	patch_xy_k2so_globals()
	remove_xy_k2so_placeholder_connections()
end

function compat.data_final_fixes()
	replace_missing_magazine_ingredients_globally("kr-rifle-magazine", "firearm-magazine")
	resync_paracelsin_common_gases()
end

return compat
