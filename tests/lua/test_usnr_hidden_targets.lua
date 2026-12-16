package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(value, message)
	if not value then
		error(message, 2)
	end
end

local logs = {}
rawset(_G, "log", function(message)
	logs[#logs + 1] = message
end)

local function fresh(with_usnr, with_recipes)
	logs = {}
	local raw = {}
	if with_recipes ~= false then
		raw.recipe = {}
	end
	rawset(_G, "data", {raw = raw})
	rawset(_G, "mods", with_usnr == false and {} or {usnr = "0.0.8"})
	rawset(_G, "defines", {prototypes = {item = {
		item = true,
		capsule = true,
		module = true,
		tool = true,
	}}})
	return raw
end

local function add_item(raw, name, properties, type_name)
	type_name = type_name or "item"
	raw[type_name] = raw[type_name] or {}
	local prototype = {}
	for key, value in pairs(properties or {}) do
		prototype[key] = value
	end
	raw[type_name][name] = prototype
	return prototype
end

local function target(main_product, options)
	options = options or {}
	local recipe = {main_product = main_product}
	if options.category then
		recipe.category = options.category
	else
		recipe.category = "usnr_aperture_control_category"
	end
	if options.categories then
		recipe.category = nil
		recipe.categories = options.categories
	end
	if options.enabled ~= nil then
		recipe.enabled = options.enabled
	end
	return recipe
end

local function check_summary(hidden_items, unavailable, effects)
	local summary = tostring(logs[#logs] or "")
	check(summary:find("removed " .. hidden_items .. " targets for hidden items", 1, true),
		"Missing hidden-item summary count")
	check(summary:find("and " .. unavailable .. " targets with unavailable recipes and no other maker", 1, true),
		"Missing unavailable-recipe summary count")
	check(summary:find("removed " .. effects .. " technology effects", 1, true), "Missing technology-effect summary count")
end

local function check_service_summary(count)
	local summary = tostring(logs[#logs] or "")
	check(summary:find("removed " .. count .. " targets for service items", 1, true),
		"Missing service-item summary count")
end

local hidden_targets = require("prototypes.compatibility.usnr.hidden_targets")

-- Missing recipe table is a quiet no-op.
local raw = fresh(true, false)
hidden_targets.data_final_fixes()
check(next(raw) == nil and #logs == 0, "Missing recipes should not change data or log")

-- A hidden prototype from any item type removes the target and its technology unlock.
raw = fresh()
add_item(raw, "hidden-capsule", {hidden = true}, "capsule")
raw.recipe["usnr_aperture_control_hidden-capsule"] = target("hidden-capsule", {categories = {"other", "usnr_aperture_control_category"}})
raw.technology = {test = {effects = {{type = "unlock-recipe", recipe = "usnr_aperture_control_hidden-capsule"}}}}
hidden_targets.data_final_fixes()
check(raw.recipe["usnr_aperture_control_hidden-capsule"] == nil, "A hidden item target should be removed")
check(#raw.technology.test.effects == 0, "The removed target unlock should be removed")
check(logs[1] == "razi-protocol: usnr: removed usnr_aperture_control_hidden-capsule: item hidden-capsule is hidden",
	"Unexpected hidden-item removal log")
check_summary(1, 0, 1)

-- A visible copy is removed when its own hidden, disabled recipe is its only maker.
raw = fresh()
add_item(raw, "hidden-copy", {})
raw.recipe["hidden-copy"] = {hidden = true, enabled = false}
raw.recipe["usnr_aperture_control_hidden-copy"] = target("hidden-copy")
hidden_targets.data_final_fixes()
check(raw.recipe["usnr_aperture_control_hidden-copy"] == nil, "A hidden copy with no available maker should be removed")
check(logs[1] == "razi-protocol: usnr: removed usnr_aperture_control_hidden-copy: the recipe hidden-copy is hidden or locked and no other recipe makes it",
	"Unexpected unavailable-recipe removal log")
check_summary(0, 1, 0)

-- A disabled recipe is available when a technology unlocks it.
raw = fresh()
add_item(raw, "researched-product", {})
raw.recipe["researched-product"] = {enabled = false}
raw.recipe["usnr_aperture_control_researched-product"] = target("researched-product")
raw.technology = {test = {effects = {{type = "unlock-recipe", recipe = "researched-product"}}}}
hidden_targets.data_final_fixes()
check(raw.recipe["usnr_aperture_control_researched-product"] ~= nil, "A technology-unlocked recipe should count as available")
check_summary(0, 0, 0)

-- A second available recipe keeps a target whose source-named recipe is hidden.
raw = fresh()
add_item(raw, "alternate-product", {})
raw.recipe["alternate-product"] = {
	hidden = true,
	enabled = false,
	results = {{name = "alternate-product", amount = 1}},
}
raw.recipe["available-alternate-maker"] = {
	results = {{type = "item", name = "alternate-product", amount = 1}},
}
raw.recipe["usnr_aperture_control_alternate-product"] = target("alternate-product")
hidden_targets.data_final_fixes()
check(raw.recipe["usnr_aperture_control_alternate-product"] ~= nil, "An available alternate maker should keep the target")
check_summary(0, 0, 0)

-- Script-created ores without a source-named recipe are left alone.
raw = fresh()
add_item(raw, "script-created-ore", {})
raw.recipe["usnr_aperture_control_script-created-ore"] = target("script-created-ore")
hidden_targets.data_final_fixes()
check(raw.recipe["usnr_aperture_control_script-created-ore"] ~= nil, "An item without a same-named recipe should stay")
check_summary(0, 0, 0)

-- USNR must not synthesize recipes for service items that have no source recipe.
raw = fresh()
add_item(raw, "infinity-glyph", {})
raw.recipe["usnr_aperture_control_infinity-glyph"] = target("infinity-glyph")
raw.technology = {test = {effects = {{type = "unlock-recipe", recipe = "usnr_aperture_control_infinity-glyph"}}}}
hidden_targets.data_final_fixes()
check(raw.recipe["usnr_aperture_control_infinity-glyph"] == nil, "The infinity glyph service item target should be removed")
check(#raw.technology.test.effects == 0, "The infinity glyph service item unlock should be removed")
check(logs[1] == "razi-protocol: usnr: removed usnr_aperture_control_infinity-glyph: item infinity-glyph is a service item",
	"Unexpected infinity glyph service-item removal log")
check_service_summary(1)

raw = fresh()
add_item(raw, "transfer-zone", {})
raw.recipe["usnr_aperture_control_transfer-zone"] = target("transfer-zone")
raw.technology = {test = {effects = {{type = "unlock-recipe", recipe = "usnr_aperture_control_transfer-zone"}}}}
hidden_targets.data_final_fixes()
check(raw.recipe["usnr_aperture_control_transfer-zone"] == nil, "The transfer zone service item target should be removed")
check(#raw.technology.test.effects == 0, "The transfer zone service item unlock should be removed")
check(logs[1] == "razi-protocol: usnr: removed usnr_aperture_control_transfer-zone: item transfer-zone is a service item",
	"Unexpected transfer-zone service-item removal log")
check_service_summary(1)

-- Ordinary visible items with no source-named recipe remain valid targets.
raw = fresh()
add_item(raw, "iron-ore", {})
raw.recipe["usnr_aperture_control_iron-ore"] = target("iron-ore")
hidden_targets.data_final_fixes()
check(raw.recipe["usnr_aperture_control_iron-ore"] ~= nil, "An ordinary item without a same-named recipe should stay")
check_summary(0, 0, 0)

-- USNR's own machine recipe is outside the aperture-control category and stays untouched.
raw = fresh()
add_item(raw, "hidden-machine", {hidden = true})
raw.recipe["usnr_aperture_control_entity"] = target("hidden-machine", {category = "crafting"})
hidden_targets.data_final_fixes()
check(raw.recipe["usnr_aperture_control_entity"] ~= nil, "USNR's own machine recipe should stay")
check_summary(0, 0, 0)

-- Without USNR, even an otherwise removable recipe and its unlock stay untouched.
raw = fresh(false)
add_item(raw, "no-usnr-item", {hidden = true})
raw.recipe["usnr_aperture_control_no-usnr-item"] = target("no-usnr-item")
raw.technology = {test = {effects = {{type = "unlock-recipe", recipe = "usnr_aperture_control_no-usnr-item"}}}}
hidden_targets.data_final_fixes()
check(raw.recipe["usnr_aperture_control_no-usnr-item"] ~= nil and #raw.technology.test.effects == 1,
	"Without USNR, recipes and unlocks should stay untouched")
check(#logs == 0, "Without USNR, the module should not log")

-- Every unlock effect for a removed target is removed from every technology.
raw = fresh()
add_item(raw, "multi-unlocked-hidden", {hidden = true})
raw.recipe["usnr_aperture_control_multi-unlocked-hidden"] = target("multi-unlocked-hidden")
raw.technology = {
	first = {effects = {{type = "unlock-recipe", recipe = "usnr_aperture_control_multi-unlocked-hidden"}}},
	second = {effects = {
		{type = "unlock-recipe", recipe = "usnr_aperture_control_multi-unlocked-hidden"},
		{type = "unlock-space-location", space_location = "nauvis"},
	}},
}
hidden_targets.data_final_fixes()
check(raw.recipe["usnr_aperture_control_multi-unlocked-hidden"] == nil, "The hidden target should be removed")
check(#raw.technology.first.effects == 0 and #raw.technology.second.effects == 1,
	"All unlocks should be removed while unrelated effects stay")
check_summary(1, 0, 2)

-- Equal generators for one product keep the product-named recipe and remove references to the duplicate.
raw = fresh()
add_item(raw, "product", {})
local same_recipe = {
	category = "usnr_aperture_control_category",
	main_product = "product",
	ingredients = {{type = "item", name = "stone", amount = 10}},
	results = {{type = "item", name = "product", amount = 5}},
	energy_required = 10,
}
raw.recipe["usnr_aperture_control_product"] = same_recipe
raw.recipe["usnr_aperture_control_old-name"] = {
	category = same_recipe.category,
	main_product = same_recipe.main_product,
	ingredients = {{type = "item", name = "stone", amount = 10}},
	results = {{type = "item", name = "product", amount = 5}},
	energy_required = 10,
}
raw.technology = {first = {effects = {
	{type = "unlock-recipe", recipe = "usnr_aperture_control_product"},
	{type = "unlock-recipe", recipe = "usnr_aperture_control_old-name"},
}}}
raw["assembling-machine"] = {test = {fixed_recipe = "usnr_aperture_control_old-name"}}
hidden_targets.data_final_fixes()
check(raw.recipe["usnr_aperture_control_product"] ~= nil, "The product-named generator should remain")
check(raw.recipe["usnr_aperture_control_old-name"] == nil, "An identical generator should be removed")
check(#raw.technology.first.effects == 1
	and raw.technology.first.effects[1].recipe == "usnr_aperture_control_product", "The duplicate unlock should be removed")
check(raw["assembling-machine"].test.fixed_recipe == nil, "The duplicate fixed recipe should be removed")
check(tostring(logs[#logs]):find("removed 1 duplicate recipes", 1, true), "The final summary should count duplicates")

-- A group with different costs remains intact and is surfaced as a warning.
raw = fresh()
add_item(raw, "different-product", {})
raw.recipe["usnr_aperture_control_different-product"] = {
	category = "usnr_aperture_control_category",
	main_product = "different-product",
	ingredients = {{type = "item", name = "stone", amount = 10}},
	results = {{type = "item", name = "different-product", amount = 5}},
	energy_required = 10,
}
raw.recipe["usnr_aperture_control_old-different-product"] = {
	category = "usnr_aperture_control_category",
	main_product = "different-product",
	ingredients = {{type = "item", name = "stone", amount = 11}},
	results = {{type = "item", name = "different-product", amount = 5}},
	energy_required = 10,
}
hidden_targets.data_final_fixes()
check(raw.recipe["usnr_aperture_control_different-product"] ~= nil
	and raw.recipe["usnr_aperture_control_old-different-product"] ~= nil, "Different generators should both remain")
local warned = false
for _, line in ipairs(logs) do
	if line:find("warning: usnr", 1, true) and line:find("different-product", 1, true) then
		warned = true
	end
end
check(warned, "A different generator group should produce a warning")
check(logs[#logs]:find("removed 0 duplicate recipes", 1, true), "The final summary should remain last")

print("test_usnr_hidden_targets: ok")
