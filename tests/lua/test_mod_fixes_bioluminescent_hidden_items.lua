---@diagnostic disable: missing-fields, need-check-nil, inject-field
-- Items of bioluminescent copies that no visible recipe makes are hidden, and no next_upgrade leads from or into them;
-- copies with a visible recipe stay, on a mocked data.raw.
-- Run from the mod root with the library bootstrap: tests/run.sh
package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(ok, message)
	if not ok then
		error(message, 2)
	end
end

local logs = {}
rawset(_G, "log", function(line)
	logs[#logs + 1] = line
end)

local copies = require("prototypes.fixes.tenebris-prime.bioluminescent_copies")

rawset(_G, "data", {raw = {
	recipe = {
		["bioluminescent-inserter"] = {results = {{type = "item", name = "bioluminescent-inserter", amount = 1}}},
		["bioluminescent-foundry"] = {hidden = true, results = {{type = "item", name = "bioluminescent-foundry", amount = 1}}},
		["bioluminescent-foundry-mk2"] = {hidden = true},
	},
	item = {
		["bioluminescent-inserter"] = {place_result = "bioluminescent-inserter"},
		["bioluminescent-foundry"] = {place_result = "bioluminescent-foundry"},
		["bioluminescent-foundry-mk2"] = {place_result = "bioluminescent-foundry-mk2"},
	},
	inserter = {
		["bioluminescent-inserter"] = {bioluminescent = true},
	},
	["assembling-machine"] = {
		["bioluminescent-foundry"] = {bioluminescent = true, next_upgrade = "bioluminescent-foundry-mk2"},
		["bioluminescent-foundry-mk2"] = {bioluminescent = true},
		["other-machine"] = {next_upgrade = "bioluminescent-foundry"},
	},
}})

copies.hide_unmade_items()
raw = data.raw
check(raw.item["bioluminescent-inserter"].hidden == nil, "A copy a visible recipe makes keeps its item visible")
for _, name in ipairs({"bioluminescent-foundry", "bioluminescent-foundry-mk2"}) do
	check(raw.item[name].hidden == true and raw.item[name].hidden_in_factoriopedia == true,
		"The item of " .. name .. " is hidden")
end
check(raw["assembling-machine"]["bioluminescent-foundry"].next_upgrade == nil, "A hidden copy no longer upgrades")
check(raw["assembling-machine"]["other-machine"].next_upgrade == nil, "Nothing upgrades into a hidden copy")
check(raw["assembling-machine"]["bioluminescent-foundry"] ~= nil, "The entity itself stays")

local before = #logs
copies.hide_unmade_items()
check(#logs == before, "A second run changes nothing")

rawset(_G, "data", {raw = {
	recipe = {['make-biolu-miner'] = {results = {
		{type = "item", name = "bioluminescent-miner", amount = 1},
		{type = "item", name = "bioluminescent-miner", amount = 1},
	}}},
	item = {['bioluminescent-miner'] = {place_result = "bioluminescent-miner"}},
	['assembling-machine'] = {['bioluminescent-miner'] = {bioluminescent = true}},
}})
copies.hide_unmade_items()
local raw = data.raw
check(raw.item["bioluminescent-miner"].hidden == nil,
	"a visible recipe with repeated results still makes the copy's item")

print("bioluminescent hidden items: ok")
