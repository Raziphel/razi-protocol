-- Recipes of other mods that start disabled and that nothing unlocks: dead entries in Factoriopedia. Only the recipes
-- listed here are hidden. A recipe of any other mod stays as its author left it, because the mod may enable it from a
-- script, which the data stage cannot see (pyColdChainLogistics_1.4.1/script/thermal-unlocks.lua:10).
-- tests/load/check-mod fails on a new dead recipe: add it here, or accept it in exceptions.lua with a reason.
-- A listed recipe is hidden only while it is disabled, no technology unlocks it (alternative_unlock_methods included)
-- and no machine has it as fixed_recipe, which works without an unlock (Solar-Halo_1.2.4/rocketsilo/data.lua:42).
-- * rci-rocketizer: Rubia replaces it with rubia-rci-rocketizer (prototypes/entity/rocketizer-merge.lua:23-37).
-- * unit-07: moon-eneas removes its technology (prototypes/patches/tech.lua:1-10).
-- * Construction_Drone: moon-eneas disables it (prototypes/patches/construction-drones.lua:4) and delivers the drones.
-- * uranium-rounds-magazine: Krastorio 2 replaces it with kr-uranium-rifle-magazine.
-- * the others: no technology unlocks them in the finished data and no script of their mods enables them.
local dead_recipes = {}

local RECIPES = {
	-- exotic-space-industries-razi
	"ei-advanced-rocket-fuel",
	"ei-crystal-accumulator-gaia",
	"ei-extract-water",
	"ei-gaia-pump",
	"ei-induction-matrix-advanced-solenoid",
	"ei-tank",
	-- 248k-Redux
	"el_purify_uranium_acidic",
	"fi_miner",
	"fu_crystal_from_fluid",
	"fu_lead_ore",
	"fu_star_engine_cooler_7_recipe",
	"fu_stelerator_1",
	-- skewer_shattered_planet
	"ske_americium_241_fluid",
	"ske_americium_241_reform",
	"ske_americium_241_tiny_fluid",
	"ske_craptonite_isotope",
	"ske_oxygen_hydrogen",
	-- moon-eneas
	"Construction_Drone",
	"guilt-science-pack",
	"resignation-science-pack",
	"unit-07",
	-- Solar-Halo
	"halo-charged-electrolyte-flaring",
	"halo-charged-electrolyte-outlet",
	-- aai-industry, Krastorio2-spaced-out
	"electronic-circuit-wood",
	"kr-electronic-circuit-wood",
	"kr-imersite-rounds-magazine",
	"uranium-rounds-magazine",
	-- other mods
	"glass",
	"linox-item_linox-science-pack",
	"rci-rocketizer",
	"salt",
}

-- The science pack is hidden together with its recipe.
local SCIENCE_TOOLS = {
	["guilt-science-pack"] = true,
	["resignation-science-pack"] = true,
	["linox-item_linox-science-pack"] = true,
}

-- Items that only the hidden recipe makes: hidden together with it. entity is the type of the building the item places.
local DEAD_ITEMS = {
	["ei-advanced-rocket-fuel"] = {},
	["ei-gaia-pump"] = {entity = "offshore-pump"},
	["ei-induction-matrix-advanced-solenoid"] = {entity = "container"},
}

local function unlocked_recipes(technologies)
	local unlocked = {}
	for _, technology in pairs(technologies) do
		for _, effect in ipairs(technology.effects or {}) do
			if effect.type == "unlock-recipe" and effect.recipe then
				unlocked[effect.recipe] = true
			end
		end
	end
	return unlocked
end

local function fixed_recipes(raw)
	local fixed = {}
	for _, prototypes in pairs(raw) do
		if type(prototypes) == "table" then
			for _, prototype in pairs(prototypes) do
				if type(prototype) == "table" and prototype.fixed_recipe then
					fixed[prototype.fixed_recipe] = true
				end
			end
		end
	end
	return fixed
end

function dead_recipes.data_final_fixes()
	local raw = data and data.raw or {}
	local recipes = raw.recipe or {}
	local tools = raw.tool or {}
	local unlocked = unlocked_recipes(raw.technology or {})
	local fixed = fixed_recipes(raw)

	for _, name in ipairs(RECIPES) do
		local recipe = recipes[name]
		if recipe and recipe.enabled == false and not recipe.hidden and not unlocked[name] and not fixed[name]
			and #(recipe.alternative_unlock_methods or {}) == 0 then
			recipe.hidden = true
			log("razi-protocol: " .. name .. " is hidden, no technology unlocks it")

			if SCIENCE_TOOLS[name] and tools[name] and not tools[name].hidden then
				tools[name].hidden = true
				log("razi-protocol: " .. name .. " is hidden, its recipe is hidden")
			end

			local item_data = DEAD_ITEMS[name]
			local item = raw.item and raw.item[name]
			if item_data then
				if item and not item.hidden then
					item.hidden = true
					log("razi-protocol: " .. name .. " is hidden, its recipe is hidden")
				end
				local entity = item_data.entity
				local placeable = entity and raw[entity] and raw[entity][name]
				if placeable then
					placeable.hidden_in_factoriopedia = true
				end
			end
		end
	end
end

return dead_recipes
