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

-- usnr makes a visible synthesis recipe for every visible item (usnr_0.0.8/data-final-fixes.lua:293-320). The first pass
-- takes it for a source of the copy, hidden_targets removes it later, and the second pass hides the item.
rawset(_G, "mods", {usnr = "0.0.8"})
rawset(_G, "defines", {prototypes = {item = {item = true}}})
rawset(_G, "data", {raw = {
	recipe = {
		["bioluminescent-steel-furnace"] = {hidden = true, enabled = false, categories = {"bioinfusion"},
			results = {{type = "item", name = "bioluminescent-steel-furnace", amount = 1}}},
		["usnr_aperture_control_bioluminescent-steel-furnace"] = {categories = {"usnr_aperture_control_category"},
			main_product = "bioluminescent-steel-furnace",
			results = {{type = "item", name = "bioluminescent-steel-furnace", amount = 1}}},
	},
	item = {["bioluminescent-steel-furnace"] = {place_result = "bioluminescent-steel-furnace"}},
	furnace = {["bioluminescent-steel-furnace"] = {bioluminescent = true}},
	["assembling-machine"] = {
		["bioluminescent-planetaris-quartz-furnace"] = {bioluminescent = true, next_upgrade = "bioluminescent-steel-furnace"},
	},
}})
raw = data.raw
copies.hide_unmade_items()
check(raw.item["bioluminescent-steel-furnace"].hidden == nil, "the synthesis recipe counts as a source on the first pass")
require("prototypes.compatibility.usnr.hidden_targets").data_final_fixes()
check(raw.recipe["usnr_aperture_control_bioluminescent-steel-furnace"] == nil, "usnr must not make a copy whose recipe is hidden")
copies.hide_unmade_items()
check(raw.item["bioluminescent-steel-furnace"].hidden == true, "a copy only usnr made is hidden after its recipe is gone")
check(raw["assembling-machine"]["bioluminescent-planetaris-quartz-furnace"].next_upgrade == nil,
	"nothing upgrades into a copy only usnr made")

local file = assert(io.open("data-final-fixes.lua", "r"))
local stage = file:read("*a")
file:close()
local usnr_line = stage:find('\nrequire("prototypes.compatibility.usnr.hidden_targets").data_final_fixes()', 1, true)
local hide_line = stage:find('\nrequire("prototypes.fixes.tenebris-prime.bioluminescent_copies").hide_unmade_items()', 1, true)
check(usnr_line and hide_line and usnr_line < hide_line, "the copies are checked again after the usnr recipes are removed")

print("bioluminescent hidden items: ok")
