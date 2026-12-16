-- Smart_Inserters 2.1.0 blacklists RenaiTransportation (Smart_Inserters/scripts/si_util.lua:8), but only its hotkeys check
-- that list (control.lua:937): on_gui_opened builds the panel for every inserter (control.lua:73-80). SI takes the range
-- of the panel from the drop vector (scripts/inserter_functions.lua:45-80), which is 15.2 tiles on a Renai thrower
-- (RenaiTransportation/data-final-fixes.lua:540), so with the pinned range adder "inserter" the pickup reaches 6 tiles
-- (scripts/inserter_functions.lua:439-457) and the arm stretches over whole machines. Renai sets allow_custom_vectors
-- itself (data-final-fixes.lua:541) for its throw range, so the prototype stays as it is; the panel is hidden instead.
-- Copies of the throwers keep "RTThrower-" in their name (bioluminescent-, harene-infused-, _panglia_fast_version).
-- Pasted settings can still change a thrower. Remove this when Smart_Inserters checks its blacklist in on_gui_opened.

local renai_throwers = {}

---@param name string
local function is_renai_inserter(name)
	return name:find("RTThrower-", 1, true) ~= nil or name:find("PlayerLauncher", 1, true) == 1
end

function renai_throwers.is_needed()
	return script.active_mods["Smart_Inserters"] ~= nil and script.active_mods["RenaiTransportation"] ~= nil
end

---@param event EventData.on_gui_opened
function renai_throwers.on_gui_opened(event)
	local entity = event.entity
	if not entity or not entity.valid then
		return
	end
	local name = entity.type == "entity-ghost" and entity.ghost_name or entity.name
	if not is_renai_inserter(name) then
		return
	end

	local player = game.get_player(event.player_index)
	if not player or not player.gui or not player.gui.relative then
		return
	end

	local panel = player.gui.relative.smart_inserters
	if panel and panel.valid then
		panel.visible = false
	end
end

return renai_throwers
