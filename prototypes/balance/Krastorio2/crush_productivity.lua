local crush_productivity = {}

-- Krastorio 2 adds `kr-crushing` to the crusher category (Krastorio2-spaced-out/prototypes/updates/base/entities.lua:223).
-- Crushing Industry's big-crusher accepts it and has +50 % base productivity (prototypes/entity/entities.lua:252-264),
-- which applies even when a recipe disallows modules. Every kr-crush-* recipe takes maximum_productivity = 0 on closed
-- loops; the same cap also blocks module productivity at strict (forums.factorio.com 131313).
function crush_productivity.data_final_fixes()
	local capped = 0
	for name, recipe in pairs(data.raw.recipe) do
		if name:find("^kr%-crush%-") and recipe.maximum_productivity ~= 0 then
			recipe.maximum_productivity = 0
			capped = capped + 1
			log("razi-protocol: " .. name .. " takes no productivity")
		end
	end
	log("razi-protocol: kr-crush-* recipes capped at maximum_productivity = 0: " .. capped)
end

return crush_productivity
