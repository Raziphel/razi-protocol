local enhanced_recipes = {}

-- Igrys copies every science recipe for its Science enhancer machine (Igrys/data-final-fixes.lua:2,
-- Scripts/Recipes/EnhancedSciencePacks.lua:12-53). The copies are made before the Krastorio 2 compatibility mods and Razi
-- finish the originals, so some copies keep an old price: the electrochemical one asked for its own pack
-- (corrundum-krastorio-compatibility-plus/compat/compat-null-k2so.lua:19-39), the galvanization one made five packs
-- from the materials of one (paracelsin-krastorio-compatibility-plus/compat/compat-null-k2so.lua:7-17).
-- Each copy that differs gets what Igrys would take from the finished recipe: the same amounts, time and limits plus
-- 2 magic fluid. The machine keeps its own bonus (+150% productivity, speed 5), which is the point of the copy. The name,
-- the icon, the category and the visibility of the copy stay. Hidden copies are not repaired: promethium_research_data.lua
-- hides those whose original makes research data now.
local CATEGORY = "igrys-enriched-science-pack"
local MAGIC_FLUID = "igrys-magic-fluid"
local MAGIC_AMOUNT = 2

local FIELDS = {
	"ingredients", "results", "main_product", "energy_required", "allow_productivity", "maximum_productivity",
	"allow_quality", "allowed_module_categories", "emissions_multiplier", "surface_conditions", "allow_decomposition",
	"custom_tooltip_fields",
}

local function copy(value)
	if type(value) ~= "table" then
		return value
	end
	local result = {}
	for key, item in pairs(value) do
		result[key] = copy(item)
	end
	return result
end

-- An empty list means the same as no list.
local function same(left, right)
	if type(left) == "table" and next(left) == nil then
		left = nil
	end
	if type(right) == "table" and next(right) == nil then
		right = nil
	end
	if type(left) ~= "table" or type(right) ~= "table" then
		return left == right
	end
	for key, item in pairs(left) do
		if not same(item, right[key]) then
			return false
		end
	end
	for key in pairs(right) do
		if left[key] == nil then
			return false
		end
	end
	return true
end

local function original_name(name, recipe)
	for _, category in pairs(recipe.categories or {}) do
		if category == CATEGORY then
			return name:match("^igrys%-(.+)%-enhanced$")
		end
	end
	return nil
end

-- Muluna spreads the only fluid of a recipe over every input of a machine (planet-muluna/prototypes/final-fixes/data-cells.lua:148-162).
-- The copy has one fluid more, so its fluids take one input each.
local function fluid_entries(entries)
	local result = copy(entries)
	for _, entry in ipairs(result) do
		if entry.type == "fluid" and entry.optional_fluidbox_indexes then
			entry.optional_fluidbox_indexes = nil
			entry.fluidbox_index = nil
		end
	end
	return result
end

-- The number of fluid boxes a machine needs for the entries, and the highest box they name.
local function boxes_needed(entries)
	local count, highest = 0, 0
	for _, entry in ipairs(entries) do
		if entry.type == "fluid" then
			count = count + 1
			highest = math.max(highest, entry.fluidbox_index or 0)
		end
	end
	return math.max(count, highest), highest
end

local function machine_boxes()
	local machines = {}
	for _, prototype_type in ipairs({ "assembling-machine", "furnace" }) do
		for _, machine in pairs(data.raw[prototype_type] or {}) do
			for _, category in pairs(machine.crafting_categories or {}) do
				if category == CATEGORY then
					local boxes = { input = 0, output = 0 }
					for _, box in pairs(machine.fluid_boxes or {}) do
						if type(box) == "table" and boxes[box.production_type] then
							boxes[box.production_type] = boxes[box.production_type] + 1
						end
					end
					machines[#machines + 1] = boxes
					break
				end
			end
		end
	end
	return machines
end

local function fits(machines, inputs, outputs)
	for _, boxes in ipairs(machines) do
		if inputs <= boxes.input and outputs <= boxes.output then
			return true
		end
	end
	return false
end

local function share_product(left, right)
	local names = {}
	for _, product in ipairs(left) do
		names[product.name] = true
	end
	for _, product in ipairs(right) do
		if names[product.name] then
			return true
		end
	end
	return false
end

-- The fields of the copy as Igrys would make it from the finished recipe.
local function expected_fields(original)
	local fields = {}
	for _, field in ipairs(FIELDS) do
		fields[field] = copy(original[field])
	end
	fields.ingredients = fluid_entries(original.ingredients)
	fields.results = fluid_entries(original.results)
	local _, highest = boxes_needed(fields.ingredients)
	table.insert(fields.ingredients, {
		type = "fluid", name = MAGIC_FLUID, amount = MAGIC_AMOUNT,
		fluidbox_index = highest > 0 and highest + 1 or nil,
	})
	return fields
end

local function update(name, recipe, original, machines)
	local fields = expected_fields(original)
	local changed = {}
	for _, field in ipairs(FIELDS) do
		if not same(recipe[field], fields[field]) then
			changed[#changed + 1] = field
		end
	end
	if #changed == 0 then
		return
	end
	if not fits(machines, (boxes_needed(fields.ingredients)), (boxes_needed(fields.results))) then
		log("razi-protocol: " .. name .. " stays as Igrys made it, no machine has enough fluid inputs for " .. original.name)
		return
	end
	for _, field in ipairs(changed) do
		recipe[field] = fields[field]
	end
	-- A recipe with several products and no main one needs an icon of its own.
	if not (recipe.icon or recipe.icons) and #recipe.results ~= 1 and (recipe.main_product or "") == "" then
		recipe.icon, recipe.icons, recipe.icon_size = original.icon, copy(original.icons), original.icon_size
	end
	log("razi-protocol: " .. name .. " follows " .. original.name .. ": " .. table.concat(changed, ", "))
end

function enhanced_recipes.data_final_fixes()
	local recipes = data.raw.recipe or {}
	if not (data.raw.fluid and data.raw.fluid[MAGIC_FLUID]) then
		return
	end
	local machines = machine_boxes()
	local names = {}
	for name, recipe in pairs(recipes) do
		if original_name(name, recipe) then
			names[#names + 1] = name
		end
	end
	table.sort(names)
	for _, name in ipairs(names) do
		local recipe = recipes[name]
		local original = recipes[original_name(name, recipe)]
		if original and not recipe.hidden and not original.hidden
			and #(original.ingredients or {}) > 0 and share_product(original.results or {}, recipe.results or {}) then
			update(name, recipe, original, machines)
		end
	end
end

return enhanced_recipes
