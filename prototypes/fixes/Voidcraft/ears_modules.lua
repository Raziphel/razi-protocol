-- planet-rabbasca creates E.A.R.S. machine copies before Voidcraft removes rune categories from machines
-- outside its accepted list. These six originals intentionally accept runes, so their copies must match.
local ears_modules = {}

local MACHINES = {
	"s6x-voidworks",
	"s6x-voidworks-adv",
	"s6x-voidworks-top",
	"s6x-scriptorium",
	"s6x-prismixer",
	"s6x-prismelter",
}

local function same_categories(first, second)
	if type(first) ~= "table" or type(second) ~= "table" or #first ~= #second then
		return false
	end
	local counts = {}
	for _, category in ipairs(first) do
		counts[category] = (counts[category] or 0) + 1
	end
	for _, category in ipairs(second) do
		if not counts[category] then
			return false
		end
		counts[category] = counts[category] - 1
	end
	return true
end

function ears_modules.data_final_fixes()
	local machines = data and data.raw and data.raw["assembling-machine"] or {}
	for _, name in ipairs(MACHINES) do
		local original = machines[name]
		local variant = machines["harene-infused-" .. name]
		if original and variant and type(original.allowed_module_categories) == "table"
			and type(variant.allowed_module_categories) == "table"
			and not same_categories(original.allowed_module_categories, variant.allowed_module_categories) then
			local categories = {}
			for index, category in ipairs(original.allowed_module_categories) do
				categories[index] = category
			end
			variant.allowed_module_categories = categories
			log("razi-protocol: " .. variant.name .. " takes the module categories of " .. original.name)
		end
	end
end

return ears_modules
