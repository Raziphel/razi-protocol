-- ribbonia/prototypes/entity/machines.lua:435-442 sets ribbonia-beacon distribution_effectivity to 3.
-- Rabbasca copies it before this pass (planet-rabbasca/api.lua:173-200), so apply the same balance to that copy.
local beacon = {}

function beacon.data_final_fixes()
	local prototypes = data and data.raw and data.raw.beacon or {}
	for _, name in ipairs({"ribbonia-beacon", "harene-infused-ribbonia-beacon"}) do
		local prototype = prototypes[name]
		if prototype and prototype.distribution_effectivity == 3 then
			prototype.distribution_effectivity = 2
			log("razi-protocol: " .. name .. " distribution_effectivity changed from 3 to 2")
		end
	end
end

return beacon
