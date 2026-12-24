---@diagnostic disable: missing-fields, need-check-nil, inject-field
-- Listed recipes of other mods that nothing unlocks are hidden; a recipe outside the list is never touched.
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

local function logged(line)
	local count = 0
	for _, entry in ipairs(logs) do
		if entry == line then
			count = count + 1
		end
	end
	return count
end

local function unlock(recipe)
	return { type = "unlock-recipe", recipe = recipe }
end

local fix = require("prototypes.fixes.common.dead_recipes")
local packs = { "guilt-science-pack", "resignation-science-pack", "linox-item_linox-science-pack" }

---@type table<string, table>
local recipes = {
	-- not in the list: the mod may enable it from a script
	["refrigerated-test"] = { enabled = false },
	["ei-tank"] = { enabled = false },
	Construction_Drone = { enabled = false },
	["uranium-rounds-magazine"] = { enabled = false },
	-- each of these breaks exactly one condition
	["ei-gaia-pump"] = { enabled = true },
	["ei-extract-water"] = {},
	fi_miner = { enabled = false },
	fu_lead_ore = { enabled = false },
	["halo-charged-electrolyte-flaring"] = { enabled = false },
	glass = { enabled = false, alternative_unlock_methods = { "glass-processing" } },
	["rci-rocketizer"] = { enabled = false, hidden = true },
	salt = { enabled = false, alternative_unlock_methods = {} },
	-- research that only raises its productivity does not unlock it
	ske_craptonite_isotope = { enabled = false },
}
local tools = {}
for _, name in ipairs(packs) do
	recipes[name] = { enabled = false }
	tools[name] = {}
end

rawset(_G, "data", { raw = {
	recipe = recipes,
	tool = tools,
	technology = {
		visible = { effects = { unlock("fi_miner"), { type = "change-recipe-productivity", recipe = "ske_craptonite_isotope" } } },
		hidden = { hidden = true, effects = { unlock("fu_lead_ore") } },
	},
	["assembling-machine"] = { rocketsilo = { fixed_recipe = "halo-charged-electrolyte-flaring" } },
} })

fix.data_final_fixes()

check(recipes["refrigerated-test"].hidden == nil, "a recipe outside the list stays visible")
check(logged("razi-protocol: refrigerated-test is hidden, no technology unlocks it") == 0,
	"a recipe outside the list is not logged")

for _, name in ipairs({ "ei-tank", "Construction_Drone", "uranium-rounds-magazine", "salt", "ske_craptonite_isotope" }) do
	check(recipes[name].hidden == true, name .. " is hidden")
	check(logged("razi-protocol: " .. name .. " is hidden, no technology unlocks it") == 1, name .. " is logged")
end

check(recipes["ei-gaia-pump"].hidden == nil, "an enabled recipe stays visible")
check(recipes["ei-extract-water"].hidden == nil, "a recipe enabled by default stays visible")
check(recipes.fi_miner.hidden == nil, "a recipe opened by a technology stays visible")
check(recipes.fu_lead_ore.hidden == nil, "an unlock by a hidden technology still counts")
check(recipes["halo-charged-electrolyte-flaring"].hidden == nil, "a fixed recipe of a machine stays visible")
check(recipes.glass.hidden == nil, "a recipe with another way to unlock it stays visible")
check(logged("razi-protocol: rci-rocketizer is hidden, no technology unlocks it") == 0, "a hidden recipe is not logged")

for _, name in ipairs(packs) do
	check(recipes[name].hidden == true, name .. " recipe is hidden")
	check(tools[name].hidden == true, name .. " tool is hidden with its recipe")
	check(logged("razi-protocol: " .. name .. " is hidden, no technology unlocks it") == 1, name .. " recipe is logged")
	check(logged("razi-protocol: " .. name .. " is hidden, its recipe is hidden") == 1, name .. " tool is logged")
end
check(#logs == 11, "one line for each hidden recipe and each science pack tool")

fix.data_final_fixes()
check(#logs == 11, "the pass is idempotent")

-- A science pack that a technology unlocks stays; a pack item hidden by its mod is not logged again.
logs = {}
local opened = { ["guilt-science-pack"] = { enabled = false }, ["resignation-science-pack"] = { enabled = false } }
local opened_tools = { ["guilt-science-pack"] = {}, ["resignation-science-pack"] = { hidden = true } }
rawset(_G, "data", { raw = {
	recipe = opened,
	tool = opened_tools,
	technology = { guilt = { effects = { unlock("guilt-science-pack") } } },
} })
fix.data_final_fixes()
check(opened["guilt-science-pack"].hidden == nil and opened_tools["guilt-science-pack"].hidden == nil,
	"an unlocked science pack stays visible")
check(opened["resignation-science-pack"].hidden == true and #logs == 1, "a hidden pack item is not logged again")

-- Without recipes nothing happens.
logs = {}
rawset(_G, "data", { raw = { technology = {} } })
fix.data_final_fixes()
check(#logs == 0, "silent without recipes")

print("test_mod_fixes_dead_recipes: ok")
