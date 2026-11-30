-- biological-machines-planet-balack/data.lua:49 defines bm-ai; module-category-defaults/autodetect.lua:72-76
-- makes otherwise unclaimed module categories available as defaults for module-enabled prototypes.
-- tenebris-prime/prototypes/entity/entities.lua:3-6 copies the vanilla beacon and gives the copy productivity effects.
-- This fix removes bm-ai from every beacon because Balack AI blocks are not intended for beacons. If biobeacon allows productivity, it copies the vanilla beacon's allowed effects so it cannot transfer productivity.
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

local function contains(list, value)
	for _, entry in ipairs(list or {}) do
		if entry == value then
			return true
		end
	end
	return false
end

local function copy_list(list)
	local copy = {}
	for index, value in ipairs(list) do
		copy[index] = value
	end
	return copy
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
	local vanilla_beacon = beacons.beacon
	if biobeacon and vanilla_beacon
		and type(biobeacon.allowed_effects) == "table"
		and contains(biobeacon.allowed_effects, "productivity")
		and type(vanilla_beacon.allowed_effects) == "table" then
		biobeacon.allowed_effects = copy_list(vanilla_beacon.allowed_effects)
		log("razi-protocol: copied beacon allowed_effects to biobeacon")
	end
end

return beacon_modules
