---@diagnostic disable: missing-fields, need-check-nil, inject-field
-- The item copies of Tenebris Prime get the bioluminescent name, copies of hidden items leave Factoriopedia, and copies
-- of a feminine Russian name take the feminine template, on a mocked data.raw.
-- Run from the mod root with the library bootstrap:
--   LUA_INIT=@tests/lua/razi_lib_bootstrap.lua RAZI_LIB_PATH=<RaziLib> lua5.2 tests/lua/test_mod_fixes_bioluminescent_names.lua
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
-- table.deepcopy is a function of the game
rawset(table, "deepcopy", function(value)
	local function copy(item)
		if type(item) ~= "table" then
			return item
		end
		local result = {}
		for key, entry in pairs(item) do
			result[key] = copy(entry)
		end
		return result
	end
	return copy(value)
end)

package.loaded["prototypes.fixes.tenebris-prime.bioluminescent_genders"] = { ["foundry-x"] = "f", ["foundry-x-mode"] = "f" }
local fix = require("prototypes.fixes.tenebris-prime.bioluminescent_names")
local TEMPLATE = "entity-name.bioluminescent-entity"

local heat_name = { "", "Heat ", { "entity-name.inserter" } }
local items = {
	["heat-inserter"] = { place_result = "heat-inserter", localised_name = heat_name },
	["bioluminescent-heat-inserter"] = { place_result = "bioluminescent-heat-inserter",
		localised_name = table.deepcopy(heat_name) },
	-- no localised_name of its own: the item takes the name of the bioluminescent entity already
	["oil-refinery"] = { place_result = "oil-refinery" },
	["bioluminescent-oil-refinery"] = { place_result = "bioluminescent-oil-refinery" },
	-- renamed by another mod after the copy: not the base's name any more
	["crusher-2"] = { place_result = "crusher-2", localised_name = { "item-name.crusher-2" } },
	["bioluminescent-crusher-2"] = { place_result = "bioluminescent-crusher-2", localised_name = { "item-name.own" } },
	["flare-stack"] = { place_result = "flare-stack", hidden = true },
	["bioluminescent-flare-stack"] = { place_result = "bioluminescent-flare-stack" },
	-- a name that only starts like a copy and places no bioluminescent entity
	["bioluminescent-crystal"] = { localised_name = { "item-name.bioluminescent-crystal" } },
	["crystal"] = { localised_name = { "item-name.bioluminescent-crystal" } },
	["foundry-x"] = { place_result = "foundry-x", localised_name = { "entity-name.foundry-x" } },
	["bioluminescent-foundry-x"] = { place_result = "bioluminescent-foundry-x", localised_name = { "entity-name.foundry-x" } },
}
local assemblers = {
	["bioluminescent-foundry-x"] = { bioluminescent = true, localised_name = { TEMPLATE, { "entity-name.foundry-x" } } },
	-- another mod wraps the name of the copy
	["bioluminescent-foundry-x-mode"] = { localised_name = { "", { TEMPLATE, { "entity-name.foundry-x" } }, " (mode)" } },
	-- masculine: Tenebris' own template stays
	["bioluminescent-heat-inserter-x"] = { localised_name = { TEMPLATE, { "entity-name.inserter" } } },
}
local machines = {
	["bioluminescent-heat-inserter"] = { bioluminescent = true },
	["bioluminescent-oil-refinery"] = { bioluminescent = true },
	["bioluminescent-crusher-2"] = { bioluminescent = true },
	["bioluminescent-flare-stack"] = { bioluminescent = true },
}
rawset(_G, "mods", { ["tenebris-prime"] = "1.3.22" })
rawset(_G, "data", { raw = { item = items, inserter = machines, ["assembling-machine"] = assemblers } })
fix.data_final_fixes()

local renamed = items["bioluminescent-heat-inserter"].localised_name --[[@as table]]
check(renamed[1] == "entity-name.bioluminescent-entity" and (renamed[2] --[[@as table]])[2] == "Heat ",
	"A copy with the name of its base is named bioluminescent")
check(renamed[2] ~= items["heat-inserter"].localised_name, "The name of the base is copied, not shared")
check(items["heat-inserter"].localised_name == heat_name, "The base keeps its name")
check(items["bioluminescent-oil-refinery"].localised_name == nil, "A copy without a name of its own stays as it is")
check(items["bioluminescent-crusher-2"].localised_name[1] == "item-name.own", "A copy renamed since stays as it is")
check(items["bioluminescent-crystal"].localised_name[1] == "item-name.bioluminescent-crystal",
	"An item that is no copy stays as it is")
check(items["bioluminescent-flare-stack"].hidden_in_factoriopedia == true
	and machines["bioluminescent-flare-stack"].hidden_in_factoriopedia == true,
	"The copy of a hidden item leaves Factoriopedia with its entity")
check(machines["bioluminescent-heat-inserter"].hidden_in_factoriopedia == nil, "A copy of a visible item stays")
-- The gendered template is Russian only; other languages fall back to the Tenebris template.
local function feminine(name)
	return name[1] == "?" and name[2][1] == "razi-bioluminescent.f" and name[3][1] == TEMPLATE
		and name[2][2][1] == "entity-name.foundry-x" and name[3][2][1] == "entity-name.foundry-x"
end
check(feminine(items["bioluminescent-foundry-x"].localised_name),
	"The item copy of a feminine name takes the feminine template, with Tenebris' as the fallback")
check(feminine(assemblers["bioluminescent-foundry-x"].localised_name),
	"The entity copy of a feminine name takes the feminine template, with Tenebris' as the fallback")
check(feminine(assemblers["bioluminescent-foundry-x-mode"].localised_name[2] --[[@as table]]),
	"A wrapped name takes the feminine template inside")
check(assemblers["bioluminescent-heat-inserter-x"].localised_name[1] == TEMPLATE, "A masculine name keeps Tenebris' template")
check(#logs == 6, "Every change is logged")

-- A second pass finds nothing left to do.
fix.data_final_fixes()
check(#logs == 6, "A second pass changes nothing")

-- Without the mod nothing happens.
rawset(_G, "mods", {})
rawset(_G, "data", { raw = {} })
fix.data_final_fixes()

print("test_mod_fixes_bioluminescent_names: ok")
