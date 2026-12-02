---@diagnostic disable: lowercase-global, missing-fields, need-check-nil
-- Checks that AAI loader tiers which duplicate Krastorio 2 are hidden and the remaining tiers take K2 power.
-- Run from the mod root with the library bootstrap: tests/run.sh
package.path = "./?.lua;./?/init.lua;" .. package.path

local MODULE = "prototypes.compatibility.aai-loaders.planet_tiers"

local duplicate_pairs = {
	{ "aai-wood-loader", "kr-loader" },
	{ "aai-loader", "kr-loader" },
	{ "aai-fast-loader", "kr-fast-loader" },
	{ "aai-express-loader", "kr-express-loader" },
	{ "aai-turbo-loader", "kr-advanced-loader" },
	{ "aai-kr-advanced-loader", "kr-advanced-loader" },
	{ "aai-hyper-loader", "kr-hyper-loader" },
	{ "aai-kr-superior-loader", "kr-superior-loader" },
}

local function check(ok, message)
	if not ok then
		error(message, 2)
	end
end

local function deep_copy(value)
	if type(value) ~= "table" then
		return value
	end
	local copy = {}
	for key, item in pairs(value) do
		copy[deep_copy(key)] = deep_copy(item)
	end
	return copy
end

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

local function new_data(missing_kr_hyper)
	local loaders = {
		["kr-loader"] = { name = "kr-loader", speed = 1 },
		["kr-fast-loader"] = { name = "kr-fast-loader", speed = 1.5 },
		["kr-express-loader"] = { name = "kr-express-loader", speed = 2 },
		["kr-advanced-loader"] = { name = "kr-advanced-loader", speed = 4 },
		["kr-hyper-loader"] = { name = "kr-hyper-loader", speed = 8 },
		["kr-superior-loader"] = {
			name = "kr-superior-loader",
			speed = 16,
			energy_source = { type = "electric", drain = "10kW", emissions_per_minute = { pollution = 1 } },
			energy_per_item = "20kJ",
			heating_energy = "30kJ",
		},
	}
	if missing_kr_hyper then
		loaders["kr-hyper-loader"] = nil
	end

	local items = {}
	local recipes = {}
	local technologies = {}
	for _, pair in ipairs(duplicate_pairs) do
		local duplicate = pair[1]
		local speed = duplicate == "aai-hyper-loader" and 8 or 16
		loaders[duplicate] = { name = duplicate, speed = speed, next_upgrade = "some-next-tier" }
		if duplicate == "aai-hyper-loader" then
			loaders[duplicate].energy_source = { type = "void" }
			loaders[duplicate].energy_per_item = "1J"
			loaders[duplicate].heating_energy = "2J"
		end
		items[duplicate] = { name = duplicate }
		recipes[duplicate] = {
			name = duplicate,
			ingredients = { { type = "item", name = "iron-plate", amount = 1 } },
		}
		technologies[duplicate] = {
			name = duplicate,
			effects = { { type = "unlock-recipe", recipe = duplicate } },
		}
		if duplicate ~= "aai-hyper-loader" then
			items[pair[2]] = { name = pair[2] }
		end
	end

	loaders["aai-iridescent-loader"] = {
		name = "aai-iridescent-loader",
		speed = 16,
		next_upgrade = "aai-turbo-loader",
	}
	loaders["aai-promethium-loader"] = { name = "aai-promethium-loader", speed = 16 }
	loaders["aai-foliax-loader"] = { name = "aai-foliax-loader", speed = 16 }
	loaders["aai-faster-loader"] = { name = "aai-faster-loader", speed = 21.33 }
	loaders["aai-unmatched-loader"] = {
		name = "aai-unmatched-loader",
		speed = 3.75,
		energy_source = { type = "void" },
		energy_per_item = "1J",
		heating_energy = "2J",
	}

	for name in pairs(loaders) do
		if name:find("^kr%-") then
			items[name] = { name = name }
		end
		if name == "aai-iridescent-loader" or name == "aai-promethium-loader" or name == "aai-foliax-loader" then
			items[name] = { name = name }
		end
	end

	technologies["aai-iridescent-loader"] = {
		name = "aai-iridescent-loader",
		prerequisites = { "aai-turbo-loader", "planet-discovery" },
		effects = {},
	}
	technologies["other-loader-tech"] = {
		name = "other-loader-tech",
		effects = {
			{ type = "unlock-recipe", recipe = "aai-loader" },
			{ type = "unlock-recipe", recipe = "unrelated-recipe" },
		},
	}

	recipes["aai-promethium-loader"] = {
		name = "aai-promethium-loader",
		ingredients = {
			{ type = "item", name = "aai-turbo-loader", amount = 1 },
			{ type = "item", name = "kr-advanced-loader", amount = 2 },
			{ type = "fluid", name = "aai-turbo-loader", amount = 3 },
		},
	}
	recipes["planet-recipe"] = {
		name = "planet-recipe",
		ingredients = { { type = "item", name = "aai-fast-loader", amount = 3 } },
	}
	recipes["hidden-other-recipe"] = {
		name = "hidden-other-recipe",
		hidden = true,
		ingredients = { { type = "item", name = "aai-fast-loader", amount = 4 } },
	}
	recipes["aai-promethium-loader-recycling"] = {
		name = "aai-promethium-loader-recycling",
		categories = { "recycling" },
		hidden = true,
		ingredients = { { type = "item", name = "aai-promethium-loader", amount = 1 } },
		results = {
			{ type = "item", name = "aai-turbo-loader", amount = 0, extra_count_fraction = 0.25 },
			{ type = "item", name = "quantum-processor", amount = 1, extra_count_fraction = 0.25 },
		},
	}
	recipes["aai-fast-loader-recycling"] = {
		name = "aai-fast-loader-recycling",
		categories = { "recycling" },
		hidden = true,
		ingredients = { { type = "item", name = "aai-fast-loader", amount = 1 } },
		results = { { type = "item", name = "aai-loader", amount = 0, extra_count_fraction = 0.25 } },
	}
	recipes["missing-pair-recipe"] = {
		name = "missing-pair-recipe",
		ingredients = { { type = "item", name = "aai-hyper-loader", amount = 1 } },
	}

	return {
		raw = {
			["loader-1x1"] = loaders,
			item = items,
			recipe = recipes,
			technology = technologies,
		},
	}
