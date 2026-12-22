---@diagnostic disable: missing-fields
package.path = "./?.lua;./?/init.lua;" .. package.path

local support = require("tests.lua.loops_support")
local check = support.check
local resource_loops = require("prototypes.balance.resource_loops")
local fix = require("prototypes.balance.248k-Redux.loops")

local function fluid(name, amount, ignored_by_productivity)
	return {
		type = "fluid",
		name = name,
		amount = amount,
		ignored_by_productivity = ignored_by_productivity,
	}
end

local function item(name, amount)
	return { type = "item", name = name, amount = amount }
end

local function recipe(ingredients, results, maximum_productivity)
	local value = { ingredients = ingredients, results = results }
	if maximum_productivity ~= nil then
		value.maximum_productivity = maximum_productivity
	end
	return value
end

local function fixture(options)
	options = options or {}
	local coal_crushing
	if options.coal_target == "ei-crushed-coal" then
		coal_crushing = {
			allow_productivity = options.coal_allow_productivity ~= false,
			ingredients = { item("coal", options.coal_input or 1) },
			results = { item("ei-crushed-coal", options.coal_output or 2) },
			maximum_productivity = options.coal_maximum_productivity,
		}
	else
		coal_crushing = {
			allow_productivity = options.coal_allow_productivity ~= false,
			ingredients = { item("coal", options.coal_input or 2) },
			results = { item("crushed-coal", options.crushed_coal_output or 3) },
			maximum_productivity = options.coal_maximum_productivity,
		}
	end
	local recipes = {
		el_purify_copper = recipe({}, { fluid("el_dirty_water", options.changed_copper and 51 or 50), item("el_pure_copper", 5) }),
		el_purify_iron = recipe({}, { fluid("el_dirty_water", 50) }),
		el_purify_stone = recipe({}, { fluid("el_dirty_water", 100) }),
		el_purify_stone_2 = recipe({}, { fluid("el_dirty_water", 100) }),
		el_purify_stone_acidic = recipe({}, { fluid("el_dirty_water", 50) }),
		el_purify_uranium_acidic = recipe({}, { fluid("el_dirty_water", 500) }),
		el_dirty_water_vent = recipe({}, { fluid("water", 100) }),
		el_dirty_water_vent_2 = recipe({}, { fluid("water", 100) }),
		fu_burn_dirty_water = recipe({}, { fluid("water", 100) }),
		fi_strong_acid = recipe({}, { fluid("el_acidic_water", 50), fluid("fi_strong_acid", 100) }),
		el_usage_acidic_water = recipe({}, { fluid("water", 50), fluid("sulfuric-acid", 100) }),
		fu_energy_crystal = recipe({}, {
			item("fu_energy_crystal", 1),
			fluid("fu_lead_fluid_hot", options.changed_hot_lead and 11 or 10),
		}),
		fu_laser_card = recipe({}, { fluid("fu_lead_fluid_hot", 10) }),
		fu_plasma_card = recipe({}, { fluid("fu_lead_fluid_hot", 10) }),
		fu_materials_magnet_card = recipe({}, { fluid("fu_lead_fluid_hot", 10) }),
		gr_magnet = recipe({}, { fluid("fu_lead_fluid_hot", 10) }),
		gr_plasma_cube = recipe({}, { fluid("fu_lead_fluid_hot", 10) }),
		fu_materials_magnet = recipe({}, { fluid("fu_lead_fluid_hot", 20) }),
		fu_exchanger_1 = recipe({}, { fluid("fu_lead_fluid_cold", 50) }),
		fu_exchanger_2 = recipe({}, { fluid("fu_lead_fluid_cold", 100) }),
		fu_exchanger_3 = recipe({}, { fluid("fu_lead_fluid_cold", 100) }),
		fu_exchanger_4 = recipe({}, { fluid("fu_lead_fluid_cold", 100) }),
		gr_kovarex = recipe({}, { item("fu_space_probe_down_matter", 9) }),
		gr_kovarex_2 = recipe({}, { item("fu_space_probe_up_matter", 9) }),
		fu_heat_lead = recipe({}, { fluid("fu_lead_fluid_cold", 100) }),
		fi_crushed_coal = coal_crushing,
		el_lithium_basic_battery = recipe({ item("el_lithium", 4) }, { item("battery", 12) }),
		unrelated = recipe({}, { fluid("water", 50) }),
	}
	return recipes
