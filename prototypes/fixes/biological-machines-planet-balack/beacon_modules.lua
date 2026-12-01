-- biological-machines-planet-balack/data.lua:49 defines bm-ai; module-category-defaults/autodetect.lua:72-76
-- makes otherwise unclaimed module categories available as defaults for module-enabled prototypes.
-- tenebris-prime/prototypes/entity/entities.lua:3-6 copies the vanilla beacon and gives the copy productivity effects.
-- This fix removes bm-ai from every beacon because Balack AI blocks are not intended for beacons.
-- The tenebris-allow-quality-modules-in-biobeacon setting lets the player choose quality for biobeacon (tenebris-prime_1.3.22/prototypes/entity/entities.lua:42-44), so only productivity is removed and other effects stay.
local beacon_modules = {}

local function remove_category(categories, name)
	if type(categories) ~= "table" then
		return false
	end

	local changed = false
	for index = #categories, 1, -1 do
		if categories[index] == name then
			table.remove(categories, index)
			changed = true
		end
	end

	return changed
end

function beacon_modules.data_final_fixes()
	local raw = data and data.raw or {}
	local beacons = raw.beacon
	if not beacons then
		return
	end

	for name, beacon in pairs(beacons) do
		if remove_category(beacon.allowed_module_categories, "bm-ai") then
			log("razi-protocol: removed bm-ai from " .. name .. " allowed_module_categories")
		end
	end

	local biobeacon = beacons.biobeacon
	if biobeacon and remove_category(biobeacon.allowed_effects, "productivity") then
		log("razi-protocol: removed productivity from biobeacon allowed_effects")
	end
end

return beacon_modules
