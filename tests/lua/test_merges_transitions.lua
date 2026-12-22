---@diagnostic disable: missing-fields, need-check-nil, inject-field, undefined-field, assign-type-mismatch
-- Runtime item merges provide visible one-to-one recipes for old save contents.
package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(ok, message)
	if not ok then
		error(message, 2)
	end
end

local logs = {}
rawset(_G, "log", function(line)
	logs[#logs + 1] = line
end)

local transitions = require("prototypes.compatibility.common.merges.transitions")

local added = {}
local function extend(_, prototypes)
	for _, prototype in ipairs(prototypes) do
		data.raw[prototype.type] = data.raw[prototype.type] or {}
		data.raw[prototype.type][prototype.name] = prototype
		added[#added + 1] = prototype
	end
end

local target_with_icon = {
	name = "crushed-coal", icon = "__crushing-industry__/graphics/icons/crushed-coal.png", icon_size = 64,
	subgroup = "raw-material", order = "b[coal]",
}
local target_with_icons = {
	name = "ei-crushed-coal", icons = {
		{icon = "__exotic-space-industries-razi__/graphics/icons/crushed-coal.png", icon_size = 64},
		{icon = "__base__/graphics/icons/signal/signal-1.png", icon_size = 64, scale = 0.5},
	},
	subgroup = "intermediate-product", order = "c[coal]",
}
local source_with_icon = {
	name = "fi_crushed_coal", icon = "__248k-Redux__/graphics/icons/crushed-coal.png", icon_size = 64,
}
local target_with_large_icon = {
	name = "large-icon-target", icons = {
		{icon = "large-target.png", icon_size = 256, scale = 0.25},
		{icon = "large-target-overlay.png", icon_size = 128, scale = 0.5, shift = {8, -4}},
	},
}
local source_for_large_icon = {
	name = "large-icon-source", icon = "large-source.png", icon_size = 64,
}
rawset(_G, "data", {
	raw = {item = {
		[target_with_icon.name] = target_with_icon,
		[target_with_icons.name] = target_with_icons,
		[source_with_icon.name] = source_with_icon,
		[target_with_large_icon.name] = target_with_large_icon,
		[source_for_large_icon.name] = source_for_large_icon,
	}, recipe = {}},
	extend = extend,
})

transitions.data_final_fixes({
	{kind = "items", from = "ei-crushed-coal", to = "crushed-coal", runtime = true},
	{kind = "items", from = "fi_crushed_coal", to = "ei-crushed-coal", runtime = true},
	{kind = "items", from = "large-icon-source", to = "large-icon-target", runtime = true},
})

local function recipe(name)
	return data.raw.recipe[name]
end

local ei_recipe = recipe("razi-convert-ei-crushed-coal")
local fi_recipe = recipe("razi-convert-fi-crushed-coal")
local large_icon_recipe = recipe("razi-convert-large-icon-source")
check(ei_recipe and fi_recipe and large_icon_recipe and #added == 3,
	"each active runtime item pair should add one transition recipe")

local function check_fields(prototype, from, to, subgroup, order)
	check(prototype.type == "recipe", "transition recipe should have type recipe")
	check(#prototype.ingredients == 1 and prototype.ingredients[1].type == "item"
		and prototype.ingredients[1].name == from and prototype.ingredients[1].amount == 1,
		prototype.name .. " should take one old item")
	check(#prototype.results == 1 and prototype.results[1].type == "item"
		and prototype.results[1].name == to and prototype.results[1].amount == 1,
		prototype.name .. " should return one current item")
	check(prototype.main_product == to, prototype.name .. " should use the current item as its main product")
	check(type(prototype.categories) == "table" and #prototype.categories == 1
		and prototype.categories[1] == "crafting" and prototype.category == nil
		and prototype.energy_required == 0.5 and prototype.enabled == true,
		prototype.name .. " should be hand-craftable in half a second")
	check(prototype.allow_productivity == false and prototype.maximum_productivity == 0
		and prototype.allow_quality == false and prototype.auto_recycle == false
		and prototype.allow_as_intermediate == false and prototype.unlock_results == false,
		prototype.name .. " should disable productivity, quality, recycling, intermediate use, and result unlocks")
	check(prototype.hide_from_player_crafting == true, prototype.name .. " should stay out of player crafting")
	check(prototype.subgroup == subgroup and prototype.order == order,
		prototype.name .. " should follow its target item's subgroup and order")
	check(prototype.localised_name[1] == "recipe-name." .. prototype.name
		and prototype.localised_description[1] == "recipe-description.razi-convert-shared-item",
		prototype.name .. " should use its localized recipe name and shared description")
end

check_fields(ei_recipe, "ei-crushed-coal", "crushed-coal", "raw-material", "b[coal]-z[razi-convert]")
check_fields(fi_recipe, "fi_crushed_coal", "ei-crushed-coal", "intermediate-product",
	"c[coal]-z[razi-convert]")
check_fields(large_icon_recipe, "large-icon-source", "large-icon-target", nil, "-z[razi-convert]")
check(ei_recipe.icons and #ei_recipe.icons == 3
	and ei_recipe.icons[1].icon == target_with_icons.icons[1].icon
	and ei_recipe.icons[2].icon == target_with_icons.icons[2].icon
	and ei_recipe.icons[3].icon == target_with_icon.icon,
	"a conversion icon should place every old-item layer before every target-item layer")
check(fi_recipe.icons and #fi_recipe.icons == 3 and fi_recipe.icons[1].icon == source_with_icon.icon
	and fi_recipe.icons[2].icon == target_with_icons.icons[1].icon
	and fi_recipe.icons[3].icon == target_with_icons.icons[2].icon,
	"a conversion icon should preserve both composite item layers")
---@param layer data.IconData
---@param scale number
---@param shift number[]
---@return boolean
local function has_layout(layer, scale, shift)
	return math.abs(layer.scale - scale) < 1e-9 and layer.shift[1] == shift[1] and layer.shift[2] == shift[2]
end
check(has_layout(ei_recipe.icons[1], 0.28125, {-6, -6})
	and has_layout(ei_recipe.icons[2], 0.28125, {-6, -6})
	and has_layout(ei_recipe.icons[3], 0.34375, {4, 4})
	and has_layout(fi_recipe.icons[1], 0.28125, {-6, -6})
	and has_layout(fi_recipe.icons[2], 0.34375, {4, 4})
	and has_layout(fi_recipe.icons[3], 0.34375, {4, 4}),
	"conversion icons should use the approved D layout for both item blocks")
check(math.abs(large_icon_recipe.icons[2].icon_size * large_icon_recipe.icons[2].scale
		- fi_recipe.icons[2].icon_size * fi_recipe.icons[2].scale) < 1e-9
	and math.abs(large_icon_recipe.icons[2].icon_size * large_icon_recipe.icons[2].scale - 22) < 1e-9,
	"a 256-pixel product has the same visible D-layout size as a 64-pixel product")
check(large_icon_recipe.icons[3].icon == "large-target-overlay.png"
	and large_icon_recipe.icons[3].icon_size == 128
	and has_layout(large_icon_recipe.icons[3], 0.171875, {6.75, 2.625}),
	"a product's second layer keeps its size and scales its own shift from the first layer")
for _, prototype in ipairs({ei_recipe, fi_recipe}) do
	for _, layer in ipairs(prototype.icons) do
		check(layer.icon ~= "__base__/graphics/icons/arrows/right-arrow.png",
			prototype.name .. " should not overlay an arrow")
	end
end
check(target_with_icons.icons[1].icon == fi_recipe.icons[2].icon
	and source_with_icon.icon == "__248k-Redux__/graphics/icons/crushed-coal.png",
	"transition icon construction should not modify either source item")
check(logs[1]:find("added transition recipe razi-convert-ei-crushed-coal", 1, true)
	and logs[2]:find("added transition recipe razi-convert-fi-crushed-coal", 1, true)
	and logs[3]:find("added transition recipe razi-convert-large-icon-source", 1, true),
	"adding each transition recipe should be logged")

local function assert_locale_key(filename, content, section_name, key)
	local header = "[" .. section_name .. "]"
	local section_start = content:find(header, 1, true)
	local next_section = section_start and content:find("\n[", section_start + #header, true)
	local section_end = next_section or (#content + 1)
	local section = section_start and content:sub(section_start + #header, section_end - 1) or ""
	if not section:find(key .. "=", 1, true) then
		error(filename .. ": missing " .. header .. " key " .. key, 2)
	end
end

---@param language string
---@param key string
---@param compat_override string?
---@return boolean
local function locale_has_recipe_key(language, key, compat_override)
	for _, filename in ipairs({"locale/" .. language .. "/compat.cfg", "locale/" .. language .. "/distinct-names.cfg"}) do
		local content
		if filename == "locale/" .. language .. "/compat.cfg" and compat_override then
			content = compat_override
		else
			local file = assert(io.open(filename, "r"), "Cannot read " .. filename)
			content = file:read("*a")
			file:close()
		end
		local section_start = content:find("[recipe-name]", 1, true)
		local next_section = section_start and content:find("\n[", section_start + #"[recipe-name]", true)
		local section_end = next_section or (#content + 1)
		local section = section_start and content:sub(section_start + #"[recipe-name]", section_end - 1) or ""
		if section:find(key .. "=", 1, true) then
			return true
		end
	end
	return false
end

---@param language string
---@param key string
---@param compat_override string?
local function assert_any_recipe_locale_key(language, key, compat_override)
	if not locale_has_recipe_key(language, key, compat_override) then
		error("locale/" .. language .. "/compat.cfg or distinct-names.cfg: missing recipe-name key " .. key, 2)
	end
end

local merge_definitions = require("prototypes.compatibility.common.merges.definitions")
local transition_recipe_names = {}
for _, chain in ipairs(merge_definitions.chains) do
	if chain.kind == "items" then
		for index = 2, #chain.members do
			local name = "razi-convert-" .. chain.members[index].name:gsub("_", "-")
			transition_recipe_names[#transition_recipe_names + 1] = name
		end
	end
end
check(#transition_recipe_names > 0, "The merge definitions should produce transition recipes")
local has_esi_plutonium = false
for _, language in ipairs({"en", "ru"}) do
	for _, key in ipairs(transition_recipe_names) do
		has_esi_plutonium = has_esi_plutonium or key == "razi-convert-ei-plutonium-239"
		assert_any_recipe_locale_key(language, key)
	end
	local filename = "locale/" .. language .. "/compat.cfg"
	local file = assert(io.open(filename, "r"), "Cannot read " .. filename)
	local content = file:read("*a")
	file:close()
	assert_locale_key(filename, content, "recipe-description", "razi-convert-shared-item")
end
check(has_esi_plutonium, "The merge definitions should include razi-convert-ei-plutonium-239")

local en_file = assert(io.open("locale/en/compat.cfg", "r"), "Cannot read locale/en/compat.cfg")
local en_content = en_file:read("*a")
en_file:close()
local missing_key_fixture = en_content:gsub("razi%-convert%-ei%-plutonium%-239=[^\n]*\n", "")
local ok, message = pcall(assert_any_recipe_locale_key, "en", "razi-convert-ei-plutonium-239", missing_key_fixture)
check(not ok and tostring(message):find("locale/en/compat.cfg", 1, true)
	and tostring(message):find("razi-convert-ei-plutonium-239", 1, true),
	"a missing locale fixture should report both its file and key")

data.raw.recipe = {}
added = {}
transitions.data_final_fixes({})
transitions.data_final_fixes({
	{kind = "items", from = "old", to = "current", runtime = false, migration = "old.json"},
})
check(next(data.raw.recipe) == nil and #added == 0,
	"inactive or migration pairs should not add transition recipes")

local definitions = require("prototypes.compatibility.common.merges.definitions")
local merges = require("prototypes.compatibility.common.merges.init")
local original = {
	items = definitions.items,
	fluids = definitions.fluids,
	chains = definitions.chains,
	recipes = definitions.recipes,
	triggers = definitions.triggers,
}
definitions.items = {}
definitions.fluids = {}
definitions.chains = {{kind = "items", members = {
	{name = "integrated-new", mod = "test-mod"},
	{name = "integrated-old", mod = "old-mod"},
}}}
definitions.recipes = {}
definitions.triggers = {}
added = {}
rawset(_G, "data", {
	raw = {
		item = {
			["integrated-old"] = {
				name = "integrated-old", icon = "__test__/integrated-old.png", icon_size = 64,
			},
			["integrated-new"] = {
				name = "integrated-new", icon = "__base__/graphics/icons/coal.png", icon_size = 64,
				subgroup = "raw-material", order = "b[coal]",
			},
		},
		fluid = {}, recipe = {}, technology = {},
	},
	extend = extend,
})
rawset(_G, "mods", {})
merges.data_final_fixes()
local integrated_recipe = data.raw.recipe["razi-convert-integrated-old"]
check(integrated_recipe and integrated_recipe.results[1].name == "integrated-new"
	and data.raw.item["integrated-old"].hidden,
	"merges.data_final_fixes should add transitions for selected runtime pairs")
definitions.items = original.items
definitions.fluids = original.fluids
definitions.chains = original.chains
definitions.recipes = original.recipes
definitions.triggers = original.triggers

print("test_merges_transitions: ok")
