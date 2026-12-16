-- Velora 2.4.2 points the training computer input inward (prototypes/training-computer.lua:106).
-- Remove this repair when Velora fixes it.
local training_computer_input = {}

local MACHINES = {
	"training-computer", "bioluminescent-training-computer", "harene-infused-training-computer",
}

function training_computer_input.data_final_fixes()
	if not (mods and mods["Velora"]) then
		return
	end

	local machines = data.raw["assembling-machine"] or {}
	for _, name in ipairs(MACHINES) do
		local machine = machines[name]
		local changed = false
		for _, fluid_box in ipairs(machine and machine.fluid_boxes or {}) do
			for _, connection in ipairs(fluid_box.pipe_connections or {}) do
				local position = connection.position
				if connection.direction == defines.direction.south and position
					and position[1] == 0.5 and position[2] == -0.5 then
					connection.position = {0.5, 0.5}
					changed = true
				end
			end
		end
		if changed then
			log("razi-protocol: " .. name .. " training computer input faces out of the machine")
		end
	end
end

return training_computer_input
