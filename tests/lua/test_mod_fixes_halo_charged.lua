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

local fix = require("prototypes.fixes.Solar-Halo.charged_recipes")

local function world(installed)
	logs = {}
	local recipes = {
		["halo-charged-enabled"] = {enabled = true},
		["halo-charged-default"] = {},
		["halo-charged-disabled"] = {enabled = false},
		["halo-charged-hidden"] = {hidden = true, enabled = true},
		["halo-charged-ferrum-fabricator-dock-speed-module"] = {},
		["halo-charged-ferrum-fabricator-dock-speed-module-recycling"] = {},
		["halo-charged-ferrum-fabricator-dock-speed-module-macerating"] = {},
		["halo-charged-mupgrade-module-speed"] = {},
		["halo-charged-mupgrade-module-speed-recycling"] = {},
		["halo-charged-mupgrade-module-speed-macerating"] = {},
		["halo-charged-panglia_hidden_beacon_module"] = {},
		["halo-charged-panglia_hidden_beacon_module-recycling"] = {},
		["halo-charged-rabbasca-pylon-speedup-module-1"] = {},
		["halo-charged-speed-module"] = {},
		["halo-charged-ordinary-module"] = {},
		["ordinary-recipe"] = {enabled = true},
		["ferrum-fabricator-dock-speed-module"] = {},
		["ferrum-fabricator-dock-productivity-1"] = {},
	}
	local technology = {
		["halo-module"] = {effects = {
			{type = "unlock-recipe", recipe = "halo-charged-ferrum-fabricator-dock-speed-module"},
			{type = "unlock-recipe", recipe = "halo-charged-ferrum-fabricator-dock-speed-module-recycling"},
			{type = "unlock-recipe", recipe = "halo-charged-ferrum-fabricator-dock-speed-module-macerating"},
			{type = "unlock-recipe", recipe = "halo-charged-mupgrade-module-speed"},
			{type = "unlock-recipe", recipe = "halo-charged-mupgrade-module-speed-recycling"},
			{type = "unlock-recipe", recipe = "halo-charged-mupgrade-module-speed-macerating"},
			{type = "unlock-recipe", recipe = "halo-charged-panglia_hidden_beacon_module"},
			{type = "unlock-recipe", recipe = "halo-charged-panglia_hidden_beacon_module-recycling"},
			{type = "unlock-recipe", recipe = "halo-charged-rabbasca-pylon-speedup-module-1"},
			{type = "unlock-recipe", recipe = "halo-charged-speed-module"},
			{type = "unlock-recipe", recipe = "halo-charged-ordinary-module"},
			{type = "unlock-recipe", recipe = "ferrum-fabricator-dock-speed-module"},
			{type = "unlock-recipe", recipe = "unrelated-recipe"},
		}},
	}
	rawset(_G, "mods", installed and {["Solar-Halo"] = "1.2.3"} or {})
	rawset(_G, "data", {raw = {
		recipe = recipes,
		module = {
			["rabbasca-pylon-speedup-module-1"] = {hidden = true},
			["speed-module"] = {},
		},
		technology = technology,
	}})
	return recipes, technology
end

local recipes, technologies = world(true)
fix.data_final_fixes()
check(recipes["halo-charged-enabled"].enabled == false, "enabled charged recipe is closed")
check(recipes["halo-charged-default"].enabled == false, "charged recipe with no enabled value is closed")
check(recipes["halo-charged-disabled"].enabled == false, "already disabled charged recipe stays closed")
check(recipes["halo-charged-hidden"].enabled == true, "hidden charged recipe is left alone")
check(recipes["ordinary-recipe"].enabled == true, "other recipes are left alone")
check(recipes["halo-charged-ferrum-fabricator-dock-speed-module"].hidden,
	"charged Ferrum module copy is hidden")
check(not recipes["halo-charged-ferrum-fabricator-dock-speed-module-recycling"].hidden,
	"Ferrum recycling derivative is left alone")
