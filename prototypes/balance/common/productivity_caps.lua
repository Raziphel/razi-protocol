local productivity_caps = {}

-- Productivity caps on single recipes that close a loop which only productivity opens (break-even at or below
-- +100 % on one recipe; the loops that need more are left open). Each cap is set only while the recipe still has the
-- value the mod wrote.
local caps = {
	-- pelagos: 10 nutrients -> 20 spoilage in a bioassembler (+75 % base), spoilage -> nutrients with the infinite research
	{ "nutrients-spoiling", nil, 0 },
	-- linox: 150 lava + 50 crude -> 5 coal, the oil processing research pays off at +72 %
	{ "linox-recipe_rapid-distillation", nil, 0.5 },
	-- dea-dia-system: slime weed -> fiber + gel -> fiber, both with the slimeweed research (+81 % breaks even)
	{ "gel-polymerization", nil, 0 },
	{ "slime-weed-processing", nil, 2 },
	-- PlanetAthos: 1 electronic circuit + 1 silicon -> 1 advanced circuit, recycled back to 0.5 electronic circuit
	-- (and half of the rest); +100 % breaks even
	{ "advanced-circuit-from-silicon", nil, 1 },
	-- BZ Carbon adds this loop recipe to LDS productivity research; it breaks even at +100% (bzcarbon/nanotubes-final.lua:10).
	{ "low-density-structure-nanotubes", nil, 1 },
	-- Planetaris Arig's carbon loop breaks even at +100% productivity (planetaris-arig/prototypes/recipe.lua:794-818).
	{ "planetaris-carbon", nil, 1 },
}

function productivity_caps.data_final_fixes()
	for _, cap in ipairs(caps) do
		local recipe = data.raw.recipe[cap[1]]
		if recipe and recipe.maximum_productivity == cap[2] then
			recipe.maximum_productivity = cap[3]
			log("razi-protocol: " .. cap[1] .. " takes at most +" .. cap[3] * 100 .. " % productivity")
		end
	end

	-- Krastorio 2 sand: cap only the audited stone-crushing recipe (Krastorio2/prototypes/recipes/crushing.lua:100-110).
	local sand = data.raw.recipe["kr-sand"]
	local sand_ingredients = sand and sand.ingredients
	local sand_results = sand and sand.results
	if sand and sand_ingredients and sand_results and sand.maximum_productivity == nil
		and sand.allow_productivity == true and #sand_ingredients == 1 and #sand_results == 1
		and (sand_ingredients[1].type or "item") == "item" and sand_ingredients[1].name == "stone"
		and sand_ingredients[1].amount == 3
		and (sand_results[1].type or "item") == "item" and sand_results[1].name == "kr-sand"
		and sand_results[1].amount == nil and sand_results[1].amount_min == 7 and sand_results[1].amount_max == 8
		and sand_results[1].extra_count_fraction == nil then
		sand.maximum_productivity = 0.5
		log("razi-protocol: kr-sand takes at most +50 % productivity")
	end

	-- Krastorio2_2.1.4/prototypes/recipes/smelting.lua:69 makes 8 glass from 16 sand. Recycling returns 0.5 sand per glass.
	-- So +300% productivity is break-even; the +200% cap leaves room for quality cycling without making the loop profitable.
	local glass = data.raw.recipe["kr-glass"]
	local glass_ingredients = glass and glass.ingredients
	local glass_results = glass and glass.results
	local glass_ingredient = glass_ingredients and glass_ingredients[1]
	local glass_result = glass_results and glass_results[1]
	if glass and glass.allow_productivity == true and glass.maximum_productivity == nil
		and type(glass_ingredients) == "table" and type(glass_results) == "table"
		and #glass_ingredients == 1 and #glass_results == 1
		and type(glass_ingredient) == "table" and glass_ingredient.type == "item"
		and glass_ingredient.name == "kr-sand" and glass_ingredient.amount == 16
		and type(glass_result) == "table" and glass_result.type == "item"
		and glass_result.name == "kr-glass" and glass_result.amount == 8
		and glass_result.amount_min == nil and glass_result.amount_max == nil
		and glass_result.extra_count_fraction == nil and glass_result.independent_probability == nil
		and glass_result.shared_probability == nil and glass_result.ignored_by_productivity == nil then
		glass.maximum_productivity = 2
		log("razi-protocol: kr-glass takes at most +200 % productivity")
	end
end

-- 10 U-238 sell for 20 matter, not 47.1. At 47.1 two rounds pay:
-- 1. Without any productivity: 8 matter buy 10 uranium ore and 7.5 matter 60 fluorine, Crystalline's fluorination and
--    centrifuging make 5.96 U-238 of them, and those sell for 28 matter. At 20 the round returns 0.77.
-- 2. With +300 % from nuclear-isotope-extraction-productivity: 8 matter buy 10 uranium ore, and those make 3.97 U-238 on
--    average, 18.7 matter. At 20 they sell for 7.9, the iron ore and stone of the same craft add 1.2.
function productivity_caps.uranium_data_final_fixes()
	local recipe = data.raw.recipe["kr-uranium-238-to-matter"]
	for _, product in pairs(recipe and recipe.results or {}) do
		if product.name == "kr-matter" and product.amount == 47.1 then
			product.amount = 20
			for _, key in pairs({ "ignored_by_productivity", "ignored_by_stats" }) do
				if product[key] == 47.1 then
					product[key] = 20
				end
			end
			log("razi-protocol: kr-uranium-238-to-matter gives 20 matter, not 47.1")
		end
	end
end

return productivity_caps