end

local function load_fix(installed, mode, fixture)
	local logs = {}
	rawset(_G, "mods", installed and { ["aai-loaders"] = "0.3.0" } or {})
	rawset(_G, "settings", { startup = mode and { ["aai-loaders-mode"] = { value = mode } } or {} })
	rawset(_G, "data", fixture)
	rawset(_G, "log", function(line)
		logs[#logs + 1] = line
	end)
	rawset(table, "deepcopy", deep_copy)
	package.loaded[MODULE] = nil
	return require(MODULE), logs
end

-- No AAI dependency, a non-expensive mode, or a missing setting leaves prototypes unchanged.
for _, condition in ipairs({
	{ installed = false, mode = "expensive", label = "without aai-loaders" },
	{ installed = true, mode = "lubricated", label = "in lubricated mode" },
	{ installed = true, mode = nil, label = "without the startup setting" },
}) do
	local fixture = new_data()
	local original = deep_copy(fixture.raw)
	local fix, logs = load_fix(condition.installed, condition.mode, fixture)
	fix.data_final_fixes()
	check(equal(fixture.raw, original), "prototypes changed " .. condition.label)
	check(#logs == 0, "logged " .. condition.label)
end

local fix = load_fix(true, "expensive", new_data())
fix.data_final_fixes()
local loaders = data.raw["loader-1x1"]

for _, pair in ipairs(duplicate_pairs) do
	local duplicate = pair[1]
	check(loaders[duplicate].hidden and loaders[duplicate].hidden_in_factoriopedia,
		duplicate .. " loader is not hidden")
	check(loaders[duplicate].next_upgrade == nil, duplicate .. " kept next_upgrade")
	for _, type_name in ipairs({ "item", "recipe", "technology" }) do
		local prototype = data.raw[type_name][duplicate]
		check(prototype.hidden and prototype.hidden_in_factoriopedia,
			duplicate .. " " .. type_name .. " is not hidden")
	end
end

check(loaders["aai-iridescent-loader"].next_upgrade == nil, "planet loader kept next_upgrade to a hidden duplicate")

local effects = data.raw.technology["other-loader-tech"].effects
check(#effects == 1 and effects[1].recipe == "unrelated-recipe", "technology kept an unlock for a duplicate recipe")
local prerequisites = data.raw.technology["aai-iridescent-loader"].prerequisites
check(#prerequisites == 1 and prerequisites[1] == "planet-discovery", "technology prerequisites were not filtered")

local merged = data.raw.recipe["aai-promethium-loader"].ingredients or {}
local merged_count = 0
for _, ingredient in ipairs(merged) do
	if ingredient.type == "item" and ingredient.name == "kr-advanced-loader" then
		merged_count = merged_count + 1
		check(ingredient.amount == 3, "replacement ingredient amount was not summed")
	elseif ingredient.type == "fluid" then
		check(ingredient.name == "aai-turbo-loader", "non-item ingredient was changed")
	end
end
check(merged_count == 1, "replacement did not merge into one ingredient")
local replaced = data.raw.recipe["planet-recipe"].ingredients[1]
check(replaced.name == "kr-fast-loader", "duplicate ingredient was not replaced")
local promethium_recycling = data.raw.recipe["aai-promethium-loader-recycling"].results
check(promethium_recycling[1].name == "kr-advanced-loader" and promethium_recycling[1].extra_count_fraction == 0.25
	and promethium_recycling[2].name == "quantum-processor",
	"recycling a kept planet loader still returns the hidden AAI tier")
check(data.raw.recipe["aai-fast-loader-recycling"].results[1].name == "aai-loader",
	"recycling of a hidden AAI tier was changed")
check(data.raw.recipe["hidden-other-recipe"].ingredients[1].name == "aai-fast-loader",
	"hidden recipe ingredient was changed")

local powered = loaders["aai-foliax-loader"]
local k2_power = loaders["kr-superior-loader"]
check(equal(powered.energy_source, k2_power.energy_source), "planet loader energy_source does not match K2")
check(powered.energy_per_item == k2_power.energy_per_item, "planet loader energy_per_item does not match K2")
check(powered.heating_energy == k2_power.heating_energy, "planet loader heating_energy does not match K2")
powered.energy_source.emissions_per_minute.pollution = 99
check(k2_power.energy_source.emissions_per_minute.pollution == 1, "planet loader energy_source was not deep-copied")

local faster = loaders["aai-faster-loader"]
check(equal(faster.energy_source, k2_power.energy_source) and faster.energy_per_item == k2_power.energy_per_item,
	"a loader faster than every K2 tier does not take power from the fastest K2 loader")

local unmatched = loaders["aai-unmatched-loader"]
check(unmatched.energy_source.type == "void" and unmatched.energy_per_item == "1J" and unmatched.heating_energy == "2J",
	"loader without a K2 speed match was changed")
local unmatched_fix, logs = load_fix(true, "expensive", new_data())
unmatched_fix.data_final_fixes()
local logged_speed = false
for _, line in ipairs(logs) do
	if line:find("no Krastorio 2 loader of speed 3.75", 1, true) then
		logged_speed = true
	end
end
check(logged_speed, "unmatched speed was not logged")

local missing_pair = new_data(true)
local original_missing = deep_copy(missing_pair.raw)
local missing_name = "aai-hyper-loader"
fix = load_fix(true, "expensive", missing_pair)
fix.data_final_fixes()
check(missing_pair.raw["loader-1x1"][missing_name].hidden == nil,
	"duplicate without a K2 loader was changed")
for _, type_name in ipairs({ "loader-1x1", "item", "recipe", "technology" }) do
	check(equal(rawget(missing_pair.raw[type_name], missing_name), rawget(original_missing[type_name], missing_name)),
		"duplicate without a K2 loader changed its " .. type_name .. " prototype")
end
check(missing_pair.raw.recipe["missing-pair-recipe"].ingredients[1].name == "aai-hyper-loader",
	"ingredient without a K2 pair was changed")
check(not equal(original_missing, missing_pair.raw), "available duplicate tiers were not processed")

print("test_aai_loaders_planet_tiers: ok")
