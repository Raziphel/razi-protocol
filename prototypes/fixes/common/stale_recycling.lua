local recycling_sources = require("prototypes.fixes.common.recycling_sources")

local stale_recycling = {}

-- The recycler reads every recipe in data-updates.lua, and Krastorio2 2.1.4 reads them once more in its data-final-fixes
-- (prototypes/compatibility/recycler-final-fixes.lua:9-11). A mod that changes a recipe after that leaves the recycling
-- recipe of the old one: the hyper inserter returns uranium fuel cells and low density structures that it no longer
-- takes, worth more than the inserter itself.
--
-- The items below lost their recycling this way. A list and not a rule for every item: a recycling recipe that differs from
-- the recipe is often written by hand (Cerys, Voidcraft, Arcanyx, Crushing Industry, Panglia). recycling_sources.lua
-- compares the items that come back with the ingredients and builds the recipe again with the recycler's own generator.
-- processing-unit is left out on purpose: Null's K2SO Tweaks returns 0.25 advanced circuits and 0.75 rare metals
-- (k2so-tweaks/patches/modify-recycling-results.lua:26-31), and the 0.75 circuits of a true quarter would let
-- kr-bio-processing-circuit gain circuits on open and closed loops (balance/Krastorio2-spaced-out/loops.lua).
local ITEMS = {
	-- xy-k2so-enhancements-nulls-fork 0.8.6: fixes/recipe.lua:125-172, updates/apia.lua:54, updates/planetaris.lua:11,
	-- patches/entity.lua:25,47
	"speed-module-4-S", "efficiency-module-4-S", "productivity-module-4-S", "quality-module-4-S",
	"gold-railgun-turret", "gold-heat-pipe", "hyper-inserter", "artillery-shell-with-phosphorus",
	"planetaris-hyper-underground-belt", "kr-advanced-chemical-plant", "electrochemical-plant",
	-- ribbonia 1.1.0: lane-splitter-final-fixes.lua makes two lane splitters of one splitter
	"wood-lane-splitter", "lane-splitter", "fast-lane-splitter", "express-lane-splitter", "turbo-lane-splitter",
	"kr-superior-lane-splitter", "space-beryllium-lane-splitter",
	-- foliax 3.0.22: prototypes/mod-compat.lua:114 replaces its glass, which is hidden and has no use
	"foliax-glass-bottle", "foliax-research-bottle",
	-- planetaris-hyarion 1.3.24: compat/lamp-post.lua, heavy_gun_turret 0.3.1: data-final-fixes.lua:5
	"lamp-post", "heavy-gun-turret",
	-- corrundum- and paracelsin-krastorio-compatibility-plus create the recipes last; the data returned only itself
	"electrochemical-research-data", "galvanization-research-data",
	-- LargerLamps-2_0, exotic-space-industries-razi and 248k-Redux in their data-final-fixes
	"deadlock-large-lamp", "deadlock-floor-lamp", "deadlock-copper-lamp", "deadlock-electric-copper-lamp",
	"ei-burner-quarry", "ei-electric-quarry", "ei-fast-loader", "ei-express-loader", "ei-fueler",
	"ei-quantum-age-tech", "ei-superior-data", "fu_ki_core",
}

function stale_recycling.data_final_fixes()
	for _, item_name in ipairs(ITEMS) do
		recycling_sources.rebuild_outdated(item_name)
	end
end

return stale_recycling
