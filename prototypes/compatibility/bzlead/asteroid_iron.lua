local M = {}

-- BZ Lead turns the iron of metallic asteroid crushing into lead and adds alternative-metallic-asteroid-crushing
-- (10 lead ore and 7 iron ore) next to it (bzlead/lead-asteroid-updates.lua:9-44). Crushing Industry hides that
-- alternative and gives the base recipe 10 iron ore at 35 % instead (crushing-industry/prototypes/compat/
-- bz-ores-updates.lua:12-27), so a platform gets 3.5 iron ore per chunk instead of 20. Unlike tin and carbon
-- (crushing-industry-bztin-space, -bzcarbon-space, pinned in common/pinned_foreign_settings.lua) Crushing Industry has
-- no setting for lead, so the alternative is shown again. The metallic-asteroid-crushing technology already unlocks it.
local RECIPE = "alternative-metallic-asteroid-crushing"

function M.data_final_fixes()
	if not (mods and mods["bzlead"] and mods["crushing-industry"] and mods["space-age"]) then
		return
	end

	local recipe = ((data and data.raw or {}).recipe or {})[RECIPE]
	if not (recipe and recipe.hidden == true) then
		return
	end

	recipe.hidden = nil
	if log then
		log("razi-protocol: bz: " .. RECIPE .. " is shown again (Crushing Industry hides it, iron for platforms)")
	end
end

return M
