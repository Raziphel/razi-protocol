-- Muluna space telescope research balance on mocked data.raw.
package.path = "./?.lua;./?/init.lua;" .. package.path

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
	for key, entry in pairs(value) do
		copy[deep_copy(key)] = deep_copy(entry)
	end
	return copy
end

local function deep_equal(left, right)
	if type(left) ~= type(right) then
		return false
	end
	if type(left) ~= "table" then
		return left == right
	end

	for key, value in pairs(left) do
		if not deep_equal(value, right[key]) then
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

local function make_telescope(ingredients)
	return {
		unit = {ingredients = ingredients, count = 3000, time = 30},
		prerequisites = {"promethium-science-pack", "space-science-pack", "utility-science-pack"}
	}
end

local log_messages = {}
rawset(_G, "log", function(message)
	log_messages[#log_messages + 1] = message
end)

local module = require("prototypes.balance.planet-muluna.space_telescope_cost")

-- Five existing packs are replaced with one Deep Space card; unrelated technology fields stay intact.
local telescope = make_telescope({
	{"pack-a", 1}, {"pack-b", 1}, {"pack-c", 1}, {"pack-d", 1}, {"pack-e", 1}
})
local prerequisites = deep_copy(telescope.prerequisites)
rawset(_G, "data", {raw = {
	technology = {["muluna-space-telescope"] = telescope},
	tool = {["deep-space-tech-card"] = {type = "tool", name = "deep-space-tech-card"}}
}})
log_messages = {}
module.data_final_fixes()
check(#telescope.unit.ingredients == 1, "telescope must have one research ingredient")
check(telescope.unit.ingredients[1][1] == "deep-space-tech-card" and telescope.unit.ingredients[1][2] == 1,
	"telescope must cost one Deep Space card per unit")
check(telescope.unit.count == 1250, "telescope research count must be 1250")
check(telescope.unit.time == 60, "telescope research time must remain 60")
local current_prerequisites = telescope.prerequisites
check(deep_equal(current_prerequisites, prerequisites), "telescope prerequisites must remain unchanged")
check(#log_messages == 1 and log_messages[1]:find("muluna%-space%-telescope")
	and log_messages[1]:find("in place of 5 packs"), "successful call must log the telescope and old pack count")

-- Formula-based units are converted to the fixed count as well.
telescope = make_telescope({{"pack-a", 1}})
telescope.unit.count_formula = "1000 * L"
rawset(_G, "data", {raw = {
	technology = {["muluna-space-telescope"] = telescope},
	tool = {["deep-space-tech-card"] = {type = "tool", name = "deep-space-tech-card"}}
}})
module.data_final_fixes()
check(telescope.unit.count_formula == nil and telescope.unit.count == 1250,
	"count_formula must be cleared when the fixed count is set")

local function unchanged(telescope_under_test, raw, message)
	local old_unit = telescope_under_test.unit
	local old_ingredients = old_unit and deep_copy(old_unit.ingredients)
	local old_count = old_unit and old_unit.count
	local old_time = old_unit and old_unit.time
	local old_prerequisites = deep_copy(telescope_under_test.prerequisites)
	rawset(_G, "data", {raw = raw})
	module.data_final_fixes()
	check(telescope_under_test.unit == old_unit, message .. ": unit changed")
	if old_unit then
		check(deep_equal(old_unit.ingredients, old_ingredients) and old_unit.count == old_count and old_unit.time == old_time,
			message .. ": research cost changed")
	end
	check(deep_equal(telescope_under_test.prerequisites, old_prerequisites), message .. ": prerequisites changed")
end

-- Missing card item and missing tool table both leave the technology untouched.
telescope = make_telescope({{"pack-a", 1}})
unchanged(telescope, {technology = {["muluna-space-telescope"] = telescope}, tool = {}},
	"missing Deep Space card")
telescope = make_telescope({{"pack-a", 1}})
unchanged(telescope, {technology = {["muluna-space-telescope"] = telescope}}, "missing tool table")

-- Missing unit or technology are harmless.
telescope = {prerequisites = {"promethium-science-pack"}}
unchanged(telescope, {
	technology = {["muluna-space-telescope"] = telescope},
	tool = {["deep-space-tech-card"] = {type = "tool", name = "deep-space-tech-card"}}
}, "missing research unit")
rawset(_G, "data", {raw = {
	technology = {},
	tool = {["deep-space-tech-card"] = {type = "tool", name = "deep-space-tech-card"}}
}})
module.data_final_fixes()

print("test_muluna_space_telescope_cost: ok")
