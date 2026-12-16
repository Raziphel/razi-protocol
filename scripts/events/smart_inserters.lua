-- Smart Inserters opens its panel on every inserter; hide it where another mod owns the vectors.
local vehicle_wagon_ramp = require("scripts.compatibility.Smart_Inserters.vehicle_wagon_ramp")
local renai_throwers = require("scripts.compatibility.Smart_Inserters.renai_throwers")

local event = {}

---@param events RaziEventRegistry
function event.register(events)
	if vehicle_wagon_ramp.is_needed() then
		events:on_event(defines.events.on_gui_opened, vehicle_wagon_ramp.on_gui_opened)
	end
	if renai_throwers.is_needed() then
		events:on_event(defines.events.on_gui_opened, renai_throwers.on_gui_opened)
	end
end

return event
