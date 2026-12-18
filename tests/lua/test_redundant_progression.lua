---@diagnostic disable: missing-fields
package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(value, message)
	if not value then error(message, 2) end
end

local logs = {}
rawset(_G, "log", function(message) logs[#logs + 1] = message end)

local function logged(text)
	local count = 0
	for _, line in ipairs(logs) do
		if line:find(text, 1, true) then count = count + 1 end
	end
	return count
end

local setting_name = "razi-hide-redundant-assembler-tiers"
local progression = require("prototypes.compatibility.common.redundant_progression")

---@return any
local function fixture()
	logs = {}
	local raw = {
		["assembling-machine"] = {
			["planetaris-assembling-machine-4"] = {type = "assembling-machine"},
			["ao-assembling-machine-4"] = {type = "assembling-machine"},
		},
		item = {
			["planetaris-assembling-machine-4"] = {place_result = "planetaris-assembling-machine-4"},
			["ao-assembling-machine-4"] = {place_result = "ao-assembling-machine-4"},
		},
		recipe = {
			["planetaris-assembling-machine-4"] = {enabled = true},
			["ao-assembling-machine-4"] = {enabled = true},
			["promethium-transport-belt"] = {},
			["other-recipe"] = {},
		},
		technology = {
			["planetaris-automation-4"] = {effects = {
				{type = "unlock-recipe", recipe = "planetaris-assembling-machine-4"},
			}},
			["automation-4"] = {
				effects = {{type = "unlock-recipe", recipe = "ao-assembling-machine-4"}},
				prerequisites = {"planetaris-automation-4"},
			},
			["promethium-transport-belt"] = {
				effects = {{type = "unlock-recipe", recipe = "promethium-transport-belt"}},
				prerequisites = {"automation-4"},
			},
			["mixed-tech"] = {effects = {
				{type = "unlock-recipe", recipe = "ao-assembling-machine-4"},
				{type = "unlock-recipe", recipe = "other-recipe"},
			}},
			["mixed-child"] = {effects = {}, prerequisites = {"mixed-tech"}},
		},
	}
	rawset(_G, "data", {raw = raw})
	rawset(_G, "mods", { ["planetaris-hyarion"] = "1", LithiumBattery = "1" })
	rawset(_G, "settings", {startup = { [setting_name] = {value = true} }})
	return raw
end

local raw = fixture()
progression.data_final_fixes()

for _, name in ipairs({"automation-4", "planetaris-automation-4"}) do
	local technology = raw.technology[name]
	check(technology.hidden == true and technology.hidden_in_factoriopedia == true,
		"Technology " .. name .. " stayed visible")
	check(not technology.effects or #technology.effects == 0, "Technology " .. name .. " still has effects")
	check(logged("razi-protocol: technology " .. name .. " hidden: it only unlocked the hidden machine") == 1,
		"Expected one hidden-technology log for " .. name)
end

for _, name in ipairs({"planetaris-assembling-machine-4", "ao-assembling-machine-4"}) do
	local item = raw.item[name]
	local recipe = raw.recipe[name]
	check(item.hidden == true and item.hidden_in_factoriopedia == true, "Item " .. name .. " stayed visible")
	check(recipe.hidden == true and recipe.hidden_in_factoriopedia == true and recipe.enabled == false,
		"Recipe " .. name .. " stayed visible or enabled")
end

local belt = raw.technology["promethium-transport-belt"]
check(belt.hidden ~= true and belt.hidden_in_factoriopedia ~= true, "A dependent technology was hidden")
check(#belt.prerequisites == 1 and belt.prerequisites[1] == "automation-4",
	"The dependent technology's prerequisites changed")

local mixed = raw.technology["mixed-tech"]
check(mixed.hidden ~= true and mixed.hidden_in_factoriopedia ~= true, "A technology with another effect was hidden")
check(#mixed.effects == 1 and mixed.effects[1].recipe == "other-recipe",
	"The unrelated unlock effect was removed")

raw = fixture()
settings.startup[setting_name].value = false
progression.data_final_fixes()
for name, technology in pairs(raw.technology) do
	check(technology.hidden ~= true and technology.hidden_in_factoriopedia ~= true,
		"Technology " .. name .. " was hidden while the setting was off")
end
check(#logs == 0, "The disabled setting logged a change")

logs = {}
rawset(_G, "data", {raw = {technology = {}, recipe = {}}})
rawset(_G, "mods", { ["planetaris-hyarion"] = "1", LithiumBattery = "1" })
rawset(_G, "settings", {startup = { [setting_name] = {value = true} }})
progression.data_final_fixes()
check(#logs == 0, "The module logged without a redundant machine")

-- An upgrade target that no visible item of the listed item types places is cleared. A target of another type, or one
-- only a hidden item or an unlisted item type places, is handled as before.
logs = {}
raw = {
	["assembling-machine"] = {
		a1 = {next_upgrade = "a2"},
		a2 = {next_upgrade = "a3"},
		a3 = {next_upgrade = "a4"},
		a4 = {next_upgrade = "belt-2"},
		a5 = {next_upgrade = "a6"},
		a6 = {},
	},
	["transport-belt"] = {
		["belt-1"] = {next_upgrade = "belt-2"},
		["belt-2"] = {next_upgrade = "missing-belt"},
	},
	item = {
		a2 = {place_result = "a2"},
		["a3-hidden"] = {place_result = "a3", hidden = true},
		["a6-hidden"] = {place_result = "a6", hidden = true},
	},
	["item-with-entity-data"] = {a4 = {place_result = "a4", hidden = false}},
	tool = {["a6-tool"] = {place_result = "a6"}},
	["item-with-tags"] = {a3 = {place_result = "a3"}},
	["rail-planner"] = {["belt-2"] = {place_result = "belt-2", hidden = true}},
	technology = {},
	recipe = {},
}
rawset(_G, "data", {raw = raw})
rawset(_G, "mods", {})
progression.data_final_fixes()
local machines = raw["assembling-machine"]
check(machines.a1.next_upgrade == "a2", "an upgrade placed by a visible item was cleared")
check(machines.a2.next_upgrade == nil, "an upgrade placed only by a hidden or unlisted item was kept")
check(machines.a3.next_upgrade == "a4", "an upgrade placed by a visible item with entity data was cleared")
check(machines.a4.next_upgrade == "belt-2", "an upgrade to another entity type was cleared")
check(machines.a5.next_upgrade == "a6", "an upgrade placed by a visible tool was cleared")
check(raw["transport-belt"]["belt-1"].next_upgrade == nil, "a belt upgrade placed only by a hidden item was kept")
check(raw["transport-belt"]["belt-2"].next_upgrade == "missing-belt", "an upgrade to a missing entity was cleared")
check(#logs == 0, "clearing upgrades logged")

---@param has_aai boolean
---@return any
local function esi_fixture(has_aai)
	logs = {}
	local fixture_raw = {
		["assembling-machine"] = {
			["ei-burner-assembler"] = {type = "assembling-machine", next_upgrade = "assembling-machine-1"},
			["assembling-machine-1"] = {type = "assembling-machine"},
		},
		item = {
			["ei-burner-assembler"] = {place_result = "ei-burner-assembler"},
			["assembling-machine-1"] = {place_result = "assembling-machine-1"},
		},
		recipe = {
			["ei-burner-assembler"] = {enabled = false},
			["ei-burner-quarry"] = {},
		},
		technology = {
			["ei-burner-assembler"] = {effects = {
				{type = "unlock-recipe", recipe = "ei-burner-assembler"},
				{type = "unlock-recipe", recipe = "ei-burner-quarry"},
			}},
		},
	}
	if has_aai then fixture_raw.recipe["burner-assembling-machine"] = {} end
	rawset(_G, "data", {raw = fixture_raw})
	rawset(_G, "mods", { ["exotic-space-industries-razi"] = "1", ["aai-industry"] = "1" })
	rawset(_G, "settings", {startup = { [setting_name] = {value = true} }})
	return fixture_raw
end

raw = esi_fixture(true)
progression.data_final_fixes()
check(raw.item["ei-burner-assembler"].hidden == true, "ESI burner assembler item stayed visible with AAI")
check(raw.recipe["ei-burner-assembler"].hidden == true, "ESI burner assembler recipe stayed visible with AAI")
check(raw["assembling-machine"]["ei-burner-assembler"].hidden == true
	and raw["assembling-machine"]["ei-burner-assembler"].next_upgrade == nil,
	"ESI burner assembler entity stayed visible or kept its upgrade with AAI")
local esi_technology = raw.technology["ei-burner-assembler"]
local esi_unlocks = {}
for _, effect in ipairs(esi_technology.effects) do
	if effect.type == "unlock-recipe" then esi_unlocks[effect.recipe] = true end
end
check(esi_technology.hidden ~= true and esi_unlocks["ei-burner-quarry"]
	and not esi_unlocks["ei-burner-assembler"] and #esi_technology.effects == 1,
	"ESI burner technology did not keep only the quarry unlock visible")

raw = esi_fixture(false)
progression.data_final_fixes()
check(raw.item["ei-burner-assembler"].hidden ~= true, "ESI burner assembler item was hidden without AAI")
check(raw.recipe["ei-burner-assembler"].hidden ~= true, "ESI burner assembler recipe was hidden without AAI")
local esi_entity = raw["assembling-machine"]["ei-burner-assembler"]
check(esi_entity.hidden ~= true and esi_entity.next_upgrade == "assembling-machine-1",
	"ESI burner assembler entity changed without AAI")
esi_technology = raw.technology["ei-burner-assembler"]
esi_unlocks = {}
for _, effect in ipairs(esi_technology.effects) do
	if effect.type == "unlock-recipe" then esi_unlocks[effect.recipe] = true end
end
check(#esi_technology.effects == 2 and esi_unlocks["ei-burner-assembler"]
	and esi_unlocks["ei-burner-quarry"], "ESI burner technology lost an unlock without AAI")

print("test_redundant_progression: ok")
