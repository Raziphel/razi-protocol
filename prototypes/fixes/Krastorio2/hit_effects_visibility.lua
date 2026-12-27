local hit_effects_visibility = {}
local helpers = require("prototypes.fixes.common.visibility_helpers")

local ammo_names = {
	"firearm-magazine",
	"piercing-rounds-magazine",
	"kr-rifle-magazine",
	"kr-armor-piercing-rifle-magazine",
	"kr-uranium-rifle-magazine",
	"kr-imersite-rifle-magazine",
	"kr-plutonium-rifle-magazine",
}

local projectile_names = {
	"rocket",
	"explosive-rocket",
	"kr-firearm-magazine-projectile",
	"kr-piercing-rounds-magazine-projectile",
	"kr-rifle-magazine-projectile",
	"kr-armor-piercing-rifle-magazine-projectile",
	"kr-uranium-rifle-magazine-projectile",
	"kr-imersite-rifle-magazine-projectile",
	"kr-plutonium-rifle-magazine-projectile",
}

-- Krastorio 2 2.1.4 rewrites hit effects without the base game's only_when_visible flag (prototypes/updates/base/
-- projectiles.lua:112-173 and ammo.lua:5-51), so explosions are created where nobody can see them, including platforms.
-- With kr-realistic-weapons, K2 defines magazines and projectiles in weapons-realistic.lua, then Krastorio2-spaced-out
-- does the same in its file of that name. Cerys copies the plutonium magazine and projectile from uranium
-- (compat/krastorio-2-data-updates.lua:84-122). uranium-rounds-magazine is not listed because the base game has no flag.
function hit_effects_visibility.data_final_fixes()
	local raw = data and data.raw or {}
	for _, name in ipairs(ammo_names) do
		local prototype = raw.ammo and raw.ammo[name]
		local changed = prototype and helpers.flag_visual_explosions(prototype.ammo_type) or 0
		if changed > 0 then
			log("razi-protocol: " .. name .. " creates " .. changed .. " hit explosions only near players")
		end
	end
	for _, name in ipairs(projectile_names) do
		local prototype = raw.projectile and raw.projectile[name]
		local changed = prototype and helpers.flag_visual_explosions(prototype.action) or 0
		if changed > 0 then
			log("razi-protocol: " .. name .. " creates " .. changed .. " hit explosions only near players")
		end
	end
end

return hit_effects_visibility
