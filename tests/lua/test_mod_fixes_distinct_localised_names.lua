---@diagnostic disable: missing-fields
package.path = "./?.lua;./?/init.lua;" .. package.path
local support = require("tests.lua.loops_support")
local check = support.check
local names = require("prototypes.compatibility.common.distinct_localised_names")

local recipes = {
	["ei-gold-ingot"] = {},
	["ei-lead-ingot"] = {localised_name = {"recipe-name.keep"}},
	["ei-neodym-ingot"] = {},
	["foliax-holmium-powder"] = {},
	["plasma-molten-iron"] = {localised_name = {"recipe-name.iron-ore-melting"}},
	["plasma-molten-copper"] = {localised_name = {"recipe-name.wrong"}},
	["plasma-molten-aluminum"] = {localised_name = {"recipe-name.molten-aluminum"}},
}
local technologies = {
	["linox-technology_adding-pipeline_samarium"] = {localised_name = {"technology-name.linox-technology_adding-pipeline"}},
	["linox-technology_adding-pipeline_dysprosium"] = {localised_name = {"technology-name.wrong"}},
	["linox-technology_adding-pipeline_neodymium"] = {localised_name = {"technology-name.linox-technology_adding-pipeline"}},
	["linox-technology_adding-pipeline_erbium"] = {localised_name = {"technology-name.linox-technology_adding-pipeline"}},
}
support.logs = {}
rawset(_G, "data", {raw = {recipe = recipes, technology = technologies}})

names.data_final_fixes()
check(recipes["ei-gold-ingot"].localised_name[1] == "recipe-name.ei-gold-ingot", "Missing recipe name is assigned")
check(recipes["ei-lead-ingot"].localised_name[1] == "recipe-name.keep", "Existing recipe name is preserved")
check(recipes["plasma-molten-iron"].localised_name[1] == "recipe-name.plasma-molten-iron", "Expected plasma name is replaced")
check(recipes["plasma-molten-copper"].localised_name[1] == "recipe-name.wrong", "Unexpected plasma name is preserved")
check(technologies["linox-technology_adding-pipeline_samarium"].localised_name[1]
	== "technology-name.linox-technology_adding-pipeline_samarium", "Expected Linox name is replaced")
check(technologies["linox-technology_adding-pipeline_dysprosium"].localised_name[1] == "technology-name.wrong",
	"Unexpected Linox name is preserved")
check(#support.logs == 8, "Every changed prototype is logged")

names.data_final_fixes()
check(#support.logs == 8, "A second run makes no additional changes")

rawset(_G, "data", {raw = {}})
names.data_final_fixes()
print("Distinct prototype names: ok")
