-- Existing surfaces keep their own map generation settings. BZ's ore_fix writes an empty setting when a Nauvis entry
-- is nil (bztitanium/control-util.lua:193-215), so moved resources need an explicit zero-frequency entry on old saves.
local nauvis_resources = require("lib.nauvis_resources")

local M = {}

---@class RaziNauvisResourceSurfaceWork
---@field surface LuaSurface
---@field settings table
---@field changed boolean

local OFF = {frequency = 0, size = 0, richness = 0}

local function is_off(entry)
	return entry ~= nil and entry.frequency == 0 and entry.size == 0 and entry.richness == 0
end

local function is_empty(entry)
	return type(entry) == "table" and next(entry) == nil
end

---@param value any
local function copy_value(value)
	if type(value) ~= "table" then return value end
	local copy = {}
	for key, entry in pairs(value) do
		copy[key] = copy_value(entry)
	end
	return copy
end

---@param left any
---@param right any
local function same_value(left, right)
	if type(left) ~= "table" or type(right) ~= "table" then
		return left == right
	end
	for key, value in pairs(left) do
		if not same_value(value, right[key]) then return false end
	end
	for key in pairs(right) do
		if left[key] == nil then return false end
	end
	return true
end

local function entity_entries(settings, create)
	local autoplace_settings = settings.autoplace_settings
	if not autoplace_settings then
		if not create then return nil end
		autoplace_settings = {}
		settings.autoplace_settings = autoplace_settings
	end

	local entity = autoplace_settings.entity
	if not entity then
		if not create then return nil end
		entity = {}
		autoplace_settings.entity = entity
	end

	local entries = entity.settings
	if not entries then
		if not create then return nil end
		entries = {}
		entity.settings = entries
	end

	return entries
end

local function control_entries(settings, create)
	local entries = settings.autoplace_controls
	if not entries and create then
		entries = {}
		settings.autoplace_controls = entries
	end
	return entries
end

local function make_entry(settings, name, value, control)
	local entries
	if control then
		entries = control_entries(settings, false)
	else
		entries = entity_entries(settings, false)
	end
	local old = entries and entries[name]
	if value == nil then
		if old == nil then return false end
	elseif is_off(value) then
		if is_off(old) then return false end
	elseif is_empty(value) then
		if is_empty(old) then return false end
	elseif same_value(old, value) then
		return false
	end

	if not entries then
		if control then
			entries = control_entries(settings, true)
		else
			entries = entity_entries(settings, true)
		end
	end
	if not entries then error("map generation settings entry table should exist") end
	entries[name] = value
	return true
end

