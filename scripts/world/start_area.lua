local starting_area=require("lib.starting_area")

local M={}

function M.wanted()
	local mod_data=prototypes and prototypes.mod_data
	local entry=mod_data and mod_data[starting_area.MOD_DATA]
	return entry and entry.data and entry.data.starting_area or nil
end

---@param surface LuaSurface?
---@param value any
function M.apply_surface(surface,value)
	if not surface or not surface.valid or surface.planet==nil
		or surface.generate_with_lab_tiles or type(value)~="number" or value<=0 then
		return false
	end

	local settings=surface.map_gen_settings
	if not settings or settings.starting_area~=1 then return false end
	settings.starting_area=value
	surface.map_gen_settings=settings
	log("razi-protocol: start area "..tostring(value)
		.." for new chunks of "..tostring(surface.name))
	return true
end

function M.enemy_prototypes()
	local names={}
	local entities=prototypes.get_entity_filtered({
		{filter="type",type="unit-spawner"},
		{filter="type",type="turret"}
	})
	for name,prototype in pairs(entities) do
		local autoplace=prototype.autoplace_specification
		if autoplace and autoplace.force=="enemy" then
			names[#names+1]=name
		end
	end
	table.sort(names)
	return names
end

function M.on_init()
	local value=M.wanted()
	if value==nil then return end
	local names
	if game.tick==0 then names=M.enemy_prototypes() end
	for _,surface in pairs(game.surfaces) do
		local changed=M.apply_surface(surface,value)
		if changed and names and #names>0 then
			-- At tick 0 there are no players or player-built entities. On an existing save, enemies are left alone.
			-- Script-created entities without autoplace are not removed or regenerated.
			for _,entity in ipairs(surface.find_entities_filtered({name=names,force="enemy"})) do
				entity.destroy()
			end
			surface.regenerate_entity(names)
		end
	end
end

---@param event EventData.on_surface_created?
function M.on_surface_created(event)
	local value=M.wanted()
	if value==nil or not event then return false end
	local surface=game.surfaces[event.surface_index]
	return M.apply_surface(surface,value)
end

return M
