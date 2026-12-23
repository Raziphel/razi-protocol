local M = {}

function M.data_final_fixes()
	local technologies = data and data.raw and data.raw.technology or {}

	-- Corrundum's acid formula is lower than adjacent infinite research (corrundum/prototypes/technology.lua:727-746).
	local acid = technologies["sulfuric-acid-productivity-infinite"]
	if acid and acid.unit and acid.unit.count_formula == "1.1^L*1000" then
		acid.unit.count_formula = "1.5^L*1000"
		if log then
			log("razi-protocol: sulfuric-acid-productivity-infinite count_formula 1.1^L*1000 -> 1.5^L*1000")
		end
	end

	-- Corrundum's turbine productivity should stop at five levels (corrundum/prototypes/technology.lua:655-690).
	local turbine = technologies["steam-turbine-productivity-infinite"]
	if turbine and turbine.max_level == "infinite" then
		turbine.max_level = 5
		if log then
			log("razi-protocol: steam-turbine-productivity-infinite max_level infinite -> 5")
		end
	end
end

return M
