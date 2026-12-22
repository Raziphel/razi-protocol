local recycling_enabled = {}

-- moon-eneas 1.0.10 enables every "recycling" recipe from the start, including recipes without hand crafting, for its
-- early steam recycler, and switches only scrap-recycling back off (moon-eneas_1.0.10/prototypes/patches/tech.lua:19-33).
-- Hand-crafted recycling recipes that a technology unlocks are the same kind as scrap-recycling: the nuclear scrap of
-- Cerys, the destabilized cube matter of Cubium, the spaceship scrap of Frozeta, the scrap of Nulla and of Balack.
-- Left enabled, they sit in the hand-crafting menu from the start; they stay behind their technologies. A visible
-- recycling recipe opened by a visible technology effect also stays disabled until that technology, even without
-- hand crafting.
function recycling_enabled.data_final_fixes()
	local unlocked = {}
	for _, technology in pairs(data.raw.technology or {}) do
		for _, effect in pairs(technology.effects or {}) do
			if effect.type == "unlock-recipe" then
				unlocked[effect.recipe] = true
			end
		end
	end

	for name, recipe in pairs(data.raw.recipe or {}) do
		local recycling, hand_crafting = false, false
		for _, category in pairs(recipe.categories or {}) do
			recycling = recycling or category == "recycling"
			hand_crafting = hand_crafting or category == "hand-crafting"
		end

		if recycling and hand_crafting and unlocked[name] and recipe.enabled ~= false then
			recipe.enabled = false
			log("razi-protocol: " .. name .. " is disabled until a technology unlocks it")
		end
	end

	local visibly_unlocked = {}
	for _, technology in pairs(data.raw.technology or {}) do
		if technology.hidden ~= true then
			for _, effect in pairs(technology.effects or {}) do
				if effect.type == "unlock-recipe" and effect.hidden ~= true then
					visibly_unlocked[effect.recipe] = true
				end
			end
		end
	end

	for name, recipe in pairs(data.raw.recipe or {}) do
		local recycling = false
		for _, category in pairs(recipe.categories or {}) do
			recycling = recycling or category == "recycling"
		end
		---@diagnostic disable-next-line: undefined-field
		recycling = recycling or recipe.category == "recycling"

		if recipe.hidden ~= true and recycling and recipe.enabled ~= false and visibly_unlocked[name] then
			recipe.enabled = false
			log("razi-protocol: " .. name .. " is disabled until a technology unlocks it")
		end
	end
end

return recycling_enabled
