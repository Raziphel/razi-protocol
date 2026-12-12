---@diagnostic disable: need-check-nil, missing-fields, undefined-field, inject-field, assign-type-mismatch
-- Section 2 of pass 2: Foliax's AAI loader becomes Obsidiax's turbo loader.
package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(ok, message)
	if not ok then error(message, 2) end
end

local function read(path)
	local file = assert(io.open(path, "r"))
	local value = file:read("*a")
	file:close()
	return value
end

local source = require("prototypes.compatibility.common.merges.definitions_pass2")
local merge
for _, candidate in ipairs(source.items) do
	if candidate.from == "aai-foliax-loader" then merge = candidate end
end
check(merge and merge.to == "aai-obsidiax-turbo-loader" and merge.target_mod == "obsidiax"
	and merge.migration == "merged-dupes-pass2-loaders.json", "the item merge must use Obsidiax and its new migration")
local expected_migration = [=[{
  "entity": [
    ["aai-foliax-loader", "aai-obsidiax-turbo-loader"]
  ],
  "item": [
    ["aai-foliax-loader", "aai-obsidiax-turbo-loader"]
  ]
}
]=]
check(read("migrations/merged-dupes-pass2-loaders.json") == expected_migration,
	"the new loader migration must contain only entity and item mappings")

local loader_recipe_decision = source.recipes["aai-foliax-loader"]
check(loader_recipe_decision and loader_recipe_decision.when_mod == "foliax"
	and loader_recipe_decision.when_from == "aai-foliax-loader" and loader_recipe_decision.decision == "keep",
	"the Foliax loader recipe must remain available")
local locale_records = {
	{"locale/ru/distinct-names.cfg", "Штучный турбо-погрузчик с вечным двигателем"},
	{"locale/en/distinct-names.cfg", "Turbo unstacked loader with perpetual motor"},
}
for _, record in ipairs(locale_records) do
	check(read(record[1]):find("aai-foliax-loader=" .. record[2], 1, true) ~= nil,
		"the loader recipe name is missing from " .. record[1])
end

local balance = require("prototypes.balance.Obsidiax.foliax_loader_merge")
local function world()
	local probabilities = {0.2, 0.1}
	return {
		["loader-1x1"] = {
			["aai-foliax-loader"] = {name = "aai-foliax-loader", max_health = 10, speed = 0.125, next_upgrade = "aai-fast-loader"},
			["aai-obsidiax-turbo-loader"] = {name = "aai-obsidiax-turbo-loader"},
			["aai-obsidiax-superior-loader"] = {name = "aai-obsidiax-superior-loader"},
		},
		item = { ["aai-foliax-loader"] = {}, ["aai-obsidiax-turbo-loader"] = {} },
		recipe = {
			["aai-foliax-loader"] = {results = {{type = "item", name = "aai-foliax-loader", amount = 1}},
				categories = {"foliax"}, surface_conditions = {{property = "arcane-botany", min = 100}}, enabled = false},
			["scrap-recycling-basic"] = {results = {{type = "item", name = "aai-foliax-loader", amount = 1, independent_probability = probabilities[1]}}},
			["scrap-recycling-advanced"] = {results = {{type = "item", name = "aai-foliax-loader", amount = 1, independent_probability = probabilities[2]}}},
			["scrap-recycling-final"] = {results = {{type = "item", name = "aai-foliax-loader", amount = 1}}},
			["aai-foliax-loader-recycling"] = {enabled = true},
			["aai-obsidiax-turbo-loader-recycling"] = {ingredients = {}, results = {{name = "iron-plate"}}},
			["aai-obsidiax-superior-loader"] = {ingredients = {{type = "item", name = "aai-obsidiax-turbo-loader", amount = 1}}},
		},
	}
end

mods = {foliax = true, obsidiax = true, ["aai-loaders"] = true}
data = {raw = world()}
local raw = data.raw
balance.data_final_fixes()
local owner = raw["loader-1x1"]["aai-obsidiax-turbo-loader"]
check(owner.max_health == 300 and owner.speed == 0.125 and owner.energy_per_item == "9kJ" and owner.filter_count == 5,
	"the turbo loader must keep the approved Obsidiax stats")
check(raw["loader-1x1"]["aai-foliax-loader"].hidden
	and raw["loader-1x1"]["aai-foliax-loader"].next_upgrade == nil,
	"the Foliax loader entity must be hidden")
check(raw.recipe["aai-foliax-loader"].results[1].name == "aai-obsidiax-turbo-loader"
	and raw.recipe["aai-foliax-loader"].categories[1] == "foliax"
	and raw.recipe["aai-foliax-loader"].surface_conditions[1].min == 100
	and raw.recipe["aai-foliax-loader"].enabled == false,
	"the Foliax recipe must retain its category, condition and unlock state while producing the owner")
check(raw.recipe["scrap-recycling-basic"].results[1].name == "aai-obsidiax-turbo-loader"
	and raw.recipe["scrap-recycling-basic"].results[1].independent_probability == 0.2
	and raw.recipe["scrap-recycling-advanced"].results[1].independent_probability == 0.1
	and raw.recipe["scrap-recycling-final"].results[1].name == "aai-obsidiax-turbo-loader",
	"the scrap recipes must produce the common loader without changing their chances")
local recycling = raw.recipe["aai-obsidiax-turbo-loader-recycling"]
check(#recycling.ingredients == 1 and recycling.ingredients[1].name == "aai-obsidiax-turbo-loader"
	and #recycling.results == 1 and recycling.results[1].name == "aai-obsidiax-turbo-loader"
	and recycling.results[1].independent_probability == 0.25 and recycling.allow_productivity == false,
	"the owner recycling recipe must return one loader at 25 percent without productivity or extra components")
check(raw.recipe["aai-foliax-loader-recycling"].hidden
	and raw.recipe["aai-foliax-loader-recycling"].enabled == false,
	"the Foliax recycling route must be hidden")
check(raw.recipe["aai-obsidiax-superior-loader"].ingredients[1].name == "aai-obsidiax-turbo-loader",
	"the existing superior loader recipe must remain unchanged")

mods = {foliax = true, obsidiax = true}
data = {raw = world()}
balance.data_final_fixes()
check(data.raw["loader-1x1"]["aai-foliax-loader"].hidden == nil
	and data.raw.recipe["aai-foliax-loader-recycling"].enabled == true,
	"without AAI Loaders, the Foliax definitions must retain their original state")

print("test_merged_dupes_pass2_c: ok (loaders)")
