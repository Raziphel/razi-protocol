local silica_yield = {}
local recipe_matches = require("prototypes.balance.common.recipe_matches")

-- BZ Silicon makes 3 silica from 1 Krastorio 2 quartz (bzsilicon/prototypes/silica-recipe.lua:6-15) and takes 18 silica for
-- 3 silicon, so silicon costs 2 quartz as in Krastorio 2. When another mod makes sand from stone, it cuts the yield to 1 for
-- its own stone recipe (recipe-updates.lua:281-291), but the quartz recipe has no stone to replace and only loses the yield.
-- The recycling recipe was built from the cut recipe and has to return a quarter of the quartz of one silica again.
local QUARTZ = { { type = "item", name = "kr-quartz", amount = 1 } }
local CUT = { { type = "item", name = "silica", amount = 1 } }
local YIELD = 3

function silica_yield.data_final_fixes()
	local recipes = data.raw.recipe or {}
	local silica = recipes["silica"]
	local results = silica and silica.results
	if not results or not recipe_matches.matches(silica, QUARTZ, CUT) then
		return
	end
	results[1].amount = YIELD
	log("razi-protocol: silica gives " .. YIELD .. " silica instead of 1")

	local recycling = recipes["silica-recycling"]
	local returned = recycling and recycling.results and #recycling.results == 1 and recycling.results[1]
	if returned and returned.name == "kr-quartz" and returned.amount == 0 and returned.extra_count_fraction == 0.25 then
		returned.extra_count_fraction = 0.25 / YIELD
		log("razi-protocol: silica-recycling returns a quarter of the quartz of one silica")
	end
end

return silica_yield
