-- maraxsis_1.43.2/prototypes/collision-mask.lua:111-143 limits machine rules to layers known to Maraxsis.
-- That excludes tiles from other mods such as the Balack pool and Solar Halo foundation. The Maraxsis restriction
-- itself stays in colliding_tiles; nulls-k2so-tweaks reads the is_maraxsis_rule marker.
local tile_rules = {}

function tile_rules.data_final_fixes()
	if not (data and data.raw and defines and defines.prototypes and defines.prototypes.entity) then
		return
	end

	local changed_rules = {}
	local changed_prototypes = 0
	for type_name in pairs(defines.prototypes.entity) do
		local entities = data.raw[type_name] or {}
		for _, entity in pairs(entities) do
			local changed = false
			for _, rule in pairs(entity.tile_buildability_rules or {}) do
				if type(rule) == "table" and rule.is_maraxsis_rule == true then
					if type(rule.required_tiles) == "table" and next(rule.required_tiles) ~= nil then
						rule.required_tiles = nil
						changed_rules[rule] = true
					end
					if changed_rules[rule] then
						changed = true
					end
				end
			end
			if changed then
				changed_prototypes = changed_prototypes + 1
			end
		end
	end

	if changed_prototypes > 0 then
		log("razi-protocol: machines under Maraxsis rules may stand on tiles of other mods ("
			.. changed_prototypes .. " prototypes)")
	end
end

return tile_rules
