local recycling_returns = {}

-- Recycling recipes that the recycler builds from a dearer alternative recipe return more than a quarter of the
-- recipe that is really used. Each is brought to a quarter of the cheapest recipe:
-- - glass-recycling: from Moshine's glass (4 sand -> 1), 50 % of the K2 recipe (16 sand -> 8 glass); 1 glass returns
--   half a sand;
-- - kr-glass-recycling: with AAI Industry, from its glass (4 sand -> 1 K2 glass,
--   aai-industry/prototypes/phase-1/recipe/recipe.lua:28-40), 50 % of the K2 recipe; 1 glass returns half a sand;
-- - kr-coke-recycling: carbon returned as a quarter of the cheapest coke recipe closes the loop at +300%; return wood;
--   Krastorio2/prototypes/recipes/smelting.lua:4-18;
-- - silicon-recycling: 2.5 silica and 0.25 coal make the silicon loop break even at +140%; reduce to 1.5 and 0.08;
--   Krastorio2/prototypes/recipes/smelting.lua:142-155;
-- - BZ Tin's tin plate and Secretas' gold plate recycling return ore instead of the quarter-plate return from vanilla
--   plate recipes (bztin/tin-recipe.lua:11-37; secretas/prototypes/recipe.lua:83-121). Lignumis changes gold-plate
--   to use 1 gold ore, so its recycler returns 0.25 gold ore instead; both source amounts are corrected below.
-- - explosives-recycling: Rabbasca's recipe (planet-rabbasca/prototypes/recipes.lua:249-262) returns 0.75 sulfur and
--   0.625 carbon per explosives; on closed
--   resource loops, return a quarter of the vanilla recipe's sulfur and coal instead.
local function results_of(name)
	local recipe = data.raw.recipe[name]
	return recipe and recipe.results or {}
end

local function set_fraction(name, item, total)
	for _, product in pairs(results_of(name)) do
		if product.name == item then
			product.amount = math.floor(total)
			product.extra_count_fraction = total - product.amount
			if product.extra_count_fraction == 0 then
				product.extra_count_fraction = nil
			end
			log("razi-protocol: " .. name .. " returns " .. total .. " " .. item)
		end
	end
end

local function total_of(name, item)
	for _, product in pairs(results_of(name)) do
		if product.name == item then
			return (product.amount or 0) + (product.extra_count_fraction or 0)
		end
	end
end

---@param name string
---@param old_item string
---@param new_item string
---@param source_total number
---@param returned_total number
local function replace_product(name, old_item, new_item, source_total, returned_total)
	if total_of(name, old_item) ~= source_total then
		return
	end
	for _, product in pairs(results_of(name)) do
		if product.name == old_item then
			product.name = new_item
			product.amount = math.floor(returned_total)
			product.extra_count_fraction = returned_total - product.amount
			if product.extra_count_fraction == 0 then
				product.extra_count_fraction = nil
			end
			log("razi-protocol: " .. name .. " returns " .. returned_total .. " " .. new_item)
			return
		end
	end
end

local function igrys_recycling_matches(recipe)
	if not recipe or type(recipe.ingredients) ~= "table" or #recipe.ingredients ~= 1 then
		return false
	end
	local ingredient = recipe.ingredients[1]
	if type(ingredient) ~= "table" or (ingredient.type or "item") ~= "item"
		or ingredient.name ~= "igrys-glass" or ingredient.amount ~= 1 or ingredient.amount_min ~= nil
		or ingredient.amount_max ~= nil or ingredient.probability ~= nil or ingredient.extra_count_fraction ~= nil then
		return false
	end

	local expected = {
		{ type = "item", name = "kr-glass", amount = 0, extra_count_fraction = 0.25 },
		{ type = "item", name = "stone", amount = 2, extra_count_fraction = 0.5 },
	}
	if type(recipe.results) ~= "table" or #recipe.results ~= #expected then
		return false
	end

	local used = {}
	for _, wanted in ipairs(expected) do
		local found
		for index, product in ipairs(recipe.results) do
			if not used[index] and (product.type or "item") == wanted.type and product.name == wanted.name
				and (product.amount or 0) == wanted.amount
				and (product.extra_count_fraction or 0) == wanted.extra_count_fraction
				and product.amount_min == nil and product.amount_max == nil and product.probability == nil
				and product.shared_probability == nil
				and (product.independent_probability == nil or product.independent_probability == 1) then
				found = index
				break
			end
		end
		if not found then
			return false
		end
		used[found] = true
	end

	return true
