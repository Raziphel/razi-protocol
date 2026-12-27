-- The antimatter reactor stands before the transceiver signal, and promethium science unlocks beyond the system edge.
local helpers = require("prototypes.fixes.common.sanity_helpers")
local replace_technology_ingredient_if_present = helpers.replace_technology_ingredient_if_present
local technology_has_ingredient = helpers.technology_has_ingredient
local remove_technology_ingredient_if_present = helpers.remove_technology_ingredient_if_present
local Science = require("__razi_lib__/lib/science")

local antimatter_deep_space_loop = {}

function antimatter_deep_space_loop.data_final_fixes()
	local reactor = data.raw.technology and data.raw.technology["kr-antimatter-reactor"]
	local unit = reactor and reactor.unit
	if unit and unit.ingredients and technology_has_ingredient("kr-antimatter-reactor", "deep-space-tech-card") then
		if Science.exists("beetlejuice-tech-card") and Science.exists("umbra-tech-card") then
			remove_technology_ingredient_if_present("kr-antimatter-reactor", "deep-space-tech-card")
			Science.add_pack(unit.ingredients, "beetlejuice-tech-card", 1)
			Science.add_pack(unit.ingredients, "umbra-tech-card", 1)
			log("razi-protocol: kr-antimatter-reactor costs Beetlejuice and Umbra cards instead of the Deep Space card")
		else
			replace_technology_ingredient_if_present("kr-antimatter-reactor", "deep-space-tech-card", "promethium-science-pack")
			log("razi-protocol: kr-antimatter-reactor keeps promethium science, a system card is missing")
		end
	end

	-- These technologies stay behind the reactor, so their Promethium price does not block the system edge.
	for _, technology_name in ipairs({
		"kr-antimatter-ammo",
		"kr-antimatter-reactor-equipment",
		"kr-intergalactic-transceiver"
	}) do
		if technology_has_ingredient(technology_name, "deep-space-tech-card") then
			replace_technology_ingredient_if_present(technology_name, "deep-space-tech-card", "promethium-science-pack")
			log("razi-protocol: " .. technology_name .. " costs promethium science instead of the Deep Space card")
		end
	end
end

return antimatter_deep_space_loop
