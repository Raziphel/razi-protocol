-- planet-rabbasca 0.24.4 copies inserters, machines, furnaces, labs, beacons and rocket silos into E.A.R.S. variants
-- "harene-infused-<name>" in its data-final-fixes (data-final-fixes.lua:39, api.lua:173-200), with a deep copy of the
-- surface conditions the entity has at that moment. Mods that load later limit their machines in their own
-- data-final-fixes, so the variants miss those limits and stand where the base cannot: the Gaia-only resonance
-- synthesizer and warp beacon and the fusion reactor of Exotic Space Industries (scripts/data-final-updates/
-- surface_conditions.lua), the Arcanyx voidworks and void recycler (magic = 100), the Krastorio 2 greenhouse (pressure).
-- Each variant takes the conditions of its base; its own conditions on other properties (the harene threshold of
-- "rabbasca-ears-local-only") stay.
-- Since 0.24.5 Rabbasca makes the variants in its data-updates, so rigor-module turns the variants of furnaces into
-- assembler copies "harene-infused-<furnace>__rigor-module" in its data-final-fixes (data-final-fixes.lua:663) with the
-- conditions the variant has then: the E.A.R.S. recycler copy missed the Ribbonia ban of the recycler (mad-ai).
-- Such a copy takes the conditions of its variant after the variant takes those of its base.
local variant_surface_conditions = require("prototypes.fixes.common.variant_surface_conditions")

local ears_surface_conditions = {}

local PREFIX = "harene-infused-"
local RIGOR_SUFFIX = "__rigor-module"

function ears_surface_conditions.data_final_fixes()
	---@type table<string, table<string, any>>
	local raw = data.raw
	local types = {}
	for type_name in pairs(raw) do
		types[#types + 1] = type_name
	end
	table.sort(types)
	for _, type_name in ipairs(types) do
		local prototypes = raw[type_name] or {}
		local names = {}
		for name in pairs(prototypes) do
			if name:sub(1, #PREFIX) == PREFIX then
				names[#names + 1] = name
			end
		end
		table.sort(names)
		for _, name in ipairs(names) do
			local variant = prototypes[name]
			local base = prototypes[name:sub(#PREFIX + 1)]
			if base and variant.factoriopedia_alternative == base.name then
				variant_surface_conditions.sync(variant, base)
				local rigor_copy = (raw["assembling-machine"] or {})[name .. RIGOR_SUFFIX]
				if type_name == "furnace" and rigor_copy and rigor_copy.factoriopedia_alternative == base.name then
					variant_surface_conditions.sync(rigor_copy, variant)
				end
			end
		end
	end
end

return ears_surface_conditions
