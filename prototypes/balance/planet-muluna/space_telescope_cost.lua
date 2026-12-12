-- Muluna gives the telescope every input of the base lab with
-- PlanetsLib.add_science_packs_from_vanilla_lab_to_technology, so its cost grows with each mod that adds a pack.
-- Razi prices it with one Deep Space card per unit at about the same pack count.
local space_telescope_cost = {}

function space_telescope_cost.data_final_fixes()
	local technologies = data.raw.technology or {}
	local telescope = technologies["muluna-space-telescope"]
	if not telescope then
		log("razi-protocol: muluna-space-telescope not found; leaving research cost unchanged")
		return
	end
	if not telescope.unit then
		log("razi-protocol: muluna-space-telescope has no research unit; leaving research cost unchanged")
		return
	end
	if not data.raw.tool or not data.raw.tool["deep-space-tech-card"] then
		log("razi-protocol: deep-space-tech-card not found; leaving muluna-space-telescope research cost unchanged")
		return
	end

	local previous_pack_count = #(telescope.unit.ingredients or {})
	telescope.unit.ingredients = {{"deep-space-tech-card", 1}}
	telescope.unit.count = 1250
	telescope.unit.time = 60
	telescope.unit.count_formula = nil

	log("razi-protocol: muluna-space-telescope costs 1250 x deep-space-tech-card in place of "
		.. previous_pack_count .. " packs")
end

return space_telescope_cost
