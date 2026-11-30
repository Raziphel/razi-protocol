-- planet-ferrum/data-final-fixes.lua:95-97 replaces the fabricator's allowed categories with every module category.
-- This fix removes AI and foreign categories from the fabricator, leaving categories intended for Ferrum modules.
local fabricator_modules = {}

local FABRICATOR = "ferrum-fabricator"
local CATEGORY_MARKERS = {
	["ai-speed"] = true,
	["kr-ai-core"] = true,
}
local ALLOWED_CATEGORIES = {
	"speed",
	"productivity",
	"efficiency",
	"quality",
	"ferrum-fabricator-dock",
}

function fabricator_modules.data_final_fixes()
	local raw = data and data.raw or {}
	local fabricator = raw["assembling-machine"] and raw["assembling-machine"][FABRICATOR]
	local module_categories = raw["module-category"]
	local current = fabricator and fabricator.allowed_module_categories
	if not (fabricator and type(current) == "table" and type(module_categories) == "table") then
		return
	end

	local has_ferrum_written_list = false
	for _, category in ipairs(current) do
		if CATEGORY_MARKERS[category] then
			has_ferrum_written_list = true
			break
		end
	end
	if not has_ferrum_written_list then
		return
	end

	local allowed = {}
	local seen = {}
	for _, category in ipairs(ALLOWED_CATEGORIES) do
		if module_categories[category] and not seen[category] then
			allowed[#allowed + 1] = category
			seen[category] = true
		end
	end

	fabricator.allowed_module_categories = allowed
	log("razi-protocol: ferrum-fabricator accepts only base and dock modules")
end

return fabricator_modules