---@param surfaces table<string, RaziNauvisResourceSurfaceWork>
---@param surface_order string[]
---@param surface LuaSurface?
---@return RaziNauvisResourceSurfaceWork?
local function remember_surface(surfaces, surface_order, surface)
	if not surface then return nil end
	local work = surfaces[surface.name]
	if work then return work end

	local settings = surface.map_gen_settings
	if type(settings) ~= "table" then return nil end
	work = {surface = surface, settings = settings, changed = false}
	surfaces[surface.name] = work
	surface_order[#surface_order + 1] = surface.name
	return work
end

local function set_resource_entry(work, name, value, control)
	if make_entry(work.settings, name, value, control) then
		work.changed = true
		return true
	end
	return false
end

-- A game started while the resource was moved never had a Nauvis entry to remember: use what a new game would get now.
---@param surface LuaSurface
---@param name string
---@return table? entity
---@return table? control
local function default_entries(surface, name)
	local planet = surface.planet
	local settings = planet and planet.prototype.map_gen_settings
	if not settings then return nil, nil end
	local entities = entity_entries(settings, false)
	local controls = control_entries(settings, false)
	return copy_value(entities and entities[name]), copy_value(controls and controls[name])
end

local function clear_state(state, name, location)
	local record = state[name]
	if not record then return false end
	record[location] = nil
	if record.nauvis == nil and record.to == nil then
		state[name] = nil
	end
	return true
end

local function log_change(action, name, surface_name)
	log("razi-protocol: nauvis resources: " .. action .. " " .. name .. " on " .. surface_name)
end

-- Returns the names of surfaces whose map generation settings changed.
function M.apply()
	local state = storage.razi_nauvis_resources
	if not state then
		state = {}
		storage.razi_nauvis_resources = state
	end

	---@type table<string, RaziNauvisResourceSurfaceWork>
	local surfaces = {}
	---@type string[]
	local surface_order = {}
	local changed = {}
	local active_mods = script and script.active_mods or {}
	local entity_prototypes = prototypes and prototypes.entity or {}
	local recipe_prototypes = prototypes and prototypes.recipe or {}
	local control_prototypes = prototypes and prototypes.autoplace_control or {}
	local nauvis = game.surfaces.nauvis

	for _, entry in ipairs(nauvis_resources.moved) do
		local moved = nauvis_resources.is_moved(entry, active_mods, entity_prototypes, recipe_prototypes)
		local has_control = control_prototypes[entry.name] ~= nil
		local record = state[entry.name]

		if nauvis then
			local work = remember_surface(surfaces, surface_order, nauvis)
			if work and moved then
				local entities = entity_entries(work.settings, false)
				local controls = has_control and control_entries(work.settings, false) or nil
				local entity_setting = entities and entities[entry.name]
				local control_setting = controls and controls[entry.name]
				if not is_off(entity_setting) or (has_control and not is_off(control_setting)) then
					if not record or record.nauvis == nil then
						record = record or {}
						record.nauvis = {
							entity = copy_value(entity_setting),
							control = has_control and copy_value(control_setting) or nil,
							control_managed = has_control,
						}
					elseif type(record.nauvis) == "table" then
						if not is_off(entity_setting) then
							record.nauvis.entity = copy_value(entity_setting)
						end
						if has_control and record.nauvis.control_managed and not is_off(control_setting) then
							record.nauvis.control = copy_value(control_setting)
						end
					end
					set_resource_entry(work, entry.name,
						{frequency = OFF.frequency, size = OFF.size, richness = OFF.richness}, false)
					if has_control then
						set_resource_entry(work, entry.name,
							{frequency = OFF.frequency, size = OFF.size, richness = OFF.richness}, true)
					end
					record = record or {}
					state[entry.name] = record
					log_change("switched off", entry.name, "nauvis")
				end
			elseif work and not moved and record and record.nauvis then
				if type(record.nauvis) == "table" then
					local kept = false
					local default_entity, default_control = default_entries(nauvis, entry.name)
					if entity_prototypes[entry.name] then
						local entities = entity_entries(work.settings, false)
						local current = entities and entities[entry.name]
						if is_off(current) then
							set_resource_entry(work, entry.name, copy_value(record.nauvis.entity) or default_entity, false)
						else
							kept = true
						end
					else
						set_resource_entry(work, entry.name, nil, false)
					end
					if record.nauvis.control_managed then
						if has_control then
							local controls = control_entries(work.settings, false)
							local current = controls and controls[entry.name]
							if is_off(current) then
								set_resource_entry(work, entry.name, copy_value(record.nauvis.control) or default_control, true)
							else
								kept = true
							end
						else
							set_resource_entry(work, entry.name, nil, true)
						end
					end
					clear_state(state, entry.name, "nauvis")
					if kept then
						log("razi-protocol: kept " .. entry.name .. " on nauvis (changed after Razi switched it off)")
					else
						log_change("restored", entry.name, "nauvis")
					end
				else
					-- Old saves stored only true; keep their former empty-entry restoration behavior.
					set_resource_entry(work, entry.name,
						entity_prototypes[entry.name] and {} or nil, false)
					if has_control then
						set_resource_entry(work, entry.name, {}, true)
					else
						set_resource_entry(work, entry.name, nil, true)
					end
					clear_state(state, entry.name, "nauvis")
					log_change("restored", entry.name, "nauvis")
				end
			end
		end

		if entry.to then
			local destination = game.surfaces[entry.to]
			if destination then
				local work = remember_surface(surfaces, surface_order, destination)
				if work and moved then
					local entities = entity_entries(work.settings, false)
					if not (entities and entities[entry.name] ~= nil) then
						set_resource_entry(work, entry.name, {}, false)
						if has_control then
							set_resource_entry(work, entry.name, {}, true)
						end
						record = record or {}
						record.to = true
						state[entry.name] = record
						log_change("added", entry.name, entry.to)
					end
				elseif work and not moved and record and record.to == true then
					set_resource_entry(work, entry.name, nil, false)
					set_resource_entry(work, entry.name, nil, true)
					clear_state(state, entry.name, "to")
					log_change("removed", entry.name, entry.to)
				end
			end
		end
	end

	for _, name in ipairs(surface_order) do
		local work = surfaces[name]
		if work and work.changed then
			work.surface.map_gen_settings = work.settings
			changed[#changed + 1] = name
		end
	end

	return changed
end

return M
