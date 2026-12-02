-- The pack puts some 40 inserters of a dozen mods into the one subgroup "inserter" of Logistics, ordered so that burner,
-- heat, lubricant and long arms alternate. Rows by power source and reach make the menu readable; nothing is hidden and
-- no recipe changes, so saves, blueprints and progression stay as they are.
-- Smart Inserters cannot replace the long arms here: razi pins si-range-adder = "inserter", which keeps each inserter
-- at its own reach (prototypes/compatibility/common/pinned_foreign_settings.lua).
local inserter_rows = {}

local SOURCE = "inserter"

-- Burner and steam arms stay in the source subgroup, the first row; every other row follows it in this order.
local ROWS = {
	{ name = "razi-inserters-electric", suffix = "-a" },
	{ name = "razi-inserters-long", suffix = "-b" },
	{ name = "razi-inserters-heat", suffix = "-c" },
	{ name = "razi-inserters-fluid", suffix = "-d" },
}

local ITEM_TYPES = { "item", "item-with-entity-data" }

---@param position any {x, y} or {x = , y = }
---@return number
local function distance(position)
	if type(position) ~= "table" then
		return 0
	end
	local x = tonumber(position.x or position[1]) or 0
	local y = tonumber(position.y or position[2]) or 0
	return math.max(math.abs(x), math.abs(y))
end

---@param inserter table
---@return number tiles the arm reaches past its own edge
function inserter_rows.reach(inserter)
	local box = inserter.collision_box
	local extent = 0.0
	if type(box) == "table" then
		extent = math.max(distance(box[1]), distance(box[2]))
	end
	-- half of the footprint in whole tiles: 0.5 for a 1x1 arm, 1 for a 2x2 one
	local half = math.max(0.5, math.ceil(extent * 2 - 1e-6) / 2)
	local far = math.max(distance(inserter.pickup_position), distance(inserter.insert_position))
	return math.ceil(far - half - 1e-6)
end

---@param inserter table
---@return string|nil the row subgroup, nil for the source row
function inserter_rows.row_of(inserter)
	local source = inserter.energy_source or {}
	if source.type == "burner" then
		return nil
	end
	if source.type == "fluid" then
		local filter = source.fluid_box and source.fluid_box.filter
		if filter == "steam" then
			return nil
		end
		return "razi-inserters-fluid"
	end
	if source.type == "heat" then
		return "razi-inserters-heat"
	end
	if inserter_rows.reach(inserter) >= 2 then
		return "razi-inserters-long"
	end
	return "razi-inserters-electric"
end

---@param recipe table
---@return string[] the item names a recipe in the source subgroup belongs to
local function recipe_items(recipe)
	local names = {}
	if type(recipe.main_product) == "string" then
		names[#names + 1] = recipe.main_product
	end
	local results = recipe.results
	if type(results) == "table" and type(results[1]) == "table" and results[1].name then
		names[#names + 1] = results[1].name
	end
	-- recycling and macerating take the inserter and return its parts
	local ingredients = recipe.ingredients
	if type(ingredients) == "table" and #ingredients == 1 and type(ingredients[1]) == "table" then
		names[#names + 1] = ingredients[1].name
	end
	return names
end

function inserter_rows.data_final_fixes()
	local subgroups = data.raw["item-subgroup"] or {}
	local source = subgroups[SOURCE]
	local inserters = data.raw.inserter or {}
	if not source then
		return
	end

	local moved = {}
	local counts = {}
	for _, item_type in ipairs(ITEM_TYPES) do
		for name, item in pairs(data.raw[item_type] or {}) do
			local inserter = item.subgroup == SOURCE and item.place_result and inserters[item.place_result]
			local row = inserter and inserter_rows.row_of(inserter)
			if row then
				item.subgroup = row
				moved[name] = row
				counts[row] = (counts[row] or 0) + 1
			end
		end
	end
	if not next(moved) then
		return
	end

	for _, row in ipairs(ROWS) do
		if counts[row.name] and not subgroups[row.name] then
			data:extend({ {
				type = "item-subgroup",
				name = row.name,
				group = source.group,
				order = (source.order or "") .. row.suffix,
			} })
		end
	end

	-- A recipe with its own subgroup = "inserter" stays behind unless it moves with its item.
	for _, recipe in pairs(data.raw.recipe or {}) do
		if recipe.subgroup == SOURCE then
			for _, name in ipairs(recipe_items(recipe)) do
				if moved[name] then
					recipe.subgroup = moved[name]
					break
				end
			end
		end
	end

	for _, row in ipairs(ROWS) do
		if counts[row.name] then
			log("razi-protocol: " .. counts[row.name] .. " inserters move from subgroup " .. SOURCE .. " to " .. row.name)
		end
	end
end

return inserter_rows
