-- BZ Silicon re-declares this technology without these unlocks (Moshine_1.2.14/data-updates.lua:195-220).
local raw_data_unlocks = {}

local recipes = {
	"datacell-raw-data",
	"datacell-remove-raw-data",
}

local function recipe_unlockers(technologies)
	local unlockers = {}
	for _, technology in pairs(technologies) do
		for _, effect in ipairs(technology.effects or {}) do
			if effect.type == "unlock-recipe" and effect.recipe then
				unlockers[effect.recipe] = true
			end
		end
	end
	return unlockers
end

function raw_data_unlocks.data_final_fixes()
	if not (mods and mods["Moshine"]) then
		return
	end

	local raw = data and data.raw or {}
	local technologies = raw.technology or {}
	local recipes_raw = raw.recipe or {}
	local extractor = technologies["moshine-tech-data-extractor"]
	if not extractor then
		return
	end

	local unlockers = recipe_unlockers(technologies)
	extractor.effects = extractor.effects or {}
	for _, name in ipairs(recipes) do
		if recipes_raw[name] and not unlockers[name] then
			extractor.effects[#extractor.effects + 1] = { type = "unlock-recipe", recipe = name }
			unlockers[name] = true
			log("razi-protocol: " .. name .. " is unlocked by moshine-tech-data-extractor")
		end
	end
end

return raw_data_unlocks
