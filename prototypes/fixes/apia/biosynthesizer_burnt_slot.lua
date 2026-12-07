-- Apia 0.5.2's biosynthesizer (prototypes/entity/entities.lua:217-263) burns nutrients without a burnt-result slot.
-- Remove this repair when Apia fixes it.
local biosynthesizer_burnt_slot = {}

local ITEM_TYPES = {
	"item", "ammo", "armor", "capsule", "gun", "module", "tool", "repair-tool",
	"item-with-entity-data", "item-with-inventory", "item-with-label", "item-with-tags",
	"rail-planner", "spidertron-remote", "selection-tool", "blueprint", "blueprint-book",
	"copy-paste-tool", "deconstruction-item", "upgrade-item",
}

local BIOSYNTHESIZERS = {
	"biosynthesizer", "bioluminescent-biosynthesizer", "harene-infused-biosynthesizer",
}

local function add_categories(categories, set)
	if type(categories) == "string" then
		set[categories] = true
	elseif type(categories) == "table" then
		for _, category in ipairs(categories) do
			set[category] = true
		end
	end
end

local function burns_fuel_with_result(burner)
	local categories = {}
	add_categories(burner.fuel_category, categories)
	add_categories(burner.fuel_categories, categories)
	if not next(categories) then
		return false
	end

	for _, item_type in ipairs(ITEM_TYPES) do
		for _, item in pairs(data.raw[item_type] or {}) do
			if item.burnt_result then
				local fuel_categories = {}
				add_categories(item.fuel_category, fuel_categories)
				add_categories(item.fuel_categories, fuel_categories)
				for category in pairs(categories) do
					if fuel_categories[category] then
						return true
					end
				end
			end
		end
	end

	return false
end

function biosynthesizer_burnt_slot.data_final_fixes()
	if not (mods and mods.apia) then
		return
	end

	local machines = data.raw["assembling-machine"] or {}
	for _, name in ipairs(BIOSYNTHESIZERS) do
		local machine = machines[name]
		local burner = machine and machine.energy_source
		if burner and burner.type == "burner"
			and (burner.burnt_inventory_size == nil or burner.burnt_inventory_size == 0)
			and burns_fuel_with_result(burner) then
			burner.burnt_inventory_size = 1
			log("razi-protocol: " .. name .. " gets a burnt-result slot")
		end
	end
end

return biosynthesizer_burnt_slot
