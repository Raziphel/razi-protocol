package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(ok, message)
	if not ok then
		error(message, 2)
	end
end

local logs = {}
rawset(_G, "log", function(message)
	logs[#logs + 1] = message
end)

local fix = require("prototypes.fixes.common.dead_recipes")

local function unlock(recipe)
	return {type = "unlock-recipe", recipe = recipe}
end

local recipes = {
	["orphan-recipe"] = {enabled = false},
	["opened-recipe"] = {enabled = false},
	["hidden-tech-recipe"] = {enabled = false},
	["fixed-recipe"] = {enabled = false},
	["s6x-entropic-conjuration-test"] = {enabled = false},
	["example-enhanced"] = {enabled = false},
	["cerys-repair"] = {enabled = false, category = "cerys-no-machine"},
	["guilt-science-pack"] = {enabled = false},
	["resignation-science-pack"] = {enabled = false},
	["linox-item_linox-science-pack"] = {enabled = false},
	["uranium-rounds-magazine"] = {enabled = false},
	["kr-imersite-rounds-magazine"] = {enabled = false},
	["already-hidden"] = {enabled = false, hidden = true},
	["enabled-recipe"] = {enabled = true},
	["unrelated-tool"] = {enabled = false},
}
local tools = {
	["guilt-science-pack"] = {},
	["resignation-science-pack"] = {},
	["linox-item_linox-science-pack"] = {},
	["unrelated-tool"] = {},
}
local technologies = {
	visible = {effects = {unlock("opened-recipe"), unlock("unrelated-tool")}},
	-- Hidden technologies still unlock their recipes for the purpose of finding an orphan.
	hidden = {hidden = true, effects = {unlock("hidden-tech-recipe")}},
}
rawset(_G, "data", {raw = {
	recipe = recipes,
	tool = tools,
	technology = technologies,
	["assembling-machine"] = {fixed = {fixed_recipe = "fixed-recipe"}},
}})

fix.data_final_fixes()

check(recipes["orphan-recipe"].hidden == true, "an orphan recipe is hidden")
check(recipes["opened-recipe"].hidden == nil, "a recipe opened by a visible technology stays visible")
check(recipes["hidden-tech-recipe"].hidden == nil, "an unlock by a hidden technology still counts")
check(recipes["fixed-recipe"].hidden == nil, "a fixed recipe stays visible")
check(recipes["s6x-entropic-conjuration-test"].hidden == nil, "s6x recipes are excluded")
check(recipes["example-enhanced"].hidden == nil, "enhanced recipes are excluded")
check(recipes["cerys-repair"].hidden == nil, "cerys-no-machine recipes are excluded")
check(recipes["already-hidden"].hidden == true, "already hidden recipes stay hidden")
check(recipes["enabled-recipe"].hidden == nil, "enabled recipes are untouched")

for _, name in ipairs({"guilt-science-pack", "resignation-science-pack", "linox-item_linox-science-pack"}) do
	check(rawget(recipes[name], "hidden") == true, name .. " recipe is hidden")
	check(rawget(tools[name], "hidden") == true, name .. " tool is hidden with its recipe")
end
check(recipes["uranium-rounds-magazine"].hidden == true, "orphan uranium rounds recipe is hidden")
check(recipes["kr-imersite-rounds-magazine"].hidden == true, "orphan imersite rounds recipe is hidden")
check(rawget(tools["unrelated-tool"], "hidden") == nil, "a tool with a recipe opened by a technology stays visible")
check(#logs == 9, "each hidden recipe and science pack tool is logged")

fix.data_final_fixes()
check(#logs == 9, "the pass is idempotent")

rawset(_G, "data", {raw = {technology = {}}})
fix.data_final_fixes()

print("test_mod_fixes_dead_recipes: ok")
