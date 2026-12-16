---@diagnostic disable: lowercase-global, missing-fields
-- Ferrum resets technology recipe effects after Igrys restores its enriched recipes.
-- Run from the mod root with the library bootstrap: tests/run.sh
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

local igrys_enriched = require("scripts.compatibility.planet-ferrum.igrys_enriched")

local function recipe(enabled, productivity_bonus, enriched)
	return {
		enabled = enabled,
		productivity_bonus = productivity_bonus,
		prototype = {
			has_category = function(category)
				return enriched and category == "igrys-enriched-science-pack"
			end,
		},
	}
end

local function force(researched, recipes, has_technology)
	local technologies = {}
	if has_technology ~= false then
		technologies["igrys-science-enriching"] = { researched = researched }
	end
	return { technologies = technologies, recipes = recipes }
end

local function run(mods, forces)
	logs = {}
	rawset(_G, "script", { active_mods = mods })
	rawset(_G, "game", { forces = forces })
	igrys_enriched.on_configuration_changed()
	return logs
end

local base = recipe(true, 0.2, false)
local enriched = recipe(false, 0, true)
local logs_after_restore = run({ ["planet-ferrum"] = "0.1.6", Igrys = "1.5.41" }, {
	player = force(true, { ["science-pack"] = base, ["igrys-science-pack-enriched"] = enriched }),
})
check(enriched.enabled == true and enriched.productivity_bonus == 0.2,
	"Researched enrichment copies enabled and productivity from the base recipe")
check(#logs_after_restore == 1 and logs_after_restore[1]:find("razi-protocol:", 1, true),
	"Changed recipes are logged once")
logs_after_restore = run({ ["planet-ferrum"] = "0.1.6", Igrys = "1.5.41" }, {
	player = force(true, { ["science-pack"] = base, ["igrys-science-pack-enriched"] = enriched }),
})
check(#logs_after_restore == 0, "Recipes already in sync are not logged")

local locked = recipe(false, 0, true)
run({ ["planet-ferrum"] = "0.1.6", Igrys = "1.5.41" }, {
	player = force(false, { ["science-pack"] = base, ["igrys-science-pack-enriched"] = locked }),
})
check(locked.enabled == false and locked.productivity_bonus == 0, "Unresearched enrichment is left alone")

for _, mods in ipairs({ { Igrys = "1.5.41" }, { ["planet-ferrum"] = "0.1.6" }, {} }) do
	local untouched = recipe(false, 0, true)
	run(mods, {
		player = force(true, { ["science-pack"] = base, ["igrys-science-pack-enriched"] = untouched }),
	})
	check(untouched.enabled == false and untouched.productivity_bonus == 0, "Missing Ferrum or Igrys leaves recipes alone")
end

local without_technology = recipe(false, 0, true)
run({ ["planet-ferrum"] = "0.1.6", Igrys = "1.5.41" }, {
	player = force(true, { ["science-pack"] = base, ["igrys-science-pack-enriched"] = without_technology }, false),
})
check(without_technology.enabled == false and without_technology.productivity_bonus == 0,
	"A force without the enrichment technology is skipped")

local without_base = recipe(false, 0, true)
run({ ["planet-ferrum"] = "0.1.6", Igrys = "1.5.41" }, {
	player = force(true, { ["igrys-science-pack-enriched"] = without_base }),
})
check(without_base.enabled == false and without_base.productivity_bonus == 0, "An enriched recipe without a base is skipped")

local lifecycle_file = assert(io.open("scripts/events/lifecycle.lua", "r"))
local lifecycle_source = lifecycle_file:read("*a")
lifecycle_file:close()
check(lifecycle_source:find('require("scripts.compatibility.planet-ferrum.igrys_enriched")', 1, true),
	"The lifecycle loads the compatibility module")
local returned_position = lifecycle_source:find("returned_technologies.on_configuration_changed()", 1, true)
local igrys_position = lifecycle_source:find("igrys_enriched.on_configuration_changed()", 1, true)
check(returned_position and igrys_position and returned_position < igrys_position,
	"The compatibility handler runs after returned technologies")
check(lifecycle_source:find("-- Ferrum resets unlock effects after earlier mods restore their scripted recipe state.", 1, true),
	"The lifecycle call documents Ferrum's reset")

print("test_compat_ferrum_igrys_enriched: ok")
