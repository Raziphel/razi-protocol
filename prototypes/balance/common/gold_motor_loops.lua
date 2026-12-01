-- Lignumis 2.13.2 prototypes/compatibility/crushing-industry.lua:42,51 allows productivity
-- on crushed-gold-smelting, adding gold plates to the gold-processing chain from crushed ore.
-- Foliax 3.0.12 prototypes/recipe.lua:95,100-111 allows productivity and auto-recycling
-- on the perpetual motor, whose surplus can feed its crafting and recycling chain.
-- Arcanyx 1.1.7 prototypes/voidstone.lua:258-275 allows productivity on
-- voidstone-brick-from-crushed-voidstone, feeding crushed-voidstone back into recycling.
-- These productivity gains can compound through those loops; cap each recipe by disabling
-- productivity and setting maximum_productivity to zero.
local M = {}

local recipes = { "crushed-gold-smelting", "foliax-perpectual-motor", "voidstone-brick-from-crushed-voidstone" }

local function note(name)
	if log then
		log("razi-protocol: " .. name .. " takes no productivity")
	end
end

function M.data_final_fixes()
	for _, name in ipairs(recipes) do
		local recipe = (data.raw.recipe or {})[name]
		if recipe and recipe.allow_productivity == true and recipe.maximum_productivity == nil then
			recipe.allow_productivity = false
			recipe.maximum_productivity = 0
			note(name)
		end
	end
end

return M