check(not recipes["halo-charged-ferrum-fabricator-dock-speed-module-macerating"].hidden,
	"Ferrum macerating derivative is left alone")
check(recipes["halo-charged-mupgrade-module-speed"].hidden,
	"charged module-upgrade copy is hidden")
check(not recipes["halo-charged-mupgrade-module-speed-recycling"].hidden,
	"module-upgrade recycling derivative is left alone")
check(not recipes["halo-charged-mupgrade-module-speed-macerating"].hidden,
	"module-upgrade macerating derivative is left alone")
check(recipes["halo-charged-panglia_hidden_beacon_module"].hidden,
	"charged Panglia beacon module copy is hidden")
check(not recipes["halo-charged-panglia_hidden_beacon_module-recycling"].hidden,
	"Panglia derivative is left alone")
check(recipes["halo-charged-rabbasca-pylon-speedup-module-1"].hidden,
	"charged copy of a hidden Rabbasca module is hidden")
check(not recipes["halo-charged-speed-module"].hidden,
	"charged copy of a visible module stays visible")
check(recipes["halo-charged-ordinary-module"].enabled == false,
	"ordinary charged module is disabled")
check(not recipes["halo-charged-ordinary-module"].hidden,
	"ordinary charged module stays visible")
check(recipes["ferrum-fabricator-dock-productivity-1"].hidden ~= true,
	"unprefixed Ferrum recipe is left alone")
check(recipes["ferrum-fabricator-dock-productivity-1"].enabled == nil,
	"unprefixed Ferrum recipe enabled state is left alone")

local effects = technologies["halo-module"].effects
local unlocked = {}
for _, effect in ipairs(effects) do
	if effect.type == "unlock-recipe" then unlocked[effect.recipe] = true end
end
check(not unlocked["halo-charged-ferrum-fabricator-dock-speed-module"],
	"hidden charged Ferrum copy unlock is removed")
check(unlocked["halo-charged-ferrum-fabricator-dock-speed-module-recycling"],
	"Ferrum recycling unlock stays")
check(unlocked["halo-charged-ferrum-fabricator-dock-speed-module-macerating"],
	"Ferrum macerating unlock stays")
check(not unlocked["halo-charged-mupgrade-module-speed"],
	"hidden charged module-upgrade copy unlock is removed")
check(unlocked["halo-charged-mupgrade-module-speed-recycling"],
	"module-upgrade recycling unlock stays")
check(unlocked["halo-charged-mupgrade-module-speed-macerating"],
	"module-upgrade macerating unlock stays")
check(unlocked["halo-charged-ordinary-module"], "ordinary charged module unlock stays")
check(unlocked["unrelated-recipe"], "unrelated unlock stays")
check(not unlocked["halo-charged-panglia_hidden_beacon_module"],
	"hidden charged Panglia copy unlock is removed")
check(unlocked["halo-charged-panglia_hidden_beacon_module-recycling"],
	"Panglia derivative unlock stays")
check(not unlocked["halo-charged-rabbasca-pylon-speedup-module-1"],
	"hidden Rabbasca module copy unlock is removed")
check(unlocked["halo-charged-speed-module"], "visible module copy unlock stays")
check(unlocked["ferrum-fabricator-dock-speed-module"], "unprefixed Ferrum unlock stays")
check(#logs == 2, "charged recipes and module copies are logged once each")

fix.data_final_fixes()
check(#logs == 2, "the fix is idempotent")

recipes, technologies = world(false)
fix.data_final_fixes()
check(recipes["halo-charged-enabled"].enabled == true, "without Solar Halo recipes stay unchanged")
check(not recipes["ferrum-fabricator-dock-speed-module"].hidden, "without Solar Halo copies stay unchanged")
check(#technologies["halo-module"].effects == 13, "without Solar Halo unlocks stay unchanged")

print("test_mod_fixes_halo_charged: ok")
