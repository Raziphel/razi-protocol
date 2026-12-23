-- Rubia blacklists Return-Inserter's return-inserter after Panglia copies it
-- (rubia/prototypes/data-script/rubia-surface-blacklist.lua:43).
local inserter_surface_conditions = {}

function inserter_surface_conditions.data_final_fixes()
	require("prototypes.fixes.common.variant_surface_conditions").sync_panglia_inserters()
end

return inserter_surface_conditions
