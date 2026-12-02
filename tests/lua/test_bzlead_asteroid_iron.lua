---@diagnostic disable: missing-fields, need-check-nil, inject-field, undefined-field
-- With BZ Lead and Crushing Industry the alternative metallic asteroid crushing is shown again
-- (compatibility/bzlead/asteroid_iron.lua) on a mocked data.raw.
package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(ok, message)
	if not ok then
		error(message, 2)
	end
end

local function run(mod_list, recipe)
	local logs = {}
	rawset(_G, "data", { raw = { recipe = { ["alternative-metallic-asteroid-crushing"] = recipe } } })
	rawset(_G, "mods", mod_list)
	rawset(_G, "log", function(message)
		logs[#logs + 1] = message
	end)
	package.loaded["prototypes.compatibility.bzlead.asteroid_iron"] = nil
	require("prototypes.compatibility.bzlead.asteroid_iron").data_final_fixes()
	return data.raw.recipe["alternative-metallic-asteroid-crushing"], logs
end

local all = { bzlead = "2.0.29", ["crushing-industry"] = "0.6.11", ["space-age"] = "2.1.25" }

local recipe, logs = run(all, { name = "alternative-metallic-asteroid-crushing", hidden = true })
check(recipe.hidden == nil, "the alternative stays hidden")
check(#logs == 1, "the change is not logged")

recipe, logs = run(all, { name = "alternative-metallic-asteroid-crushing" })
check(recipe.hidden == nil and #logs == 0, "a visible alternative is changed or logged")

recipe, logs = run({ bzlead = "2.0.29", ["space-age"] = "2.1.25" }, { name = "alternative-metallic-asteroid-crushing", hidden = true })
check(recipe.hidden == true and #logs == 0, "the alternative is shown without Crushing Industry")

recipe, logs = run({ ["crushing-industry"] = "0.6.11", ["space-age"] = "2.1.25" }, { name = "alternative-metallic-asteroid-crushing", hidden = true })
check(recipe.hidden == true and #logs == 0, "the alternative is shown without BZ Lead")

recipe, logs = run(all, nil)
check(recipe == nil and #logs == 0, "a missing recipe is created or logged")

rawset(_G, "data", { raw = {} })
require("prototypes.compatibility.bzlead.asteroid_iron").data_final_fixes()

print("test_bzlead_asteroid_iron: ok")
