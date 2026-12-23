---@diagnostic disable: missing-fields, need-check-nil, inject-field
-- Eneas enables every recycling recipe, including ones opened by a technology: moon-eneas_1.0.10/prototypes/patches/tech.lua:19-33.
-- Run from the mod root with the library bootstrap: tests/run.sh
package.path = "./?.lua;./?/init.lua;" .. package.path

---@param condition boolean
---@param message string
local function check(condition, message)
	if not condition then
		error(message, 2)
	end
end

local logs = {}
rawset(_G, "log", function(line)
	logs[#logs + 1] = line
end)

local fix = require("prototypes.fixes.moon-eneas.recycling_enabled")
local names = {
	"rabbasca-rampant-imagination",
	"rabbasca-warp-pylon-recycling",
	"solder-recycling-separation",
	"zircaloy-4-recycling-separation",
	"lead-lithium-eutectic-recycling-separation",
	"advanced-processing-unit-recycling",
}
local recipes = {}
local technologies = {}
for index, name in ipairs(names) do
	recipes[name] = {name = name, enabled = true}
	if index == 1 then
		recipes[name].category = "recycling"
	else
		recipes[name].categories = {"recycling"}
	end
	technologies["visible-tech-" .. index] = {
		effects = {{type = "unlock-recipe", recipe = name}},
	}
end
recipes["hidden-recipe"] = {name = "hidden-recipe", categories = {"recycling"}, hidden = true, enabled = true}
recipes["hidden-visible-unlock"] = {name = "hidden-visible-unlock", category = "recycling", hidden = true, enabled = true}
recipes["without-technology"] = {name = "without-technology", category = "recycling", enabled = true}
recipes["hidden-technology-recipe"] = {name = "hidden-technology-recipe", category = "recycling", enabled = true}
recipes["hidden-effect-recipe"] = {name = "hidden-effect-recipe", category = "recycling", enabled = true}
recipes["closed-recipe"] = {name = "closed-recipe", category = "recycling", enabled = false}
recipes["old-hand-crafting-rule"] = {
	name = "old-hand-crafting-rule", categories = {"recycling", "hand-crafting"}, enabled = true,
}
technologies.hidden = {hidden = true, effects = {{type = "unlock-recipe", recipe = "hidden-technology-recipe"}}}
technologies["hidden-effect-tech"] = {
	effects = {{type = "unlock-recipe", recipe = "hidden-effect-recipe", hidden = true}},
}
technologies["visible-hidden-recipe-tech"] = {
	effects = {{type = "unlock-recipe", recipe = "hidden-visible-unlock"}},
}
technologies["old-rule-tech"] = {
	hidden = true, effects = {{type = "unlock-recipe", recipe = "old-hand-crafting-rule", hidden = true}},
}
rawset(_G, "data", {raw = {recipe = recipes, technology = technologies}})

fix.data_final_fixes()
for _, name in ipairs(names) do
	check(recipes[name].enabled == false, name .. " should be disabled until its visible technology")
end
check(recipes["hidden-recipe"].enabled == true, "A hidden recipe is left alone")
check(recipes["hidden-visible-unlock"].enabled == true, "A hidden recipe with a visible unlock is left alone")
check(recipes["without-technology"].enabled == true, "A recipe without an unlock technology is left alone")
check(recipes["hidden-technology-recipe"].enabled == true, "A recipe opened only by a hidden technology is left alone")
check(recipes["hidden-effect-recipe"].enabled == true, "A recipe opened only by a hidden effect is left alone")
check(recipes["closed-recipe"].enabled == false, "A disabled recipe stays disabled")
check(recipes["old-hand-crafting-rule"].enabled == false, "The original hand-crafting rule is preserved")
check(#logs == 7, "Every changed recipe is logged exactly once")

print("test_mod_fixes_eneas_recycling_enabled: ok")
