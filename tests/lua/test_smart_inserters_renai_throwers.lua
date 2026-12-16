---@diagnostic disable: lowercase-global, missing-fields, param-type-mismatch, assign-type-mismatch
-- Checks that the Smart Inserters panel is hidden on Renai Transportation throwers and their copies.
-- Run from the mod root with the library bootstrap: tests/run.sh
package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(ok, message)
	if not ok then
		error(message, 2)
	end
end

local registrations = {}
local players = {}
rawset(_G, "defines", { events = { on_gui_opened = 41 } })
---@type table
local fake_script = { active_mods = { Smart_Inserters = "2.1.0", RenaiTransportation = "2.3.5" } }
rawset(_G, "script", fake_script)
rawset(_G, "game", { get_player = function(index) return players[index] end })

local throwers = require("scripts.compatibility.Smart_Inserters.renai_throwers")
local si_events = require("scripts.events.smart_inserters")
local events = {
	on_event = function(_, event_id, handler)
		registrations[#registrations + 1] = { event_id = event_id, handler = handler }
	end,
}

si_events.register(events)
check(#registrations == 1 and registrations[1].event_id == defines.events.on_gui_opened,
	"Smart Inserters and Renai should register one GUI-opened handler")
check(registrations[1].handler == throwers.on_gui_opened, "the thrower handler was not registered")

fake_script.active_mods.RenaiTransportation = nil
si_events.register(events)
fake_script.active_mods.RenaiTransportation = "2.3.5"
fake_script.active_mods.Smart_Inserters = nil
si_events.register(events)
check(#registrations == 1, "the thrower handler should require both mods")
fake_script.active_mods.Smart_Inserters = "2.1.0"

local panel = { valid = true, visible = true }
players[1] = { gui = { relative = { smart_inserters = panel } } }

local function opened(entity)
	panel.visible = true
	throwers.on_gui_opened({ player_index = 1, entity = entity })
	return panel.visible
end

-- Names from a pack dump with Renai Transportation 2.3.5, Tenebris, Rabbasca and Panglia.
for _, name in ipairs({
	"RTThrower-inserter", "RTThrower-fast-inserter", "RTThrower-PrimerThrower", "RTThrower-EjectorHatchRT",
	"bioluminescent-RTThrower-long-handed-inserter", "harene-infused-RTThrower-bulk-inserter",
	"RTThrower-burner-inserter_panglia_fast_version", "PlayerLauncher", "PlayerLauncher_panglia_fast_version",
}) do
	check(opened({ valid = true, type = "inserter", name = name }) == false, "panel should be hidden on " .. name)
end
check(opened({ valid = true, type = "entity-ghost", name = "entity-ghost", ghost_name = "RTThrower-inserter" }) == false,
	"panel should be hidden on a thrower ghost")

for _, name in ipairs({ "inserter", "fast-inserter", "long-handed-inserter", "bioluminescent-inserter" }) do
	check(opened({ valid = true, type = "inserter", name = name }) == true, "panel should stay visible on " .. name)
end
check(opened({ valid = true, type = "entity-ghost", name = "entity-ghost", ghost_name = "fast-inserter" }) == true,
	"panel should stay visible on an inserter ghost")

check(pcall(throwers.on_gui_opened, { player_index = 1 }), "missing event.entity should be ignored")
check(pcall(throwers.on_gui_opened, { player_index = 1, entity = { valid = false, name = "RTThrower-inserter" } }),
	"invalid entities should be ignored")
players[2] = { gui = { relative = {} } }
check(pcall(throwers.on_gui_opened,
	{ player_index = 2, entity = { valid = true, type = "inserter", name = "RTThrower-inserter" } }),
	"a missing Smart Inserters panel should be ignored")

print("test_smart_inserters_renai_throwers: ok")
