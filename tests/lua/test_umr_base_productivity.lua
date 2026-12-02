---@diagnostic disable: missing-fields, need-check-nil, inject-field, undefined-field
package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(ok, message)
	if not ok then
		error(message, 2)
	end
end

local function machine(productivity)
	return { effect_receiver = { base_effect = { productivity = productivity, speed = 0.5 } }, module_slots = 40 }
end

local logs = {}
rawset(_G, "log", function(message)
	logs[#logs + 1] = message
end)
rawset(_G, "data", {
	raw = {
		["assembling-machine"] = {
			umr_crafting_entity = machine(1),
			umr_crafting_entity_2 = machine(2),
			["bioluminescent-umr_crafting_entity_2"] = machine(2),
			umr_furnace_entity_2 = machine(2),
			-- A value UMR does not ship: someone else changed it, leave it.
			umr_heavyforge_entity = machine(0.5),
			-- Another mod turned the UMR furnace into an assembling machine.
			umr_furnace_entity = machine(1),
		},
		furnace = { ["bioluminescent-umr_furnace_entity"] = machine(1) },
		lab = { umr_lab_entity_2 = machine(3) },
	},
})

require("prototypes.balance.umrFixed.base_productivity").data_final_fixes()
local raw = data.raw

for _, name in ipairs({ "umr_crafting_entity", "umr_crafting_entity_2", "bioluminescent-umr_crafting_entity_2",
	"umr_furnace_entity_2" }) do
	local base_effect = raw["assembling-machine"][name].effect_receiver.base_effect
	check(base_effect.productivity == nil and base_effect.speed == 0.5, name .. " loses only its base productivity")
	check(raw["assembling-machine"][name].module_slots == 40, name .. " keeps its module slots")
end
check(raw["assembling-machine"].umr_furnace_entity.effect_receiver.base_effect.productivity == nil,
	"the UMR furnace loses its bonus as an assembling machine")
check(raw.furnace["bioluminescent-umr_furnace_entity"].effect_receiver.base_effect.productivity == nil,
	"the UMR furnace loses its bonus as a furnace")
check(raw["assembling-machine"].umr_heavyforge_entity.effect_receiver.base_effect.productivity == 0.5,
	"a bonus changed by another mod stays")
check(raw.lab.umr_lab_entity_2.effect_receiver.base_effect.productivity == 3, "the UMR labs keep their bonus")
check(#logs == 6, "every change is logged")
check(logs[2] == "razi-protocol: umr: umr_crafting_entity_2 loses its +200 % base productivity", "the log names the bonus")

-- Without UMR nothing happens.
logs = {}
rawset(_G, "data", { raw = {} })
require("prototypes.balance.umrFixed.base_productivity").data_final_fixes()
check(#logs == 0, "silent without UMR")

print("test_umr_base_productivity: ok")
