local M = {}

-- BZ Carbon marks graphite-synthesis for recycling only when vacuum exists (bzcarbon/carbon-recipe-updates.lua:50-52),
-- and BZ Titanium or BZ Zirconium add it. bz_vanilla_recipes.lua:91-106 sets the same flag for bz-tabula-rasa;
-- BZ Carbon's util.redo_recycling() in data-updates.lua:32 and data-final-fixes.lua:202 then rebuilds graphite-recycling after K2.
function M.data()
	if not (mods and mods["bzcarbon"]) then
		return
	end

	local recipes = data and data.raw and data.raw.recipe or {}
	local graphite = recipes.graphite
	local synthesis = recipes["graphite-synthesis"]
	if not (graphite and synthesis and graphite.auto_recycle == false) then
		return
	end

	---@diagnostic disable-next-line: undefined-field
	if synthesis.redo_recycling ~= true then
		---@diagnostic disable-next-line: inject-field
		synthesis.redo_recycling = true
		if log then
			log("razi-protocol: graphite-synthesis is marked for the recycling rebuild of BZ: "
				.. "PlanetAthos's graphite recipe has auto_recycle = false")
		end
	end
end

return M
