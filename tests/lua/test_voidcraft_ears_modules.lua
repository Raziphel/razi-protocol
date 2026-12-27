---@diagnostic disable: missing-fields, need-check-nil, inject-field
package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(ok, message)
	if not ok then error(message, 2) end
end

local names = {
	"s6x-voidworks", "s6x-voidworks-adv", "s6x-voidworks-top",
	"s6x-scriptorium", "s6x-prismixer", "s6x-prismelter",
}
---@type table<string, {name: string, crafting_categories: string[], allowed_module_categories: string[]}>
local originals, variants = {}, {}
for _, name in ipairs(names) do
	originals[name] = {
		name = name,
		crafting_categories = {"voidworks-common"},
		allowed_module_categories = {"speed", "voidcraft-speed", "voidcraft-eff"},
	}
	variants["harene-infused-" .. name] = {
		name = "harene-infused-" .. name,
		crafting_categories = {"voidworks-common"},
		allowed_module_categories = {"speed"},
	}
end
variants["harene-infused-unrelated-machine"] = {
	name = "harene-infused-unrelated-machine",
	crafting_categories = {"crafting"},
	allowed_module_categories = {"speed"},
}

local logs = {}
rawset(_G, "data", {raw = { ["assembling-machine"] = originals }})
rawset(_G, "log", function(line) logs[#logs + 1] = line end)
local fix = require("prototypes.fixes.Voidcraft.ears_modules")
data.raw["assembling-machine"] = {}
for name, prototype in pairs(originals) do rawset(data.raw["assembling-machine"], name, prototype) end
for name, prototype in pairs(variants) do rawset(data.raw["assembling-machine"], name, prototype) end

fix.data_final_fixes()
check(#logs == #names, "Each incomplete Voidcraft E.A.R.S. copy logs once")
for _, name in ipairs(names) do
	local original = originals[name]
	local variant = variants["harene-infused-" .. name]
	check(#variant.allowed_module_categories == #original.allowed_module_categories,
		name .. " E.A.R.S. copy takes all original module categories")
	for index, category in ipairs(original.allowed_module_categories) do
		check(variant.allowed_module_categories[index] == category, name .. " category " .. category .. " is copied")
	end
end
check(#variants["harene-infused-unrelated-machine"].allowed_module_categories == 1,
	"unlisted E.A.R.S. machines are unchanged")
fix.data_final_fixes()
check(#logs == #names, "already-correct E.A.R.S. prototypes do not log again")

rawset(_G, "data", {raw = { ["assembling-machine"] = {} }})
fix.data_final_fixes()
check(#logs == #names, "missing prototypes are left alone")
print("PASS test_voidcraft_ears_modules")
