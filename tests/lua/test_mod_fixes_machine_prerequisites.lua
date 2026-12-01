---@diagnostic disable: missing-fields
package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(condition, message)
	if not condition then
		error(message, 2)
	end
end

local logs = {}
rawset(_G, "log", function(line)
	logs[#logs + 1] = line
end)

local fix = require("prototypes.fixes.common.machine_prerequisites")

local function count(list, value)
	local found = 0
	for _, entry in ipairs(list or {}) do
		if entry == value then
			found = found + 1
		end
	end
	return found
end

local technologies = {
	["electromagnetic-plant"] = {
		prerequisites = {"holmium-processing", "cycle-tech"},
		effects = {{type = "unlock-recipe", recipe = "electromagnetic-recipe"}},
	},
	["cryogenic-plant"] = {prerequisites = {"aquilo-discovery"}},
	["holmium-processing"] = {},
	["aquilo-discovery"] = {},
	["alpha-electromagnetic-tech"] = {effects = {
		{type = "unlock-recipe", recipe = "electromagnetic-recipe"},
		{type = "unlock-recipe", recipe = "ferrum-recipe"},
	}},
	["cryogenic-tech"] = {effects = {{type = "unlock-recipe", recipe = "cryogenic-recipe"}}},
	["mixed-tech"] = {effects = {
		{type = "unlock-recipe", recipe = "electromagnetic-recipe"},
		{type = "unlock-recipe", recipe = "crafting-recipe"},
	}},
	["mixed-category-tech"] = {effects = {{type = "unlock-recipe", recipe = "mixed-category-recipe"}}},
	["parent-tech"] = {effects = {{type = "unlock-recipe", recipe = "electromagnetic-recipe"}}},
	["z-child-tech"] = {prerequisites = {"parent-tech"}, effects = {{type = "unlock-recipe", recipe = "ferrum-recipe"}}},
	["hidden-tech"] = {hidden = true, effects = {{type = "unlock-recipe", recipe = "electromagnetic-recipe"}}},
	["missing-machine-tech"] = {effects = {{type = "unlock-recipe", recipe = "missing-recipe"}}},
	["cycle-tech"] = {effects = {{type = "unlock-recipe", recipe = "electromagnetic-recipe"}}},
}

rawset(_G, "data", {raw = {
	technology = technologies,
	recipe = {
		["electromagnetic-recipe"] = {category = "electromagnetics"},
		["ferrum-recipe"] = {category = "ferrum-fabrication"},
		["cryogenic-recipe"] = {categories = {"cryogenics"}},
		["crafting-recipe"] = {category = "crafting"},
		["mixed-category-recipe"] = {categories = {"electromagnetics", "crafting"}},
		["missing-machine-recipe"] = {category = "cryogenics"},
	},
}})

fix.data_final_fixes()

check(count(technologies["alpha-electromagnetic-tech"].prerequisites, "electromagnetic-plant") == 1,
	"A technology whose recipes use both electromagnetic categories requires the electromagnetic plant")
check(count(technologies["cryogenic-tech"].prerequisites, "cryogenic-plant") == 1,
	"A cryogenics recipe requires the cryogenic plant")
check(count(technologies["parent-tech"].prerequisites, "electromagnetic-plant") == 1,
	"The parent technology receives the electromagnetic plant prerequisite")
check(count(technologies["z-child-tech"].prerequisites, "electromagnetic-plant") == 0,
	"A machine prerequisite inherited through an ancestor is not added directly")
check(count(technologies["mixed-tech"].prerequisites, "electromagnetic-plant") == 0,
	"A technology with a recipe for another machine is left alone")
check(count(technologies["mixed-category-tech"].prerequisites, "electromagnetic-plant") == 0,
	"A recipe that has another crafting category is left alone")
check(count(technologies["electromagnetic-plant"].prerequisites, "electromagnetic-plant") == 0,
	"The machine technology itself is not changed")
check(count(technologies["hidden-tech"].prerequisites, "electromagnetic-plant") == 0,
	"A hidden technology is not changed")
check(count(technologies["missing-machine-tech"].prerequisites, "cryogenic-plant") == 0,
	"An unlock with a missing recipe is left alone")
check(count(technologies["cycle-tech"].prerequisites, "electromagnetic-plant") == 0,
	"A machine prerequisite that would create a cycle is skipped")
check(#logs == 4 and logs[1]:find("^razi%-protocol: ") and logs[3]:find("prerequisite cycle", 1, true),
	"Changes and the skipped cycle are logged")

local log_count = #logs
fix.data_final_fixes()
check(count(technologies["alpha-electromagnetic-tech"].prerequisites, "electromagnetic-plant") == 1
	and count(technologies["cryogenic-tech"].prerequisites, "cryogenic-plant") == 1,
	"A second run does not duplicate prerequisites")
check(#logs == log_count + 1, "Only the unchanged cycle is logged again")

rawset(_G, "data", {raw = {technology = {}, recipe = {}}})
fix.data_final_fixes()

local missing_machine = {
	["needs-cryogenic-plant"] = {effects = {{type = "unlock-recipe", recipe = "cryogenic-recipe"}}},
}
rawset(_G, "data", {raw = {
	technology = missing_machine,
	recipe = { ["cryogenic-recipe"] = {category = "cryogenics"} },
}})
fix.data_final_fixes()
check(count(missing_machine["needs-cryogenic-plant"].prerequisites, "cryogenic-plant") == 0,
	"A missing machine technology is not added")

print("test_mod_fixes_machine_prerequisites: ok")
