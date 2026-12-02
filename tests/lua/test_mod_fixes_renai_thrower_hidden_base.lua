---@diagnostic disable: missing-fields, need-check-nil, inject-field
-- Renai throwers of inserters that are hidden or that no visible recipe makes are hidden and leave RTThrowerTime;
-- throwers of craftable inserters stay when razi keeps them (the six base inserters), on a mocked data.raw.
-- Run from the mod root with the library bootstrap: tests/run.sh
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

local fix = require("prototypes.fixes.RenaiTransportation.thrower_hidden_base")

local function thrower(item, enabled)
	return {
		enabled = enabled or false,
		ingredients = { { type = "item", name = item, amount = 1 }, { type = "item", name = "copper-cable", amount = 4 } },
		results = { { type = "item", name = "RTThrower-" .. item .. "-Item", amount = 1 } },
	}
end

local NAMES = { "inserter", "fast-inserter", "bioluminescent-heat-inserter", "stack-inserter", "kr-superior-inserter" }
local recipes = {
	["inserter"] = { results = { { type = "item", name = "inserter", amount = 1 } } },
	["fast-inserter"] = { results = { { type = "item", name = "fast-inserter", amount = 1 } } },
	-- craftable, but not one of the inserters razi keeps throwers for
	["kr-superior-inserter"] = { results = { { type = "item", name = "kr-superior-inserter", amount = 1 } } },
	-- recycling gives the inserter back, but does not make it
	["stack-inserter-recycling"] = { categories = { "recycling" },
		results = { { type = "item", name = "stack-inserter", amount = 1 } } },
}
local items = {
	["bioluminescent-heat-inserter"] = { hidden = true, place_result = "bioluminescent-heat-inserter" },
}
local inserters = {}
local effects = {}
for _, name in ipairs(NAMES) do
	recipes["RTThrower-" .. name .. "-Recipe"] = thrower(name, name == "inserter")
	items["RTThrower-" .. name .. "-Item"] = { name = "RTThrower-" .. name .. "-Item", place_result = "RTThrower-" .. name }
	inserters["RTThrower-" .. name] = { name = "RTThrower-" .. name }
	if name ~= "inserter" then
		effects[#effects + 1] = { type = "unlock-recipe", recipe = "RTThrower-" .. name .. "-Recipe" }
	end
end
inserters["RTThrower-fast-inserter"].next_upgrade = "RTThrower-stack-inserter"
inserters["RTThrower-inserter"].next_upgrade = "RTThrower-kr-superior-inserter"
local technology = { effects = effects }

rawset(_G, "mods", {})
rawset(_G, "data", { raw = { recipe = recipes, item = items, inserter = inserters, technology = { RTThrowerTime = technology } } })
fix.data_final_fixes()
check(#logs == 0, "Without RenaiTransportation nothing changes")

rawset(_G, "mods", { RenaiTransportation = "2.3.5" })
fix.data_final_fixes()

for _, name in ipairs({ "bioluminescent-heat-inserter", "stack-inserter", "kr-superior-inserter" }) do
	local recipe = recipes["RTThrower-" .. name .. "-Recipe"] --[[@as table]]
	check(recipe.hidden == true and recipe.enabled == false, "The thrower recipe of " .. name .. " is hidden")
	check(items["RTThrower-" .. name .. "-Item"].hidden == true, "Its item is hidden")
	check(inserters["RTThrower-" .. name].hidden_in_factoriopedia == true, "Its entity leaves Factoriopedia")
end
for _, name in ipairs({ "inserter", "fast-inserter" }) do
	check(not recipes["RTThrower-" .. name .. "-Recipe"].hidden, "The thrower of a craftable " .. name .. " stays")
	check(items["RTThrower-" .. name .. "-Item"].hidden == nil, "Its item stays visible")
end
check((recipes["RTThrower-inserter-Recipe"] --[[@as table]]).enabled == true, "The thrower Renai enables at start stays enabled")
check(#technology.effects == 1 and technology.effects[1].recipe == "RTThrower-fast-inserter-Recipe",
	"RTThrowerTime keeps only the unlock of the craftable thrower")
check(inserters["RTThrower-fast-inserter"].next_upgrade == nil, "Nothing upgrades into a hidden thrower")
check(inserters["RTThrower-inserter"].next_upgrade == nil, "Nothing upgrades into a thrower razi does not keep")
local kept_log = false
for _, line in ipairs(logs) do
	kept_log = kept_log or line:find("RTThrower-kr-superior-inserter-Item is hidden, razi keeps only", 1, true) ~= nil
end
check(kept_log, "The hidden thrower of a craftable inserter says why")

local before = #logs
fix.data_final_fixes()
check(#logs == before, "A second run changes nothing")

print("thrower_hidden_base: ok")
