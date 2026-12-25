-- planet-muluna_2.9.21/prototypes/final-fixes/burner-roboports.lua:90-95 creates these machines after Maraxsis
-- has added its tile rules. Their roboport counterparts already have the 50000 pressure maximum.
local burner_roboport_pressure = {}

local NAMES = {
	"muluna-burner-roboport",
	"muluna-burner-roboport-logistic-mode",
	"muluna-burner-roboport-construction-mode",
}

function burner_roboport_pressure.data_final_fixes()
	if not (data and data.raw and data.raw["assembling-machine"]) then
		return
	end

	for _, name in ipairs(NAMES) do
		local machine = data.raw["assembling-machine"][name]
		for _, condition in pairs(machine and machine.surface_conditions or {}) do
			if condition.property == "pressure" and condition.min == 3 and condition.max == nil then
				condition.max = 50000
				log("razi-protocol: " .. name .. " is limited to a pressure of 50000")
				break
			end
		end
	end
end

return burner_roboport_pressure