end

local function install(options, with_mod)
	local raw = support.install(fixture(options))
	rawset(_G, "mods", with_mod and { ["248k-Redux"] = "2.1.51" } or {})
	return raw
end

local raw = install(nil, true)
fix.data_final_fixes()
local recipes = raw.recipe

for name, amount in pairs({
	el_purify_copper = 50,
	el_purify_iron = 50,
	el_purify_stone = 100,
	el_purify_stone_2 = 100,
	el_purify_stone_acidic = 50,
	el_purify_uranium_acidic = 500,
}) do
	check(recipes[name].results[1].ignored_by_productivity == amount,
		name .. " keeps its dirty-water return out of productivity")
end
for _, name in ipairs({ "el_dirty_water_vent", "el_dirty_water_vent_2", "fu_burn_dirty_water" }) do
	check(recipes[name].results[1].ignored_by_productivity == 100,
		name .. " keeps its returned water out of productivity")
end
check(recipes.fi_strong_acid.results[1].ignored_by_productivity == 50
	and recipes.fi_strong_acid.results[2].ignored_by_productivity == nil,
	"only returned acidic water stays out of productivity")
check(recipes.el_usage_acidic_water.results[1].ignored_by_productivity == 50
	and recipes.el_usage_acidic_water.results[2].ignored_by_productivity == 100,
	"the water and sulfuric acid return stays out of productivity")
check(recipes.fu_energy_crystal.results[2].ignored_by_productivity == 10,
	"the energy crystal recipe keeps its returned lead coolant out of productivity")
for name, amount in pairs({
	fu_laser_card = 10,
	fu_plasma_card = 10,
	fu_materials_magnet_card = 10,
	gr_magnet = 10,
	gr_plasma_cube = 10,
	fu_materials_magnet = 20,
	fu_exchanger_1 = 50,
	fu_exchanger_2 = 100,
	fu_exchanger_3 = 100,
	fu_exchanger_4 = 100,
}) do
	check(recipes[name].results[1].ignored_by_productivity == amount,
		name .. " keeps its returned lead coolant out of productivity")
end
for _, name in ipairs({ "gr_kovarex", "gr_kovarex_2", "fu_heat_lead" }) do
	check(recipes[name].maximum_productivity == 0, name .. " takes no productivity")
end
check(recipes.gr_kovarex.allow_quality ~= false and recipes.gr_kovarex_2.allow_quality ~= false,
	"the Kovarex quality loops stay open on the closed level")
check(recipes.fi_crushed_coal.maximum_productivity == 0.25,
	"the balanced 248k crushed-coal recipe stops at 25% productivity")
check(recipes.el_purify_copper.results[2].ignored_by_productivity == nil,
	"the copper output remains productive")
check(recipes.el_lithium_basic_battery.results[1].ignored_by_productivity == nil
	and recipes.el_lithium_basic_battery.maximum_productivity == nil,
	"the lithium battery recipe has no returned ingredient to close")
