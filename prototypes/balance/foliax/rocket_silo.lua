-- The Foliax rocket silo needs no power and has +50 % productivity (foliax_3.0.13/prototypes/entity.lua:2714-2747),
-- and it builds any rocket-building recipe, so off Foliax it beats the base silo. It is there for the Foliax rocket:
-- it is built only on Foliax (arcane-botany 100), with the PlanetsLib copies for other planets. Silos already built
-- elsewhere stay; they decay within 10 hours like every Foliax silo (entity.lua:2739).

local M = {}

local foliax_only = {property = "arcane-botany", min = 100, max = 100}

local function note(message)
	if log then
		log("razi-protocol: foliax: " .. message)
	end
end

local function has_condition(prototype)
	for _, condition in ipairs(prototype.surface_conditions or {}) do
		if condition.property == foliax_only.property then
			return true
		end
	end
	return false
end

function M.data_final_fixes()
	if not (mods and mods["foliax"] and data.raw["surface-property"] and data.raw["surface-property"]["arcane-botany"]) then
		return
	end
	for name, silo in pairs(data.raw["rocket-silo"] or {}) do
		local own = name == "foliax-rocket-silo" or name:sub(1, #"foliax-rocket-silo-") == "foliax-rocket-silo-"
		if own and not has_condition(silo) then
			silo.surface_conditions = silo.surface_conditions or {}
			silo.surface_conditions[#silo.surface_conditions + 1] = {
				property = foliax_only.property,
				min = foliax_only.min,
				max = foliax_only.max,
			}
			note(name .. " can be built only on Foliax")
		end
	end
end

return M
