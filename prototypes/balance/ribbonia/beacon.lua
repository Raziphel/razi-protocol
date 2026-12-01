-- ribbonia/prototypes/entity/machines.lua:435-442 sets ribbonia-beacon distribution_effectivity to 3.
-- This fix lowers it to 2 only while it remains 3; at the same price, the original value made it 1.5 times as effective as a vanilla beacon.
local beacon = {}

function beacon.data_final_fixes()
	local prototype = data and data.raw and data.raw.beacon and data.raw.beacon["ribbonia-beacon"]
	if prototype and prototype.distribution_effectivity == 3 then
		prototype.distribution_effectivity = 2
		log("razi-protocol: ribbonia-beacon distribution_effectivity changed from 3 to 2")
	end
end

return beacon