check(#support.logs == 27, "each changed returned product and recipe cap is logged")

raw = install(nil, true)
for _, name in ipairs({"fu_exchanger_1", "fu_exchanger_2", "fu_exchanger_3", "fu_exchanger_4"}) do
	raw.recipe[name].results[1].name = "ei-cold-coolant"
end
raw["mod-data"] = { ["razi-merges"] = {data = {runtime_pairs = {{
	kind = "fluids", from = "fu_lead_fluid_cold", to = "ei-cold-coolant", chain = "ei-cold-coolant>fu_lead_fluid_cold",
}}}}}
fix.data_final_fixes()
for name, amount in pairs({fu_exchanger_1 = 50, fu_exchanger_2 = 100, fu_exchanger_3 = 100, fu_exchanger_4 = 100}) do
	check(raw.recipe[name].results[1].ignored_by_productivity == amount,
		name .. " keeps its merged ESI coolant return out of productivity")
end

fix.data_final_fixes()
check(#support.logs == 27, "a second pass makes no further changes")

raw = install({ changed_copper = true, changed_hot_lead = true }, true)
fix.data_final_fixes()
check(raw.recipe.el_purify_copper.results[1].ignored_by_productivity == nil,
	"a changed source amount is left alone")
check(raw.recipe.fu_energy_crystal.results[2].ignored_by_productivity == nil,
	"a changed hot-lead amount is left alone")

raw = install({ crushed_coal_output = 2 }, true)
fix.data_final_fixes()
check(raw.recipe.fi_crushed_coal.maximum_productivity == nil,
	"the coal-crushing recipe stays uncapped when it only makes two crushed coal")

raw = install({ coal_target = "ei-crushed-coal" }, true)
fix.data_final_fixes()
check(raw.recipe.fi_crushed_coal.maximum_productivity == 0.5,
	"the 248k recipe that makes two ESI crushed coal stops at 50% productivity")
check(support.logged("fi_crushed_coal maximum_productivity = 0.5") == 1,
	"the ESI-targeted coal cap is logged")
fix.data_final_fixes()
check(support.logged("fi_crushed_coal maximum_productivity = 0.5") == 1,
	"the ESI-targeted coal cap is idempotent")

raw = install({ coal_target = "ei-crushed-coal", coal_output = 3 }, true)
fix.data_final_fixes()
check(raw.recipe.fi_crushed_coal.maximum_productivity == nil,
	"the ESI-targeted coal recipe stays uncapped with another output amount")
raw = install({ coal_target = "ei-crushed-coal", coal_allow_productivity = false }, true)
fix.data_final_fixes()
check(raw.recipe.fi_crushed_coal.maximum_productivity == nil,
	"the ESI-targeted coal recipe stays uncapped when productivity is disabled")
raw = install({ coal_target = "ei-crushed-coal", coal_maximum_productivity = 0.25 }, true)
fix.data_final_fixes()
check(raw.recipe.fi_crushed_coal.maximum_productivity == 0.25,
	"the ESI-targeted coal recipe keeps an existing productivity cap")

raw = install(nil, false)
fix.data_final_fixes()
check(raw.recipe.el_purify_copper.results[1].ignored_by_productivity == nil
	and raw.recipe.gr_kovarex.maximum_productivity == nil and #support.logs == 0,
	"without 248k, recipes stay unchanged")
check(raw.recipe.fi_crushed_coal.maximum_productivity == nil, "without 248k, crushed coal stays unchanged")

rawset(_G, "mods", { ["248k-Redux"] = "2.1.51" })
support.level("normal", "closed")
raw = support.install(fixture())
resource_loops.data_final_fixes()
check(raw.recipe.gr_kovarex.allow_quality ~= false and raw.recipe.gr_kovarex_2.allow_quality ~= false,
	"Closed leaves the Kovarex quality loops unchanged")
support.level("hard", "closed")
raw = support.install(fixture())
resource_loops.data_final_fixes()
check(raw.recipe.gr_kovarex.allow_quality == false and raw.recipe.gr_kovarex_2.allow_quality == false,
	"Strict disables quality on both Kovarex recipes")
check(raw.recipe.gr_kovarex.maximum_productivity == 0 and raw.recipe.gr_kovarex_2.maximum_productivity == 0,
	"Strict keeps both Kovarex productivity caps")
check(support.logged("disallows quality") == 2, "Strict logs both Kovarex quality changes")

support.level("normal", "open")
raw = install(nil, true)
local before = support.copy(raw)
resource_loops.data_final_fixes()
check(support.same(raw, before) and #support.logs == 0,
	"the 248k loops stay open on the open level")

support.level("normal", "closed")
raw = install(nil, true)
resource_loops.data_final_fixes()
check(raw.recipe.el_purify_copper.results[1].ignored_by_productivity == 50
	and raw.recipe.gr_kovarex.maximum_productivity == 0 and raw.recipe.gr_kovarex.allow_quality ~= false
	and raw.recipe.fi_crushed_coal.maximum_productivity == 0.25,
	"the 248k loops close on the closed level")

raw = install(nil, true)
raw.recipe.gr_kovarex.allow_quality = true
raw.recipe.gr_kovarex_2.allow_quality = true
fix.strict_data_final_fixes()
check(raw.recipe.gr_kovarex.allow_quality == true and raw.recipe.gr_kovarex_2.allow_quality == true
	and #support.logs == 0, "Strict keeps a quality permission the source sets")

support.gate(resource_loops, function() return fixture({ coal_target = "ei-crushed-coal" }) end, function(data_raw)
	return data_raw.recipe.fi_crushed_coal.maximum_productivity == 0.5
end, "closed")

print("test_248k_loops: ok")
