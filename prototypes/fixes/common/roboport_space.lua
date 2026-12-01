local roboport_space = {}

-- Roboports from 248k-Redux (248k-Redux/prototypes/fission/fi_robo.lua:40-72,139-169), Planetaris, Foliax, robocharger*,
-- basic-roboport, and engineer-roboport omit surface conditions, so they can be placed on space platforms where the
-- vanilla roboport cannot. Give every placeable roboport without its own space restriction (pressure.min > 0 or
-- gravity.min >= 1) at least the vanilla roboport's minimum pressure. AAI signal transmitters and their modes are
-- skipped; they can have stricter conditions (prototypes/fixes/Krastorio2/roboport_mode_conditions.lua:3-5).
local function is_aai_signal_tower(name)
	return name:find("aai-signal-sender", 1, true) ~= nil
		or name:find("aai-signal-receiver", 1, true) ~= nil
end

local function has_space_restriction(conditions)
	for _, condition in pairs(conditions or {}) do
		if condition.property == "pressure" and type(condition.min) == "number" and condition.min > 0 then
			return true
		end

		if condition.property == "gravity" and type(condition.min) == "number" and condition.min >= 1 then
			return true
		end
	end

	return false
end

local function pressure_condition(conditions)
	for _, condition in pairs(conditions or {}) do
		if condition.property == "pressure" then
			return condition
		end
	end

	return nil
end

local function note(name, minimum)
	if log then
		log("razi-protocol: " .. name .. " requires pressure of at least " .. minimum)
	end
end

function roboport_space.data_final_fixes()
	local roboports = data and data.raw and data.raw.roboport
	local vanilla_roboport = roboports and roboports.roboport
	local vanilla_pressure = pressure_condition(vanilla_roboport and vanilla_roboport.surface_conditions)
	local minimum = vanilla_pressure and vanilla_pressure.min
	if type(roboports) ~= "table" or type(minimum) ~= "number" or minimum <= 0 then
		return
	end

	for name, roboport in pairs(roboports) do
		if (roboport.minable or roboport.placeable_by)
			and not is_aai_signal_tower(name)
			and not has_space_restriction(roboport.surface_conditions) then
			local pressure = pressure_condition(roboport.surface_conditions)
			if pressure then
				pressure.min = minimum
			else
				roboport.surface_conditions = roboport.surface_conditions or {}
				roboport.surface_conditions[#roboport.surface_conditions + 1] = {
					property = "pressure",
					min = minimum,
				}
			end

			note(name, minimum)
		end
	end
end

return roboport_space
