package.path = "./?.lua;./?/init.lua;" .. package.path

---@param value any
---@return any
local function copy(value)
	if type(value) ~= "table" then
		return value
	end
	local result = {}
	for key, entry in pairs(value) do
		result[copy(key)] = copy(entry)
	end
	return result
end

---@param condition boolean
---@param message string
local function check(condition, message)
	if not condition then
		error(message, 2)
	end
end

---@param left any
---@param right any
---@return boolean
local function equal(left, right)
	if type(left) ~= type(right) then
		return false
	end
	if type(left) ~= "table" then
		return left == right
	end
	for key, value in pairs(left) do
		if not equal(value, right[key]) then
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

---@param values string[]
---@return string[]
local function sorted(values)
	local result = {}
	for _, value in ipairs(values) do
		result[#result + 1] = value
	end
	table.sort(result)
	return result
end

---@param recipe table
---@param marker string
---@return boolean
local function has_mark(recipe, marker)
	for _, layer in ipairs(recipe.icons or {}) do
		if layer.icon == marker then
			return true
		end
	end
	return false
end

---@param recipes table<string, table>
---@param marker string
---@return string[]
local function marked_names(recipes, marker)
	local names = {}
	for name, recipe in pairs(recipes) do
		if has_mark(recipe, marker) then
			names[#names + 1] = name
		end
	end
	return sorted(names)
end

---@param fixture table
---@param recipe_name string
---@param product_name string
---@param probability_field string
---@return boolean
local function fixture_has_probability_output(fixture, recipe_name, product_name, probability_field)
	local recipe = fixture.recipe[recipe_name]
	if not recipe then
		return false
	end
	for _, output in ipairs(recipe.results or {}) do
		if output.name == product_name and output[probability_field] ~= nil then
			return true
		end
	end
	return false
end

---@param recipe table
---@param product_name string
---@param expected_min number
---@param expected_max number
---@return boolean
local function has_shared_probability(recipe, product_name, expected_min, expected_max)
	for _, output in ipairs(recipe.results or {}) do
		local probability = output.shared_probability
		if output.name == product_name and type(probability) == "table"
			and probability.min == expected_min and probability.max == expected_max then
			return true
		end
	end
	return false
end

local expected_foliax = {
	"aai-foliax-loader",
	"foliax-aluminum-bar-plate",
	"foliax-artillery-shell",
	"foliax-artillery-turret",
	"foliax-asteroid-collector",
	"foliax-atomic-bomb",
	"foliax-biomass",
	"foliax-combat-shotgun",
	"foliax-crusher",
	"foliax-efficiency-module-3",
	"foliax-explosive-rocket",
	"foliax-firearm-magazine",
	"foliax-flamethrower",
	"foliax-flamethrower-ammo",
	"foliax-flamethrower-turret",
	"foliax-glass",
	"foliax-gun-turret",
	"foliax-holmium-powder",
	"foliax-kr-energy-storage",
	"foliax-kr-explosive-turret-rocket",
	"foliax-kr-heavy-rocket",
	"foliax-kr-heavy-rocket-launcher",
	"foliax-kr-impulse-rifle",
	"foliax-kr-impulse-rifle-ammo",
	"foliax-kr-laser-artillery-turret",
	"foliax-kr-nuclear-artillery-shell",
	"foliax-kr-nuclear-turret-rocket",
	"foliax-kr-rocket-turret",
	"foliax-land-mine",
	"foliax-landing-pad-unloading-bay",
	"foliax-laser-turret",
	"foliax-lead-bar-plate",
	"foliax-lead-expansion-bolt",
	"foliax-mineral-water",
	"foliax-molten-lead",
	"foliax-piercing-rounds-magazine",
	"foliax-piercing-shotgun-shell",
	"foliax-productivity-module-3",
	"foliax-promethium-science-pack",
	"foliax-pyrite-bar-plate",
	"foliax-quality-module-3",
	"foliax-rocket",
	"foliax-rocket-launcher",
	"foliax-shotgun",
	"foliax-shotgun-shell",
	"foliax-silicon",
	"foliax-solder",
	"foliax-space-science-pack",
	"foliax-speed-module-3",
	"foliax-submachine-gun",
	"foliax-tin-bar-plate",
	"foliax-uranium-rounds-magazine",
	"foliax-zinc-bar-plate",
}

local expected_obsidiax = {
	"obsidiax-concrete",
	"obsidiax-heat-exchanger",
	"obsidiax-heat-pipe",
	"obsidiax-mineral-water",
	"sulfur-bacteria-advanced",
	"sulfur-bacteria-basic",
	"sulfur-bacteria-mid",
}

local foliax_marker = "__razi-protocol__/graphics/icons/distinct/foliax-mark.png"
local obsidiax_marker = "__razi-protocol__/graphics/icons/distinct/obsidiax-mark.png"
local fixture = require("tests.lua.fixtures.author_marks_recipes")
local raw = copy(fixture)
local logs = {}

local explicit_candidates = {
	["aai-foliax-loader"] = true,
	["sulfur-bacteria-basic"] = true,
	["sulfur-bacteria-mid"] = true,
	["sulfur-bacteria-advanced"] = true,
}
local fixture_candidate_count = 0
for name in pairs(fixture.recipe) do
	if name:sub(1, 7) == "foliax-" or name:sub(1, 9) == "obsidiax-" or explicit_candidates[name] then
		fixture_candidate_count = fixture_candidate_count + 1
	end
end
check(fixture_candidate_count == 515, "the p2-dev fixture includes all 515 Foliax/Obsidiax candidates")

---@param message string
local function capture_log(message)
	logs[#logs + 1] = message
end

rawset(_G, "log", capture_log)
rawset(_G, "data", {raw = raw})

local author_marks = require("prototypes.ui.distinct_icons.author_marks")
local foliax_changed, obsidiax_changed = author_marks.data_final_fixes()
local actual_foliax = marked_names(raw.recipe, foliax_marker)
local actual_obsidiax = marked_names(raw.recipe, obsidiax_marker)

check(foliax_changed == 53 and obsidiax_changed == 7, "author-mark pass returned unexpected counts")
check(equal(actual_foliax, expected_foliax), "F marked list differs from the p2-dev expected list")
check(equal(actual_obsidiax, expected_obsidiax), "O marked list differs from rules-expected.json")

local rubber = assert(raw.recipe["foliax-rubber"], "foliax-rubber exists in the fixture")
check(not has_mark(rubber, foliax_marker), "foliax-rubber must not receive F without a guaranteed alternate recipe")
check(rubber.icon == nil and rubber.icons == nil, "foliax-rubber icon remains unchanged")

local mineral_water = assert(raw.recipe["foliax-mineral-water"], "foliax-mineral-water exists in the fixture")
check(has_mark(mineral_water, foliax_marker), "foliax-mineral-water receives F")
check(mineral_water.icons[1].icon == "__Krastorio2Assets__/icons/fluids/mineral-water.png",
	"foliax-mineral-water resolves its matching fluid among three results")

local queue_owned = assert(raw.recipe["obsidiax-steam-waste"], "queue-owned obsidiax-steam-waste exists")
check(not has_mark(queue_owned, obsidiax_marker), "queue-owned obsidiax-steam-waste is not changed by O pass")

check(fixture_has_probability_output(fixture, "scrap-recycling-basic", "rubber", "independent_probability"),
	"scrap-recycling-basic independent-probability trap is present")
check(fixture_has_probability_output(fixture, "usnr_aperture_control_obsidiax-foundry", "obsidiax-foundry",
	"independent_probability"), "USNR aperture-control trap is present")
local entropic_creation = fixture.recipe["s6x-entropic-creation"]
check(entropic_creation ~= nil, "s6x-entropic-creation is present in the p2-dev fixture")
check(has_shared_probability(entropic_creation, "kr-glass", 0.95, 1),
	"shared_probability min/max trap is preserved in the p2-dev fixture")

local synthetic_raw = {
	item = {
		["author-mark-shared-product"] = {icon = "shared-product.png", icon_size = 64},
	},
	recipe = {
		["foliax-shared-probability-target"] = {
			icon = "shared-product.png",
			icon_size = 64,
			results = {{type = "item", name = "author-mark-shared-product"}},
		},
		["alternate-shared-probability"] = {
			results = {{type = "item", name = "author-mark-shared-product",
				shared_probability = {min = 0.95, max = 1}}},
		},
	},
}
rawset(_G, "data", {raw = synthetic_raw})
local synthetic_foliax, synthetic_obsidiax = author_marks.data_final_fixes()
check(synthetic_foliax == 0 and synthetic_obsidiax == 0,
	"shared_probability lower bound below one is not a guaranteed producer")
check(not has_mark(synthetic_raw.recipe["foliax-shared-probability-target"], foliax_marker),
	"shared-probability-only target remains unchanged")

print("ok: author marks F 53, O 7; rubber, queue ownership, multi-output product, and probability traps")
