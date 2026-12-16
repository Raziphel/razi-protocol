-- Foliax 3.0.13 exempts recipe names ending in -recycling (prototypes/restrict.lua:16-37); Rigor Module appends
-- __rigor_module_mod__<N> to its copies (data-final-fixes.lua:462-492), so their inherited Foliax ban is accidental.
local rigor_scrap_recycling = {}

local function has_foliax_limit(conditions)
	for _, condition in ipairs(conditions or {}) do
		if condition.property == "arcane-botany" and condition.min == nil and condition.max == 99 then
			return true
		end
	end
	return false
end

function rigor_scrap_recycling.data_final_fixes()
	if not (mods and mods.foliax and mods["rigor-module"]) then
		return
	end

	local recipes = data.raw.recipe or {}
	local original = recipes["scrap-recycling"]
	if not original or has_foliax_limit(original.surface_conditions) then
		return
	end

	for name, recipe in pairs(recipes) do
		local conditions = recipe.surface_conditions
		if name:match("^scrap%-recycling__rigor_module_mod__%d+$")
			and conditions and has_foliax_limit(conditions) then
			local kept = {}
			for _, condition in ipairs(conditions) do
				if not (condition.property == "arcane-botany" and condition.min == nil and condition.max == 99) then
					kept[#kept + 1] = condition
				end
			end
			recipe.surface_conditions = #kept > 0 and kept or nil
			log("razi-protocol: " .. name .. " no longer has Foliax's recycling restriction")
		end
	end
end

return rigor_scrap_recycling
