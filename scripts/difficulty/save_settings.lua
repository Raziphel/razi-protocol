local M = {}

-- short_spoilage.lua compensates prototypes for the map modifier, while a save keeps its own value. The original ESI
-- changed the research price multiplier while researching; the fork resets it to 1 on its first configuration change
-- from 1.1.0 onward (exotic-space-industries-razi/control.lua:276-283). Saves reset before this fix stay untouched:
-- that reset cannot be distinguished from a player's choice.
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

local function should_restore_price(event)
	local changes = event and event.mod_changes
	local change = changes and changes["exotic-space-industries-razi"]
	if not change then
		return false
	end

	return change.old_version == nil or version_less_than(change.old_version, "1.1.0")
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
	if saved_difficulty.spoil_time_modifier ~= spoil_time_modifier then
		local old_value = saved_difficulty.spoil_time_modifier
		saved_difficulty.spoil_time_modifier = spoil_time_modifier
		log("razi-protocol: spoil time modifier " .. tostring(old_value) .. " -> " .. tostring(spoil_time_modifier))
	end

	if should_restore_price(event) then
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

return M
