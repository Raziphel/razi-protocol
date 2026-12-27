---@diagnostic disable: missing-fields, need-check-nil, inject-field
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
local helpers = require("prototypes.fixes.common.visibility_helpers")
local fix = require("prototypes.fixes.common.asteroid_explosions_visibility")

local function create(name, extra)
	local effect = {type = "create-entity", entity_name = name}
	if extra then
		for key, value in pairs(extra) do
			effect[key] = value
		end
	end
	return effect
end

local function setup(explosions)
	logs = {}
	rawset(_G, "data", {raw = {explosion = explosions or {}, asteroid = {}, ["asteroid-chunk"] = {}}})
end

setup({visual = {}})
local raw = data.raw
raw.asteroid.zed = {dying_trigger_effect = {create("visual")}}
raw.asteroid.zed.damaged_trigger_effect = create("visual")
raw.asteroid.empty = {}
raw["asteroid-chunk"].alpha = {dying_trigger_effect = create("visual")}
raw.asteroid.middle = {dying_trigger_effect = {create("visual"), {type = "create-asteroid-chunk", asteroid_name = "x"}}}
for index = 1, 10 do
	local name = string.format("rock-%02d", index)
	raw.asteroid[name] = {dying_trigger_effect = {create("visual")}}
end
fix.data_final_fixes()
check(raw.asteroid.zed.dying_trigger_effect[1].only_when_visible == true, "The asteroid effect was not flagged")
check(raw.asteroid.zed.damaged_trigger_effect.only_when_visible == nil, "The damaged trigger effect was changed")
check(raw["asteroid-chunk"].alpha.dying_trigger_effect.only_when_visible == true, "The object-form chunk effect was not flagged")
check(raw.asteroid.middle.dying_trigger_effect[2].only_when_visible == nil, "create-asteroid-chunk was changed")
local expected_names = {"middle"}
for index = 1, 10 do
	expected_names[#expected_names + 1] = string.format("rock-%02d", index)
end
expected_names[#expected_names + 1] = "zed"
expected_names[#expected_names + 1] = "alpha"
check(#logs == 13, "Expected one log line for each visual asteroid and chunk")
for index, name in ipairs(expected_names) do
	check(logs[index] == "razi-protocol: " .. name .. " creates 1 hit explosions only near players",
		"Asteroid and chunk log order or contents differ at index " .. index)
end

setup({visual = {created_effect = {type = "direct", action_delivery = {type = "instant", target_effects = {
	{type = "create-particle"}, {type = "create-trivial-smoke"}, {type = "play-sound"},
}}}}})
local acceptable = create("visual")
check(helpers.flag_visual_explosions({acceptable}) == 1 and acceptable.only_when_visible == true,
	"Particle, smoke, and sound effects should be allowed")

local function rejected(explosion)
	setup({candidate = explosion})
	local effect = create("candidate")
	check(helpers.flag_visual_explosions(effect) == 0 and effect.only_when_visible == nil, "A non-visual explosion was flagged")
end
rejected({created_effect = {type = "direct", action_delivery = {type = "set-tile"}}})
rejected({created_effect = {type = "damage"}})
rejected({created_effect = {type = "create-fire"}})
setup({visual = {}})
local smoke = create("visual", {type = "create-smoke"})
check(helpers.flag_visual_explosions(smoke) == 0 and smoke.only_when_visible == nil, "create-smoke was flagged")
rejected({created_effect = {type = "direct", action_delivery = {type = "instant", target_effects = {
	{type = "create-entity", entity_name = "x"},
}}}})
rejected({created_effect = {type = "script"}})
rejected({created_effect = {type = "nested-result", action = {action_delivery = {type = "instant", target_effects = {
	{type = "create-particle"},
}}}}})
rejected({explosion_effect = {type = "damage"}})
rejected({created_effect = {type = "direct", action_delivery = {type = "play-sound", modifiers = {type = "main-menu"}}}})

setup({visual = {created_effect = {type = "instant"}}})
local explicit_false = create("visual", {only_when_visible = false})
local trigger_created = create("visual", {trigger_created_entity = true})
local missing = create("missing")
check(helpers.flag_visual_explosions({explicit_false, trigger_created, missing}) == 0, "Protected effects were changed")
check(explicit_false.only_when_visible == false and trigger_created.only_when_visible == nil and missing.only_when_visible == nil,
	"A false, trigger-created, or missing-prototype effect changed")
check(helpers.flag_visual_explosions(nil) == 0, "Nil effects should be ignored")

setup({visual = {created_effect = {type = "direct", action_delivery = {type = "area", target_effects = {
	{type = "instant", target_effects = {{type = "create-particle"}, {type = "create-trivial-smoke"}, {type = "play-sound"},
		{type = "camera-effect"}}},
}}}}})
local cyclic = {type = "create-entity", entity_name = "visual"}
cyclic.next = cyclic
check(helpers.flag_visual_explosions({cyclic, cyclic}) == 1 and cyclic.only_when_visible == true,
	"Allowed nested types and cyclic effect tables should be handled once")
local visual_cycle = {type = "direct"}
visual_cycle.next = visual_cycle
setup({visual = {created_effect = visual_cycle}})
local cyclic_visual = create("visual")
check(helpers.flag_visual_explosions(cyclic_visual) == 1 and cyclic_visual.only_when_visible == true,
	"Cyclic explosion prototype effects should be handled safely")

rawset(_G, "data", {raw = {}})
logs = {}
fix.data_final_fixes()
check(#logs == 0, "An empty raw table should remain quiet")
check(helpers.flag_visual_explosions({create("visual")}) == 0, "A missing explosion table should remain safe")

rawset(_G, "data", {raw = {explosion = {visual = {}}, asteroid = {
	integrated = {dying_trigger_effect = {create("visual")}},
}, ["asteroid-chunk"] = {}}})
rawset(_G, "mods", {})
rawset(_G, "defines", {prototypes = {item = {}}})
require("prototypes.fixes.init").data_final_fixes()
check(data.raw.asteroid.integrated.dying_trigger_effect[1].only_when_visible == true,
	"The asteroid repair was not connected through fixes.init")

print("test_mod_fixes_asteroid_explosions_visibility: ok")
