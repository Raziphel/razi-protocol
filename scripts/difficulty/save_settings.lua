local M = {}

-- short_spoilage.lua compensates prototypes for the map modifier. Old saves without Razi's marker and with the default
-- modifier of 1 take the selected value; another value may be the player's choice. Razi 3.4.0-3.6.1 wrote the
-- selected modifier unconditionally, so those saves already have an implicit ownership marker.
-- The original ESI changed the research price multiplier while researching; the fork resets it to 1 on its first
-- configuration change from 1.1.0 onward (exotic-space-industries-razi/control.lua:276-283). Saves reset before this
-- fix stay untouched: that reset cannot be distinguished from a player's choice.
local function version_parts(version)
	if type(version) ~= "string" then
		return nil
	end

	local major, minor, patch = version:match("^(%d+)%.(%d+)%.(%d+)$")
	if not major then
		return nil
	end

	return tonumber(major), tonumber(minor), tonumber(patch)
end

local function version_less_than(version, target)
	local major, minor, patch = version_parts(version)
	local target_major, target_minor, target_patch = version_parts(target)
	if not major or not target_major then
		return false
	end

	if major ~= target_major then
		return major < target_major
	end
	if minor ~= target_minor then
		return minor < target_minor
	end
	return patch < target_patch
end

---@param event ConfigurationChangedData?
local function last_razi_version_wrote_spoil_modifier(event)
	local changes = event and event.mod_changes
	local razi = changes and changes["razi-protocol"]
	local old_version = razi and razi.old_version
	return type(old_version) == "string" and not version_less_than(old_version, "3.4.0")
end

-- The fork resets the price only in a save that has the old scaling state: the fork was older than 1.1.0, or it takes
-- over from the original in this change (a replaced mod stays in mod_changes, as removed). It leaves exactly 1, so any
-- other price is the player's.
local function fork_reset_price(event, price)
	if price ~= 1 then
		return false
	end
	local changes = event and event.mod_changes
	local fork = changes and changes["exotic-space-industries-razi"]
	if not fork then
		return false
	end
	if fork.old_version then
		return version_less_than(fork.old_version, "1.1.0")
	end

	local original = changes["exotic-space-industries"]
	return original ~= nil and original.old_version ~= nil and original.new_version == nil
end

function M.on_configuration_changed(event)
	local entry = prototypes and prototypes.mod_data and prototypes.mod_data["razi-difficulty"]
	if not entry then
		return
	end

	local saved_difficulty = game.difficulty_settings
	local spoil_time_modifier = entry.data.spoil_time_modifier
	if type(spoil_time_modifier) ~= "number" then
		return
	end
	local applied = storage and storage.razi_spoil_time_modifier_applied
	local last_configured = storage and storage.razi_spoil_time_modifier_last_configured
	local spoil_time_modifier_changed = type(last_configured) ~= "number"
		or last_configured ~= spoil_time_modifier
	local has_no_spoil_marker = applied == nil and last_configured == nil
	local initial_spoil_time_modifier = saved_difficulty.spoil_time_modifier
	if has_no_spoil_marker and storage and type(initial_spoil_time_modifier) == "number" then
		if last_razi_version_wrote_spoil_modifier(event) then
			-- Razi 3.4.0-3.6.1 always wrote the selected level into the save.
			-- The saved value may have been changed by the player since that write.
			applied = spoil_time_modifier
			storage.razi_spoil_time_modifier_applied = applied
		elseif initial_spoil_time_modifier == 1 then
			if spoil_time_modifier ~= 1 then
				saved_difficulty.spoil_time_modifier = spoil_time_modifier
				storage.razi_spoil_time_modifier_applied = spoil_time_modifier
				storage.razi_spoil_time_modifier_last_configured = spoil_time_modifier
				log("razi-protocol: spoil time modifier 1 -> " .. tostring(spoil_time_modifier)
					.. " (save without Razi marker)")
				game.print({ "razi-difficulty.spoil-time-set", spoil_time_modifier })
				applied = spoil_time_modifier
			else
				-- Record the legacy default too, so a later level change can follow it.
				storage.razi_spoil_time_modifier_applied = 1
				applied = 1
			end
		end
	end
	-- A save with a marker follows a new setting only while its current value is still the one Razi applied.
	if type(applied) == "number"
		and saved_difficulty.spoil_time_modifier == applied
		and applied ~= spoil_time_modifier then
		local old_value = saved_difficulty.spoil_time_modifier
		saved_difficulty.spoil_time_modifier = spoil_time_modifier
		storage.razi_spoil_time_modifier_applied = spoil_time_modifier
		log("razi-protocol: spoil time modifier " .. tostring(old_value) .. " -> " .. tostring(spoil_time_modifier))
	end

	local saved_spoil_time_modifier = saved_difficulty.spoil_time_modifier
	if spoil_time_modifier_changed
		and type(saved_spoil_time_modifier) == "number"
		and saved_spoil_time_modifier ~= spoil_time_modifier then
		game.print({ "razi-difficulty.spoil-time-kept", tostring(saved_spoil_time_modifier), spoil_time_modifier })
	end
	if storage then
		storage.razi_spoil_time_modifier_last_configured = spoil_time_modifier
	end

	if fork_reset_price(event, saved_difficulty.technology_price_multiplier) then
		local technology_price_multiplier = entry.data.technology_price_multiplier
		if type(technology_price_multiplier) == "number"
			and saved_difficulty.technology_price_multiplier ~= technology_price_multiplier then
			local old_value = saved_difficulty.technology_price_multiplier
			saved_difficulty.technology_price_multiplier = technology_price_multiplier
			log("razi-protocol: technology price multiplier " .. tostring(old_value) .. " -> " .. tostring(technology_price_multiplier))
			game.print({ "razi-difficulty.price-restored", technology_price_multiplier })
		end
	end
end

-- A new map has already received its selected value from Razi's map preset.
function M.on_init()
	local entry = prototypes and prototypes.mod_data and prototypes.mod_data["razi-difficulty"]
	local value = entry and entry.data and entry.data.spoil_time_modifier
	local current = game and game.difficulty_settings and game.difficulty_settings.spoil_time_modifier
	if type(value) == "number" and storage then
		storage.razi_spoil_time_modifier_last_configured = value
		if current == value then
			storage.razi_spoil_time_modifier_applied = value
		end
	end
end

return M
