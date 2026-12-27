local asteroid_explosions_visibility = {}
local helpers = require("prototypes.fixes.common.visibility_helpers")

-- The base game flags asteroid and asteroid-chunk death explosions (space-age/prototypes/entity/asteroid.lua:243).
-- These mods copied the code before that flag existed: razi-more-asteroids, razi-rocket-reusability,
-- bellicos-and-aegis, secretas, planetaris-hyarion, ribbonia, and Imersite-Asteroids.
function asteroid_explosions_visibility.data_final_fixes()
	for _, type_name in ipairs({"asteroid", "asteroid-chunk"}) do
		local prototypes = data.raw[type_name] or {}
		local names = {}
		for name in pairs(prototypes) do
			names[#names + 1] = name
		end
		table.sort(names)
		for _, name in ipairs(names) do
			local changed = helpers.flag_visual_explosions(prototypes[name].dying_trigger_effect)
			if changed > 0 then
				log("razi-protocol: " .. name .. " creates " .. changed .. " hit explosions only near players")
			end
		end
	end
end

return asteroid_explosions_visibility
