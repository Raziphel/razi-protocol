---@diagnostic disable: missing-fields, lowercase-global, inject-field, param-type-mismatch, need-check-nil, assign-type-mismatch, undefined-field
-- BZ Tin switches every recipe pair X / X-separation by name; the pairs that are not its own follow research again.
package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(condition, message)
	if not condition then
		error(message, 2)
	end
end

local MODULE = "scripts.compatibility.bztin.separation_recipes"

local function unlock(recipe)
	return {type = "unlock-recipe", recipe = recipe}
end

local recipe_prototypes = {
	["kr-water"] = {enabled = false, subgroup = {name = "fluid-recipes"}},
	["kr-water-separation"] = {enabled = false, subgroup = {name = "fluid-recipes"}},
	["bronze-plate-recycling"] = {enabled = true, subgroup = {name = "recycling"}},
	["bronze-plate-recycling-separation"] = {enabled = false, subgroup = {name = "alloy-separation"}},
	["scripted"] = {enabled = false, subgroup = {name = "other"}},
	["scripted-separation"] = {enabled = false, subgroup = {name = "other"}},
	["lonely-separation"] = {enabled = false, subgroup = {name = "other"}},
}
rawset(_G, "prototypes", {
	recipe = recipe_prototypes,
	technology = {
		["kr-advanced-chemistry"] = {effects = {
			unlock("kr-water"), unlock("kr-water-separation"), {type = "nothing"},
		}},
		["alloy-separation"] = {effects = {unlock("bronze-plate-recycling-separation")}},
		["no-effects"] = {},
	},
})

local logs = {}
rawset(_G, "log", function(line) logs[#logs + 1] = line end)

-- What BZ Tin does for a force (bztin 2.1.16, control.lua:23-44).
local function bztin(force)
	local researched = force.technologies["alloy-separation"].researched
	for name, recipe in pairs(force.recipes) do
		local separation = force.recipes[name .. "-separation"]
		if separation then
			recipe.enabled = not researched
			separation.enabled = researched
		end
	end
end

local function new_force(chemistry, alloys)
	local recipes = {}
	for name, prototype in pairs(recipe_prototypes) do
		recipes[name] = {prototype = prototype, enabled = prototype.enabled}
	end
	return {
		name = "player",
		recipes = recipes,
		technologies = {
			["kr-advanced-chemistry"] = {name = "kr-advanced-chemistry", researched = chemistry},
			["alloy-separation"] = {name = "alloy-separation", researched = alloys},
		},
	}
end

local function load_module(mods)
	logs = {}
	rawset(_G, "script", {active_mods = mods})
	package.loaded[MODULE] = nil
	return require(MODULE)
end

local function state(force, name)
	return force.recipes[name].enabled
end

-- Chemistry done, alloys not: BZ Tin takes the separation away.
local module = load_module({bztin = "2.1.16"})
local force = new_force(true, false)
bztin(force)
check(not state(force, "kr-water-separation"), "the mock must lose the recipe without the fix")
module.restore(force)
check(state(force, "kr-water-separation") and state(force, "kr-water"), "both water recipes follow kr-advanced-chemistry")
check(#logs == 1 and logs[1]:find("kr-water-separation", 1, true) ~= nil, "each change is logged")
check(state(force, "bronze-plate-recycling") and not state(force, "bronze-plate-recycling-separation"),
	"the pairs of BZ Tin stay as BZ Tin sets them")
check(state(force, "scripted") and not state(force, "scripted-separation"),
	"a recipe that no technology unlocks is left alone")
module.restore(force)
check(#logs == 1, "a second pass changes nothing")

-- Chemistry done, alloys done: BZ Tin takes kr-water away.
force = new_force(true, true)
bztin(force)
check(not state(force, "kr-water"), "the mock must lose kr-water without the fix")
module.on_research({research = {name = "kr-advanced-chemistry", force = force}})
check(not state(force, "kr-water"), "another research does not run the pass")
module.on_research({research = {name = "alloy-separation", force = force}})
check(state(force, "kr-water") and state(force, "kr-water-separation"), "alloy-separation leaves both water recipes")
check(not state(force, "bronze-plate-recycling") and state(force, "bronze-plate-recycling-separation"),
	"alloy separation itself works")

-- No chemistry: BZ Tin must not give recipes away.
force = new_force(false, false)
bztin(force)
rawset(_G, "game", {forces = {player = force}})
module.restore_all()
check(not state(force, "kr-water") and not state(force, "kr-water-separation"), "nothing is unlocked without research")

-- Without BZ Tin nothing is touched.
module = load_module({})
force = new_force(true, false)
bztin(force)
module.restore(force)
check(not state(force, "kr-water-separation") and #logs == 0, "without BZ Tin the module does nothing")

-- BZ Tin without its technology does nothing itself (control.lua:24).
module = load_module({bztin = "2.1.16"})
force = new_force(true, false)
force.technologies["alloy-separation"] = nil
module.restore(force)
check(not state(force, "kr-water-separation") and #logs == 0, "without the marker technology the module does nothing")

print("test_bztin_separation_recipes: ok")
