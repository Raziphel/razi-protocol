local M = {}

-- UMR gives its production machines a base productivity bonus (umrFixed/prototypes/umr_crafting.lua:63, :213,
-- umr_furnace.lua:61, :179, umr_heavyforge.lua:59). A machine's base effect applies even to recipes with
-- allow_productivity = false (balance/common/water_loop.lua), so +100 % to +200 % turns recycling and the K2 matter
-- conversions into loops that make items from nothing. Owner decision 2026-12-02: the production machines lose the
-- bonus; their module slots and speed stay. The two UMR labs keep theirs: research makes no items.
-- Tenebris copies the machines as bioluminescent-<name> with the same bonus; they lose it as well.
-- UMR ships umr_furnace_entity as a furnace, but another mod in the set turns it into an assembling machine before
-- this pass, so every name is looked up in both types.
local machines = {
	{ name = "umr_crafting_entity", productivity = 1 },
	{ name = "umr_crafting_entity_2", productivity = 2 },
	{ name = "umr_furnace_entity", productivity = 1 },
	{ name = "umr_furnace_entity_2", productivity = 2 },
	{ name = "umr_heavyforge_entity", productivity = 1 },
}
local machine_types = { "assembling-machine", "furnace" }

local function drop_bonus(prototypes, name, productivity)
	local machine = prototypes and prototypes[name]
	local base_effect = machine and machine.effect_receiver and machine.effect_receiver.base_effect
	if not (base_effect and base_effect.productivity == productivity) then
		return
	end

	base_effect.productivity = nil
	if log then
		log("razi-protocol: umr: " .. name .. " loses its +" .. (productivity * 100) .. " % base productivity")
	end
end

function M.data_final_fixes()
	local raw = data and data.raw or {}
	for _, machine in ipairs(machines) do
		for _, machine_type in ipairs(machine_types) do
			local prototypes = raw[machine_type]
			drop_bonus(prototypes, machine.name, machine.productivity)
			drop_bonus(prototypes, "bioluminescent-" .. machine.name, machine.productivity)
		end
	end
end

return M
