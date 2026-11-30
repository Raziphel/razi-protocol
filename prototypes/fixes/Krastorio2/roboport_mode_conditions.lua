local roboport_mode_conditions = {}

-- Krastorio 2 copies every roboport into logistic and construction variants in data-updates
-- (Krastorio2/prototypes/updates/generate-roboport-variations.lua:15-44). ESI adds the pressure minimum to
-- ei-advanced-port later, in data-final-fixes (exotic-space-industries-razi/scripts/data-final-updates/surface_conditions.lua).
-- The copies were consequently placeable on space-platform without that minimum. Limit this repair to ei-advanced-port:
-- AAI signal-tower copies can be stricter than their bases, so applying a general copy rule could loosen them.

local function pressure_condition(roboport)
	for _, condition in pairs(roboport and roboport.surface_conditions or {}) do
		if condition.property == "pressure" then
			return condition
		end
	end

	return nil
end

local function restore(roboports, name, wanted_min)
	local condition = pressure_condition(roboports[name])
	if condition and (condition.min == nil or condition.min < wanted_min) then
		log("razi-protocol: " .. name .. " pressure min " .. tostring(condition.min) .. " -> " .. wanted_min)
		condition.min = wanted_min
	end
end

function roboport_mode_conditions.data_final_fixes()
	local roboports = data.raw.roboport or {}
	local base_name = "ei-advanced-port"
	local base_condition = pressure_condition(roboports[base_name])
	local wanted_min = base_condition and base_condition.min
	if wanted_min == nil then
		return
	end

	for _, mode in ipairs({"logistic", "construction"}) do
		restore(roboports, base_name .. "-" .. mode .. "-mode", wanted_min)
	end
end

return roboport_mode_conditions
