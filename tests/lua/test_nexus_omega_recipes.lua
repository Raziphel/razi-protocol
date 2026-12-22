package.path = "./?.lua;./?/init.lua;" .. package.path

---@param ok boolean
---@param message string
local function check(ok, message)
	if not ok then error(message, 2) end
end

---@param values table|nil
---@param wanted string
local function contains(values, wanted)
	for _, value in pairs(values or {}) do
		if value == wanted then return true end
	end
	return false
end

---@param values table
---@return table
local function copy(values)
	local result = {}
	for index, value in ipairs(values) do result[index] = value end
	return result
end

---@param actual table
---@param expected table
---@return boolean
local function same_list(actual, expected)
	if #actual ~= #expected then return false end
	for index, value in ipairs(expected) do
		if actual[index] ~= value then return false end
	end
	return true
end

---@param dynamic boolean
---@param recipes table<string, table<string, any>>
---@param recipe_defaults table|nil
---@return {defaults:table<string, any>, calls:fun():integer}
local function install(dynamic, recipes, recipe_defaults)
	local calls = 0
	---@type table<string, any>
	local defaults
	defaults = {
		default_categories = {"speed", "quality", "productivity", "omega"},
		recipe_default_categories = recipe_defaults,
		restricted_categories = {},
		processed_prototypes = {recipe = {}},
		excluded_prototypes = {recipe = {}},
		process_recipe_prototypes = function()
			calls = calls + 1
			local selected = defaults.recipe_default_categories
			if not selected then return end
			local mask = {}
			for _, category in ipairs(selected) do mask[category] = true end
			if dynamic then
				local non_default = {}
				for _, category in ipairs(defaults.restricted_categories) do non_default[category] = true end
				for _, recipe in pairs(data.raw.recipe) do
					for _, category in ipairs(recipe.allowed_module_categories or {}) do
						if not mask[category] then non_default[category] = true end
					end
				end
				for category in pairs(data.raw["module-category"]) do
					if not mask[category] and not non_default[category] then
						selected[#selected + 1] = category
						mask[category] = true
					end
				end
			end
			defaults.default_module_category_mask = {recipe = mask}
			for name, recipe in pairs(data.raw.recipe) do
				if not recipe.allowed_module_categories then
					recipe.allowed_module_categories = copy(selected)
				elseif dynamic and not defaults.processed_prototypes.recipe[name]
					and not defaults.excluded_prototypes.recipe[name] then
					local all_default = true
					for _, category in ipairs(recipe.allowed_module_categories) do
						if not mask[category] then all_default = false end
					end
					if all_default then recipe.allowed_module_categories = copy(selected) end
				end
				defaults.processed_prototypes.recipe[name] = true
			end
		end,
	}
	rawset(_G, "mods", {Nexus = "1.4.1", ["module-category-defaults"] = "2.3.0"})
	rawset(_G, "settings", {startup = {["module-category-defaults-dynamic"] = {value = dynamic}}})
	rawset(_G, "data", {raw = {
		["module-category"] = {omega = {name = "omega"}, speed = {name = "speed"}, quality = {name = "quality"},
			productivity = {name = "productivity"}},
		recipe = recipes,
	}})
	rawset(_G, "log", function() end)
	rawset(_G, "ModuleCategoryDefaults", defaults)
	package.loaded["prototypes.compatibility.Nexus.omega_recipes"] = nil
	require("prototypes.compatibility.Nexus.omega_recipes").data_updates()
	return {defaults = defaults, calls = function() return calls end}
end

local dynamic_recipes = {
	ordinary = {},
	authored = {allowed_module_categories = {"speed", "quality", "omega"}},
	speed_only = {allowed_module_categories = {"speed"}},
	custom_omega = {allowed_module_categories = {"speed", "omega", "special"}},
	excluded = {allowed_module_categories = {"speed", "omega"}},
	processed = {allowed_module_categories = {"speed", "omega"}},
	copy = {allowed_module_categories = {"speed", "quality", "omega"}},
	omega_only = {allowed_module_categories = {"omega"}},
}
local dynamic = install(true, dynamic_recipes, nil)
local defaults = dynamic.defaults
defaults.recipe_default_categories = {"speed", "quality", "productivity", "omega"}
defaults.excluded_prototypes.recipe.excluded = true
defaults.processed_prototypes.recipe.processed = true
local custom_omega_before = copy(dynamic_recipes.custom_omega.allowed_module_categories)
local excluded_before = copy(dynamic_recipes.excluded.allowed_module_categories)
local processed_before = copy(dynamic_recipes.processed.allowed_module_categories)
defaults.process_recipe_prototypes()
check(dynamic.calls() == 1, "the original recipe processor runs when recipe defaults appear")
check(contains(defaults.default_categories, "omega"), "machine defaults retain omega")
check(not contains(defaults.recipe_default_categories, "omega"), "recipe defaults exclude omega")
local expected_with_omega = {"speed", "quality", "productivity", "omega"}
check(same_list(dynamic_recipes.authored.allowed_module_categories, expected_with_omega),
	"authored omega recipes receive every recipe default category and omega")
check(same_list(dynamic_recipes.copy.allowed_module_categories, expected_with_omega),
	"recipe copies receive every recipe default category and omega")
check(same_list(dynamic_recipes.speed_only.allowed_module_categories, {"speed", "quality", "productivity"}),
	"speed-only recipes widen to the recipe defaults without omega")
check(same_list(dynamic_recipes.custom_omega.allowed_module_categories, custom_omega_before),
	"recipes with a custom category remain unchanged")
check(same_list(dynamic_recipes.excluded.allowed_module_categories, excluded_before),
	"excluded recipes remain unchanged")
check(same_list(dynamic_recipes.processed.allowed_module_categories, processed_before),
	"previously processed recipes remain unchanged")
check(same_list(dynamic_recipes.omega_only.allowed_module_categories, {"omega"}),
	"omega-only recipes remain unchanged")
defaults.process_recipe_prototypes()
check(dynamic.calls() == 2, "the wrapped processor remains callable on a later pass")
local omega_count = 0
for _, category in ipairs(defaults.restricted_categories) do
	if category == "omega" then omega_count = omega_count + 1 end
end
check(omega_count == 1, "the omega restriction is not duplicated")

local no_authored_omega = {ordinary = {}}
local no_omega_state = install(true, no_authored_omega, nil)
no_omega_state.defaults.recipe_default_categories = {"speed", "quality", "omega"}
no_omega_state.defaults.process_recipe_prototypes()
check(not contains(no_authored_omega.ordinary.allowed_module_categories, "omega"),
	"omega is not inferred as a recipe default when no recipe authors it")

local static_recipe = {allowed_module_categories = {"speed", "quality", "omega"}}
local static_defaults = install(false, {authored = static_recipe}, {"speed", "quality", "omega"}).defaults
static_defaults.process_recipe_prototypes()
check(#static_recipe.allowed_module_categories == 3 and contains(static_recipe.allowed_module_categories, "omega"),
	"authored omega lists stay unchanged without dynamic mode")

local unavailable = install(true, {authored = {allowed_module_categories = {"speed", "omega"}}}, nil).defaults
rawset(_G, "mods", {})
package.loaded["prototypes.compatibility.Nexus.omega_recipes"] = nil
require("prototypes.compatibility.Nexus.omega_recipes").data_updates()
check(unavailable.process_recipe_prototypes ~= nil, "missing optional mods do not prevent data updates")

print("Nexus omega recipes: dynamic and static module-category rules passed")
