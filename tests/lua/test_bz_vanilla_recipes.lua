---@diagnostic disable: missing-fields, need-check-nil, inject-field, undefined-field
package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(ok, message)
	if not ok then
		error(message, 2)
	end
end

local function deepcopy(value, seen)
	if type(value) ~= "table" then
		return value
	end
	seen = seen or {}
	if seen[value] then
		return seen[value]
	end
	local copy = {}
	seen[value] = copy
	for key, entry in pairs(value) do
		copy[deepcopy(key, seen)] = deepcopy(entry, seen)
	end
	return copy
end

local function same(left, right)
	if type(left) ~= type(right) then
		return false
	end
	if type(left) ~= "table" then
		return left == right
	end
	for key, value in pairs(left) do
		if not same(value, right[key]) then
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

local function setting_from(prototypes)
	for _, prototype in ipairs(prototypes) do
		if prototype.name == "bz-tabula-rasa" then
			return prototype
		end
	end
	return nil
end

local function load_settings(mod_list)
	local prototypes = {}
	rawset(_G, "mods", mod_list)
	rawset(_G, "data", {
		extend = function(_, definitions)
			for _, definition in ipairs(definitions) do
				prototypes[#prototypes + 1] = definition
			end
		end,
	})
	local ok, error_message = pcall(dofile, "settings/integration.lua")
	check(ok, "settings/integration.lua loads: " .. tostring(error_message))
	return prototypes
end

local without_bz = load_settings({})
check(setting_from(without_bz) == nil, "the BZ setting is absent when no BZ mod is installed")
local without_mod_list = load_settings(nil)
check(setting_from(without_mod_list) == nil, "settings load without a mods table")
local with_bz = load_settings({ bztin = "2.1.16" })
local setting = setting_from(with_bz)
check(setting and setting.type == "bool-setting" and setting.setting_type == "startup"
	and setting.default_value == false and setting.order == "ba[integration]-g[bz-tabula-rasa]",
	"one installed BZ mod adds the disabled startup setting")

local function locale_has_key(path, section, key)
	local file = assert(io.open(path, "r"))
	local current_section
	for line in file:lines() do
		line = tostring(line)
		local heading = line:match("^%[([^%]]+)%]$")
		if heading then
			current_section = heading
		elseif current_section == section and line:sub(1, #key + 1) == key .. "=" then
			file:close()
			return true
		end
	end
	file:close()
	return false
end

for _, language in ipairs({ "en", "ru" }) do
	for _, section in ipairs({ "mod-setting-name", "mod-setting-description" }) do
		check(locale_has_key("locale/" .. language .. "/settings.cfg", section, "bz-tabula-rasa"),
			language .. " locale contains bz-tabula-rasa in [" .. section .. "]")
	end
end

local module_name = "prototypes.compatibility.common.bz_vanilla_recipes"
local saved_deepcopy = table.deepcopy
rawset(table, "deepcopy", deepcopy)

local function install(options)
	options = options or {}
	rawset(_G, "mods", options.mods)
	if options.no_settings then
		rawset(_G, "settings", nil)
	else
		local startup = {}
		if options.enabled ~= nil then
			startup["bz-tabula-rasa"] = { value = options.enabled }
		end
		rawset(_G, "settings", { startup = startup })
	end
	local logs = {}
	rawset(_G, "data", { raw = options.raw or {} })
	rawset(_G, "log", function(message)
		logs[#logs + 1] = message
	end)
	package.loaded[module_name] = nil
	return require(module_name), logs
end

local asteroid_mods = { bzlead = "2.0.29", ["crushing-industry"] = "0.6.11", ["space-age"] = "2.1.25" }
local original_metallic = {
	{ type = "item", name = "iron-ore", amount = 20, extra = { quality = "normal" } },
	{ type = "item", name = "copper-ore", amount = 10 },
}
local original_advanced = {
	{ type = "item", name = "iron-ore", amount = 8 },
	{ type = "item", name = "stone", amount = 5, probability = 0.2 },
}
local asteroid_raw = { recipe = {
	["metallic-asteroid-crushing"] = { results = deepcopy(original_metallic) },
	["advanced-metallic-asteroid-crushing"] = { results = deepcopy(original_advanced) },
} }
local bz, logs = install({ enabled = true, mods = asteroid_mods, raw = asteroid_raw })
bz.data()
check(asteroid_raw.recipe["metallic-asteroid-crushing"].results[1].name == "lead-ore"
	and asteroid_raw.recipe["advanced-metallic-asteroid-crushing"].results[1].name == "lead-ore",
	"data() temporarily renames the iron outputs for Crushing Industry")
table.insert(asteroid_raw.recipe["metallic-asteroid-crushing"].results, { type = "item", name = "crushed-lead-ore", amount = 3 })
table.insert(asteroid_raw.recipe["advanced-metallic-asteroid-crushing"].results, { type = "item", name = "lead-ore", amount = 8 })
bz.data_updates()
check(same(asteroid_raw.recipe["metallic-asteroid-crushing"].results, original_metallic)
	and same(asteroid_raw.recipe["advanced-metallic-asteroid-crushing"].results, original_advanced),
	"data_updates() restores both complete results arrays after Crushing Industry")
check(#logs == 4 and logs[1]:match("^razi%-protocol: bz:") and logs[4]:match("^razi%-protocol: bz:"),
	"each temporary asteroid change and restoration is logged")

for _, missing_mod in ipairs({ "bzlead", "crushing-industry", "space-age" }) do
	local mods_for_case = deepcopy(asteroid_mods)
	mods_for_case[missing_mod] = nil
	local raw = { recipe = {
		["metallic-asteroid-crushing"] = { results = deepcopy(original_metallic) },
		["advanced-metallic-asteroid-crushing"] = { results = deepcopy(original_advanced) },
	} }
	local module, case_logs = install({ enabled = true, mods = mods_for_case, raw = raw })
	module.data()
	check(same(raw.recipe["metallic-asteroid-crushing"].results, original_metallic)
		and same(raw.recipe["advanced-metallic-asteroid-crushing"].results, original_advanced)
		and #case_logs == 0, "asteroid recipes stay unchanged without " .. missing_mod)
end

local all_bz_mods = {
	bztin = "2.1.16", bzlead = "2.0.29", bzcarbon = "2.0.23", bzsilicon = "2.0.19",
	bztitanium = "2.0.27", bzzirconium = "2.1.14", ["crushing-industry"] = "0.6.11",
	["space-age"] = "2.1.25", Krastorio2 = "2.1.4",
}
local function disabled_fixture()
	return {
		item = { ["kr-quartz"] = {}, ["kr-silicon"] = {}, jellyskin = {} },
		recipe = {
			["metallic-asteroid-crushing"] = { results = deepcopy(original_metallic) },
			["advanced-metallic-asteroid-crushing"] = { results = deepcopy(original_advanced) },
			["kr-silicon"] = {
				energy_required = 14.4,
				ingredients = {
					{ type = "item", name = "silica", amount = 18 },
					{ type = "item", name = "kr-coke", amount = 1 },
				},
				results = { { type = "item", name = "kr-silicon", amount = 3 } },
			},
			["kr-quartz"] = {},
			["graphite-synthesis"] = {},
			silica = {},
			["tin-plate"] = {},
			["jellyskin-processing"] = { enabled = true, results = { { name = "bioflux", amount = 1 } } },
			["jellynut-processing"] = { results = { { name = "bioflux", amount = 1 } } },
		},
		technology = {
			["kr-silicon-processing"] = { effects = {} },
			["silica-processing"] = { effects = { { type = "unlock-recipe", recipe = "kr-quartz" } } },
			["jellynut-processing"] = { effects = { { type = "unlock-recipe", recipe = "jellyskin-processing" } } },
		},
	}
end

for _, options in ipairs({ { no_settings = true }, { enabled = false }, {} }) do
	local raw = disabled_fixture()
	local before = deepcopy(raw)
	options.mods = all_bz_mods
	options.raw = raw
	local module, case_logs = install(options)
	check(not module.enabled(), "the setting is disabled when it is missing or false")
	module.data()
	module.data_updates()
	module.data_final_fixes()
	check(same(raw, before) and #case_logs == 0,
		"every BZ recipe pass does nothing when the setting is missing or false")
end

local missing_prototypes, missing_logs = install({ enabled = true, mods = all_bz_mods,
	raw = { recipe = {}, item = {}, technology = {} },
})
missing_prototypes.data()
missing_prototypes.data_updates()
missing_prototypes.data_final_fixes()
check(#missing_logs == 0, "missing BZ-related prototypes are skipped without changes or log lines")

local silicon_recipe = {
	type = "recipe",
	name = "kr-silicon",
	categories = { "smelting" },
	enabled = false,
	energy_required = 14.4,
	allow_productivity = true,
	ingredients = {
		{ type = "item", name = "silica", amount = 18 },
		{ type = "item", name = "kr-coke", amount = 1 },
	},
	results = { { type = "item", name = "kr-silicon", amount = 3 } },
}
local original_bz_silicon_recipe = deepcopy(silicon_recipe)
local silicon_raw = {
	item = { ["kr-quartz"] = {}, ["kr-silicon"] = {} },
	recipe = { ["kr-silicon"] = silicon_recipe },
}
local silicon_mods = { bzsilicon = "2.0.19", Krastorio2 = "2.1.4" }

local redo_raw = { recipe = { graphite = {}, ["graphite-synthesis"] = {}, silica = {}, ["tin-plate"] = {} } }
local redo, redo_logs = install({ enabled = true, mods = {}, raw = redo_raw })
redo.data()
check(redo_raw.recipe.graphite.redo_recycling == nil and redo_raw.recipe["graphite-synthesis"].redo_recycling == true
	and redo_raw.recipe.silica.redo_recycling == true
	and redo_raw.recipe["tin-plate"].redo_recycling == true,
	"the enabled BZ flag marks graphite synthesis, silica and tin plate, but not graphite, for BZ's recycling rebuild")
check(redo_logs[1] == "razi-protocol: bz: graphite-synthesis is marked for the recycling rebuild of BZ"
	and redo_logs[2] == "razi-protocol: bz: silica is marked for the recycling rebuild of BZ"
	and redo_logs[3] == "razi-protocol: bz: tin-plate is marked for the recycling rebuild of BZ"
	and #redo_logs == 3, "each BZ recycling rebuild mark is logged")

local silicon, silicon_logs = install({ enabled = true, mods = silicon_mods, raw = silicon_raw })
silicon.data()
check(same(silicon_recipe.ingredients, { { type = "item", name = "kr-quartz", amount = 18 } })
	and same(silicon_recipe.results, { { type = "item", name = "kr-silicon", amount = 9 } })
	and silicon_recipe.energy_required == 16 and silicon_recipe.allow_productivity == true
	and silicon_recipe.categories[1] == "smelting" and silicon_recipe.enabled == false,
	"the matching BZ kr-silicon recipe returns to the Krastorio 2 values and keeps its other fields")
check(#silicon_logs == 1, "the kr-silicon restoration is logged")

local mismatched_recipe = deepcopy(original_bz_silicon_recipe)
mismatched_recipe.ingredients[2].amount = 2
local mismatched_before = deepcopy(mismatched_recipe)
local mismatched, mismatched_logs = install({ enabled = true, mods = silicon_mods, raw = {
	item = { ["kr-quartz"] = {}, ["kr-silicon"] = {} },
	recipe = { ["kr-silicon"] = mismatched_recipe },
} })
mismatched.data()
check(same(mismatched_recipe, mismatched_before) and #mismatched_logs == 0,
	"a kr-silicon recipe with different inputs is left alone")

local quartz_raw = {
	recipe = { ["kr-quartz"] = {} },
	technology = {
		["kr-silicon-processing"] = { effects = { { type = "unlock-recipe", recipe = "kr-silicon" } } },
		["silica-processing"] = { effects = { { type = "unlock-recipe", recipe = "kr-quartz" } } },
	},
}
local quartz, quartz_logs = install({ enabled = true, mods = silicon_mods, raw = quartz_raw })
quartz.data_updates()
quartz.data_updates()
local quartz_unlocks = 0
for _, effect in ipairs(quartz_raw.technology["kr-silicon-processing"].effects) do
	if effect.type == "unlock-recipe" and effect.recipe == "kr-quartz" then
		quartz_unlocks = quartz_unlocks + 1
	end
end
check(quartz_unlocks == 1 and #quartz_raw.technology["silica-processing"].effects == 1
	and quartz_raw.technology["silica-processing"].effects[1].recipe == "kr-quartz"
	and #quartz_logs == 1, "kr-quartz is unlocked by both existing progression routes exactly once")

local jelly_raw = {
	item = { jellyskin = {} },
	recipe = {
		["jellyskin-processing"] = {
			enabled = true,
			results = { { type = "item", name = "bioflux", amount = 1 } },
		},
		["jellyskin-recycling"] = {
			ingredients = { { type = "item", name = "jellyskin", amount = 1 } },
			results = { { type = "item", name = "jellyskin", amount = 1 } },
		},
		["jellyskin-depreservation"] = {
			ingredients = { { type = "item", name = "jellyskin-preserved", amount = 1 } },
			results = { { type = "item", name = "jellyskin", amount = 1 } },
		},
	},
	technology = {
		["jellynut-processing"] = { effects = {
			{ type = "unlock-recipe", recipe = "jellyskin-processing" },
			{ type = "nothing" },
		} },
	},
}
local jelly, jelly_logs = install({ enabled = true, mods = {}, raw = jelly_raw })
jelly.data_final_fixes()
check(jelly_raw.item.jellyskin.hidden == true and jelly_raw.recipe["jellyskin-processing"].hidden == true
	and jelly_raw.recipe["jellyskin-processing"].enabled == false,
	"recycling and depreservation recipes do not count as sources, so jellyskin and its processing recipe are hidden")
check(#jelly_logs == 2, "the item and recipe changes are logged")
for _, message in ipairs(jelly_logs) do
	check(message:match("^razi%-protocol: bz:"), "the jellyskin change uses the BZ log prefix")
end

local produced_raw = {
	item = { jellyskin = {} },
	recipe = {
		["jellyskin-processing"] = { enabled = true, results = { { type = "item", name = "bioflux", amount = 1 } } },
		["jellynut-processing"] = {
			ingredients = { { type = "item", name = "jellynut", amount = 1 } },
			results = { { type = "item", name = "jellyskin", amount = 1 } },
		},
	},
	technology = {},
}
local produced, produced_logs = install({ enabled = true, mods = {}, raw = produced_raw })
produced.data_final_fixes()
check(produced_raw.item.jellyskin.hidden == nil and produced_raw.recipe["jellyskin-processing"].enabled == true
	and produced_raw.recipe["jellyskin-processing"].hidden == nil and #produced_logs == 0,
	"jellyskin stays available when any recipe produces it")

local lava_raw = {
	item = { zircon = {} },
	recipe = { ["stone-from-lava"] = {
		name = "stone-from-lava",
		categories = { "metallurgy" },
		results = { { type = "item", name = "stone", amount = 25 } },
	} },
}
local _, lava_logs = install({ enabled = true, mods = { bzzirconium = "2.1.14" }, raw = lava_raw })
require("prototypes.fixes.bzzirconium.lava_zircon").data_final_fixes()
check(lava_raw.recipe["stone-from-lava"].results[1].amount == 25 and #lava_logs == 0,
	"lava_zircon skips its recipe changes when the BZ setting is enabled")

local lava_disabled_raw = deepcopy(lava_raw)
local _, lava_disabled_logs = install({ enabled = false, mods = { bzzirconium = "2.1.14" }, raw = lava_disabled_raw })
require("prototypes.fixes.bzzirconium.lava_zircon").data_final_fixes()
check(lava_disabled_raw.recipe["stone-from-lava"].results[1].amount == 13
	and lava_disabled_raw.recipe["stone-from-lava"].results[2].name == "zircon"
	and lava_disabled_raw.recipe["stone-from-lava"].results[2].amount == 12
	and #lava_disabled_logs == 1
	and lava_disabled_logs[1] == "razi-protocol: bz: stone-from-lava: stone 25 -> stone 13 + zircon 12",
	"lava_zircon splits 25 stone into 13 stone and 12 zircon when the BZ setting is disabled")

local scrap_raw = {
	item = { ["tin-ore"] = {} },
	recipe = { ["scrap-recycling"] = {
		results = { { type = "item", name = "iron-gear-wheel", amount = 1 } },
	} },
}
local _, scrap_logs = install({ enabled = true,
	mods = { bztin = "2.1.16", ["space-age"] = "2.1.25" }, raw = scrap_raw })
require("prototypes.compatibility.bztin.fulgora_scrap_tin").data_updates()
check(#scrap_raw.recipe["scrap-recycling"].results == 1 and #scrap_logs == 0,
	"fulgora_scrap_tin skips its recipe changes when the BZ setting is enabled")

rawset(table, "deepcopy", saved_deepcopy)
print("test_bz_vanilla_recipes: ok")
