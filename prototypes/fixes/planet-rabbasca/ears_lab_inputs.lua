-- planet-rabbasca 0.24.4 copies every lab into an E.A.R.S. variant "harene-infused-<lab>" in its data-final-fixes
-- (data-final-fixes.lua:39, api.lua:173-200), with a deep copy of the inputs the lab has at that moment. Mods loaded
-- later still add their science packs to the original labs, and this mod tiers the system cards across them
-- (prototypes/industry/cards/system_card_laboratories.lua), so the variants miss those packs: the E.A.R.S. biolab took
-- neither the system cards nor about sixty other packs of the biolab. Each variant takes the inputs of its lab.
local ears_lab_inputs = {}

local PREFIX = "harene-infused-"

local function same(a, b)
	if #a ~= #b then
		return false
	end
	for index, value in ipairs(a) do
		if b[index] ~= value then
			return false
		end
	end
	return true
end

function ears_lab_inputs.data_final_fixes()
	local labs = data.raw.lab or {}
	local names = {}
	for name in pairs(labs) do
		names[#names + 1] = name
	end
	table.sort(names)
	for _, name in ipairs(names) do
		local variant = labs[name]
		local original = name:sub(1, #PREFIX) == PREFIX and labs[name:sub(#PREFIX + 1)]
		if original and variant.factoriopedia_alternative == original.name and original.inputs
			and not same(variant.inputs or {}, original.inputs) then
			local inputs = {}
			for index, input in ipairs(original.inputs) do
				inputs[index] = input
			end
			log("razi-protocol: " .. name .. " takes the " .. #inputs .. " inputs of " .. original.name
				.. " instead of " .. #(variant.inputs or {}))
			variant.inputs = inputs
		end
	end
end

return ears_lab_inputs
