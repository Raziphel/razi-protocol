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

for _, hide in ipairs({true, false}) do
	raw = {
		["assembling-machine"] = {
			start = {next_upgrade = "shared-target"},
			another_start = {next_upgrade = "hidden-target"},
			shared = {next_upgrade = "shared-target"},
			["shared-target"] = {},
			["hidden-target"] = {},
		},
		item = {
			["visible-shared"] = {place_result = "shared-target"},
			["hidden-shared"] = {place_result = "shared-target", hidden = true},
			["another-hidden-shared"] = {place_result = "shared-target", hidden = true},
			["hidden-only"] = {place_result = "hidden-target", hidden = true},
		},
		["repair-tool"] = {
			["last-hidden-shared"] = {place_result = "shared-target", hidden = true},
		},
	}
	rawset(_G, "data", {raw = raw})
	rawset(_G, "mods", {})
	rawset(_G, "settings", {startup = {[setting_name] = {value = hide}}})
	progression.data_final_fixes()
	check(raw["assembling-machine"].start.next_upgrade == "shared-target"
		and raw["assembling-machine"].shared.next_upgrade == "shared-target",
		"a target with both visible and hidden placing items was cleared")
	check(raw["assembling-machine"].another_start.next_upgrade == nil,
		"a target placed only by a hidden item was kept")
end

print("test_redundant_progression: ok")
