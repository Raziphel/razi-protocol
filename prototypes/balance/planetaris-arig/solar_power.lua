-- planetaris-arig-1.1.47/prototypes/entities/entities.lua:1138,1373 sets both solar panels to 120kW.
-- This fix raises both panels to 350kW only while they remain at 120kW, because they are weaker than ordinary panels despite their higher cost.
local solar_power = {}

local TARGET_PRODUCTION = "350kW"
local PANEL_NAMES = {
	"planetaris-advanced-solar-panel",
	"planetaris-supported-solar-panel",
}

function solar_power.data_final_fixes()
	local panels = data and data.raw and data.raw["solar-panel"]
	if not panels then
		return
	end

	for _, name in ipairs(PANEL_NAMES) do
		local panel = panels[name]
		if panel and panel.production == "120kW" then
			panel.production = TARGET_PRODUCTION
			log("razi-protocol: " .. name .. " production changed from 120kW to 350kW")
		end
	end
end

return solar_power
