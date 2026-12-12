local belt_capacity_name = {}

local TECHNOLOGY = "tellus-transport-belt-capacity-3"
local BASE_NAME = "technology-name.transport-belt-capacity"
local DISTINCT_NAME = "technology-name.tellus-transport-belt-capacity-3"

-- planetaris-tellus_1.1.19/prototypes/technology.lua:310 assigns the base-game name to this technology.
function belt_capacity_name.data_final_fixes()
	local technology = data and data.raw and data.raw.technology and data.raw.technology[TECHNOLOGY]
	local current_name = technology and technology.localised_name
	if type(current_name) == "table" and #current_name == 1 and current_name[1] == BASE_NAME then
		technology.localised_name = {DISTINCT_NAME}
		log("razi-protocol: tellus-transport-belt-capacity-3 uses its distinct belt-capacity name")
	end
end

return belt_capacity_name
