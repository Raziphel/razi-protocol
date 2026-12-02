-- Visible items of other mods that nothing in the game makes (tests/load/check-mod found them, 2026-12-02). Each is
-- hidden only while it still has no source: a recipe the player can unlock, a fixed recipe of a machine, something to
-- mine or loot, a shortcut, a spoil or burnt result.
-- * s6x-pollution-filter-green: IridescentIndustry defines the item always (prototypes/prismorphing-green.lua:66-78),
--   its recipe only with air purification on (:80-98).
-- * yir_fuel_energy: yi_railway has no recipe for it (prototypes/z_items.lua:149); only yir_fuel_energy_u1 has one.
-- * fu_space_probe_science_item_1: 248k-Redux has a recipe (prototypes/fu_recipes.lua:1250) no technology unlocks.
-- * weathered-artifact: moon-eneas gives it only in its Lignumis patch (prototypes/patches/lignumis-recipe.lua:72-90).
-- * ske_nanometal_plate: skewer_shattered_planet has no recipe for it (prototypes/item.lua:574).
local orphan_items = {}

local ITEMS = {
	"s6x-pollution-filter-green",
	"yir_fuel_energy",
	"fu_space_probe_science_item_1",
	"weathered-artifact",
	"ske_nanometal_plate",
}

---@param value any
---@return table
local function list(value)
	if type(value) ~= "table" then
		return {}
	end
	if value.name or value.type then
		return { value }
	end
	return value
end

---@return table<string, true>
local function unlocked_recipes()
	local unlocked = {}
	for name, recipe in pairs(data.raw.recipe or {}) do
		if recipe.enabled ~= false then
			unlocked[name] = true
		end
	end
	for _, technology in pairs(data.raw.technology or {}) do
		if not technology.hidden and technology.enabled ~= false then
			for _, effect in ipairs(technology.effects or {}) do
				if effect.type == "unlock-recipe" and effect.recipe then
					unlocked[effect.recipe] = true
				end
			end
		end
	end
	return unlocked
end

---@param wanted table<string, true>
---@return table<string, true> the wanted items something makes
local function sources_of(wanted)
	local found = {}
	local function add(name)
		if type(name) == "string" and wanted[name] then
			found[name] = true
		end
	end
	local function add_results(results)
		for _, result in ipairs(list(results)) do
			if type(result) == "table" and (result.type or "item") == "item" then
				add(result.name)
			end
		end
	end

	local unlocked = unlocked_recipes()
	for name, recipe in pairs(data.raw.recipe or {}) do
		local recycling = string.sub(name, -10) == "-recycling"
		for _, category in ipairs(recipe.categories or {}) do
			recycling = recycling or category == "recycling"
		end
		if unlocked[name] and not recipe.hidden and not recycling then
			add_results(recipe.results)
		end
	end
	for type_name, prototypes in pairs(data.raw) do
		for _, prototype in pairs(prototypes) do
			if type(prototype) == "table" then
				if type(prototype.minable) == "table" and not prototype.stack_size then
					add(prototype.minable.result)
					add_results(prototype.minable.results)
				end
				add_results(prototype.loot)
				for _, loot in ipairs(list(prototype.loot)) do
					if type(loot) == "table" then
						add(loot.item)
					end
				end
				if type(prototype.fixed_recipe) == "string" and data.raw.recipe and data.raw.recipe[prototype.fixed_recipe] then
					add_results(data.raw.recipe[prototype.fixed_recipe].results)
				end
				if type_name == "shortcut" or type_name == "custom-input" then
					add(prototype.item_to_spawn)
				end
				add(prototype.spoil_result)
				add(prototype.burnt_result)
				add(prototype.plant_result)
				add_results(prototype.rocket_launch_products)
			end
		end
	end
	return found
end

function orphan_items.data_final_fixes()
	local items = data.raw.item or {}
	local wanted = {}
	for _, name in ipairs(ITEMS) do
		if items[name] and not items[name].hidden then
			wanted[name] = true
		end
	end
	if not next(wanted) then
		return
	end
	local made = sources_of(wanted)
	for _, name in ipairs(ITEMS) do
		if wanted[name] and not made[name] then
			items[name].hidden = true
			log("razi-protocol: item " .. name .. " is hidden, nothing makes it")
		end
	end
end

return orphan_items
