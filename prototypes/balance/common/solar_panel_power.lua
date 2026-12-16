-- Bellicos & Aegis sets the beryllium panel to 250kW in prototypes/entity/beryllium-solar-panel.lua:71.
-- 248k-Redux sets el_solar to 80kW or 100kW in prototypes/electronic/el_solar.lua:10, based on el_solar_power_output.
-- Tiny Solar copies the beryllium panel at 0.039x in Tiny_Solar compat.lua:1225 during data-updates, before this pass.
-- Krastorio 2 sets the base panel to 100kW in prototypes/updates/base/entities.lua:419 (11.1kW per tile for 3x3).
-- These panels produce less per tile; change each value only while it still matches the source string.
local M = {}

local PANEL_CHANGES = {
	{name = "beryllium-solar-panel", from = "250kW", to = "300kW"},
	{name = "tiny-beryllium-solar-panel", from = "9.75kW", to = "11.7kW"},
	{name = "el_solar", from = "80kW", to = "120kW"},
	{name = "el_solar", from = "100kW", to = "120kW"},
}

function M.data_final_fixes()
	local panels = data and data.raw and data.raw["solar-panel"]
	if not panels then
		return
	end

	for _, change in ipairs(PANEL_CHANGES) do
		local panel = panels[change.name]
		if panel and panel.production == change.from then
			panel.production = change.to
			log("razi-protocol: " .. change.name .. " production changed from " .. change.from .. " to " .. change.to)
		end
	end
end

return M
