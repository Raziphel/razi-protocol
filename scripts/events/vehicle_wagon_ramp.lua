-- Smart Inserters opens its panel on loading ramps; close only that panel.
local vehicle_wagon_ramp = require("scripts.compatibility.Smart_Inserters.vehicle_wagon_ramp")

local event = {}

function event.register(events)
	if vehicle_wagon_ramp.is_needed() then
		events:on_event(defines.events.on_gui_opened, vehicle_wagon_ramp.on_gui_opened)
	end
end

return event