end

local function explosives_intercept_matches(recipe)
	if not recipe or type(recipe.ingredients) ~= "table" or #recipe.ingredients ~= 1
		or recipe.ingredients[1].name ~= "explosives" or (recipe.ingredients[1].type or "item") ~= "item"
		or recipe.ingredients[1].amount ~= 1 or type(recipe.results) ~= "table" or #recipe.results ~= 2 then
		return false
	end

	local expected = { sulfur = 0.75, carbon = 0.625 }
	local seen = {}
	for _, product in ipairs(recipe.results) do
		local amount = (product.amount or 0) + (product.extra_count_fraction or 0)
		if (product.type or "item") ~= "item" or expected[product.name] ~= amount or seen[product.name]
			or product.amount_min ~= nil or product.amount_max ~= nil or product.probability ~= nil
			or product.shared_probability ~= nil or product.independent_probability ~= nil then
			return false
		end
		seen[product.name] = true
	end

	return seen.sulfur and seen.carbon
end

local function quarter_explosives_returns(recipe)
	for _, product in ipairs(recipe.results) do
		local name = product.name
		if name == "carbon" then
			product.name = "coal"
			name = "coal"
		end
		if name == "sulfur" or name == "coal" then
			product.amount = 0
			product.extra_count_fraction = 0.125
		end
	end
	log("razi-protocol: explosives-recycling returns a quarter of the vanilla ingredients")
end

function recycling_returns.data_final_fixes()
	if total_of("glass-recycling", "kr-sand") == 1 then
		set_fraction("glass-recycling", "kr-sand", 0.5)
	end
	if total_of("kr-glass-recycling", "kr-sand") == 1 then
		set_fraction("kr-glass-recycling", "kr-sand", 0.5)
	end
	-- Krastorio2/prototypes/recipes/smelting.lua:4-18 makes coke; its recycler returns carbon where the loop needs wood.
	if total_of("kr-coke-recycling", "carbon") == 0.25 and total_of("kr-coke-recycling", "coal") == 0.25 then
		replace_product("kr-coke-recycling", "carbon", "wood", 0.25, 0.25)
	end
	if total_of("silicon-recycling", "silica") == 2.5 and total_of("silicon-recycling", "coal") == 0.25 then
		-- K2 silicon (prototypes/recipes/smelting.lua:142-155) needs 6 silica; 1.5 silica and 0.08 coal move break-even
		-- above the available +300% productivity.
		set_fraction("silicon-recycling", "silica", 1.5)
		set_fraction("silicon-recycling", "coal", 0.08)
	end
	if total_of("tin-plate-recycling", "tin-ore") == 0.25 then
		replace_product("tin-plate-recycling", "tin-ore", "tin-plate", 0.25, 0.25)
	end
	local gold_ore_return = total_of("gold-plate-recycling", "gold-ore")
	if gold_ore_return == 1 or gold_ore_return == 0.25 then
		replace_product("gold-plate-recycling", "gold-ore", "gold-plate", gold_ore_return, 0.25)
	end
	-- Arig adds a cheaper Magic Glass recipe (planetaris-arig/compat/igrys.lua:7-21), so the recycler returns its
	-- ingredients instead of Igrys' own 300-stone recipe (Igrys/Scripts/Items/Glass.lua:13-27).
	local igrys = data.raw.recipe["igrys-glass-recycling"]
	if igrys_recycling_matches(igrys) then
		igrys.results = { { type = "item", name = "stone", amount = 1, extra_count_fraction = 0.25 } }
		log("razi-protocol: igrys-glass-recycling returns 1.25 stone")
	end
	local explosives = data.raw.recipe["explosives-recycling"]
	if explosives_intercept_matches(explosives) then
		quarter_explosives_returns(explosives)
	end
	-- the burner inserter crusher gives a part back at 100 %: the inserter plus 1 plate buys 1.75 parts with the base
	-- productivity of the bioassembler
	local crush = data.raw.recipe["kr-crush-burner-inserter"]
	for _, product in pairs(crush and crush.results or {}) do
		if product.name == "kr-inserter-parts" and product.amount == 1 and not product.extra_count_fraction then
			product.amount = 0
			product.extra_count_fraction = 0.5
			log("razi-protocol: kr-crush-burner-inserter returns half a part")
		end
	end
end

return recycling_returns
