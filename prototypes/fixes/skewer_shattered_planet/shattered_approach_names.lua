-- Skewer Shattered Planet 1.0.42 makes its own planet "Shattered Planet" and renames the Space Age location
-- `shattered-planet` to "Shattered Planet approach", but only in its English locale (locale/en/skewer_shattered_planet.cfg:18).
-- In Russian both are "Разрушенная планета", and the technology of biological-machines-planet-balack that opens the Space
-- Age location reads like Skewer's own planet discovery. With Skewer, both get names of the approach from
-- locale/ru/skewer_shattered_planet.cfg. The keys are Russian only: other languages keep the names of Skewer (en, pl),
-- Balack and Space Age through the "?" fallback. A plain locale key of razi would rename the location without Skewer too.
local compat = {}

local renames = {
	{type = "space-location", name = "shattered-planet", key = "space-location-name.razi-shattered-approach",
		fallback = "space-location-name.shattered-planet"},
	{type = "technology", name = "bm-planet-discovery-shattered-planet",
		key = "technology-name.razi-shattered-approach-discovery",
		fallback = "technology-name.bm-planet-discovery-shattered-planet"},
}

function compat.data_final_fixes()
	if not (mods and mods["skewer_shattered_planet"]) then
		return
	end

	for _, entry in ipairs(renames) do
		local prototype = data.raw[entry.type] and data.raw[entry.type][entry.name]
		if prototype and prototype.localised_name == nil then
			prototype.localised_name = {"?", {entry.key}, {entry.fallback}}
			log("razi-protocol: " .. entry.type .. " " .. entry.name .. " is named " .. entry.key)
		end
	end
end

return compat
