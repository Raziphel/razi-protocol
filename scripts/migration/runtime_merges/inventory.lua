local common = require("scripts.migration.runtime_merges.common")

local M = {}
local QUICK_BAR_PAGES = 10

---@param item_name string
---@return boolean
local function has_equipment_grid(item_name)
	local prototype = prototypes.item[item_name]
	return prototype and prototype.equipment_grid ~= nil
end

---@param grid LuaEquipmentGrid?
---@param context RaziRuntimeMergeContext
local function process_grid(grid, context)
	if not grid or context.seen_grids[grid] then
		return
	end
	context.seen_grids[grid] = true
	local equipment = common.sorted_values(grid.equipment, function(left, right)
		local left_position, right_position = left.position, right.position
		if left_position.y ~= right_position.y then
			return left_position.y < right_position.y
		end
		if left_position.x ~= right_position.x then
			return left_position.x < right_position.x
		end
	return (left.name or "") < (right.name or "")
	end)
	for _, item in ipairs(equipment) do
		local burner = item.burner
		if burner then
			M.process_inventory(burner.inventory, context, false)
		end
	end
end

---@param inventory LuaInventory
---@param context RaziRuntimeMergeContext
local function replace_inventory_filters(inventory, context)
	if not inventory.is_filtered or not inventory.is_filtered() then
		return
	end
	for index = 1, #inventory do
		local current = inventory.get_filter(index)
		for _, pair in ipairs(context.item_pairs) do
			local replacement = common.replace_item_filter(current, pair.from, pair.to)
			if replacement then
				local accepted = inventory.set_filter(index, replacement)
				if accepted then
					common.record_filter(context)
				else
					common.record_failure(context, pair.from)
				end
				break
			end
		end
	end
end

---@param inventory LuaInventory
---@param contents ItemWithQualityCount[]
---@param context RaziRuntimeMergeContext
local function process_equipment_in_inventory(inventory, contents, context)
	local has_grid_item = false
	for _, item in ipairs(contents) do
		if has_equipment_grid(item.name) then
			has_grid_item = true
			break
		end
	end
	if not has_grid_item then
		return
	end
	for index = 1, #inventory do
		local stack = inventory[index]
		if stack and stack.valid_for_read and has_equipment_grid(stack.name) then
			process_grid(stack.grid, context)
		end
	end
end

---@param inventory LuaInventory
---@param contents ItemWithQualityCount[]
---@param context RaziRuntimeMergeContext
local function process_auto_sorted_items(inventory, contents, context)
	for _, item in ipairs(contents) do
		local pair = context.item_pairs_by_from[item.name]
		if pair then
			local count = item.count
			local quality = common.quality_name(item)
			local inserted = inventory.insert({name = pair.to, count = count, quality = quality})
			local refused = false
			if inserted > 0 then
				local removed = inventory.remove({name = pair.from, count = inserted, quality = quality})
				if removed == inserted then
					common.record_stack(context)
				else
					local rollback_count = inserted - removed
					local rolled_back = inventory.remove({name = pair.to, count = rollback_count, quality = quality})
					if rolled_back < rollback_count then
						common.record_failure(context, pair.from, rollback_count - rolled_back)
					end
					common.record_failure(context, pair.from, count - removed)
					refused = true
				end
			end
			if inserted < count and not refused then
				common.record_manual(context, 1)
			end
		end
	end
end

---@param inventory LuaInventory?
---@param context RaziRuntimeMergeContext
---@param auto_sorted boolean
function M.process_inventory(inventory, context, auto_sorted)
	if not inventory or context.seen_inventories[inventory] then
		return
	end
	context.seen_inventories[inventory] = true

	replace_inventory_filters(inventory, context)
	local contents = inventory.get_contents()
	table.sort(contents, function(left, right)
		if left.name ~= right.name then
			return left.name < right.name
		end
		return common.quality_name(left) < common.quality_name(right)
	end)
	local has_source = false
	for _, item in ipairs(contents) do
		if context.item_pairs_by_from[item.name] then
			has_source = true
			break
		end
	end
	if not has_source and #contents == 0 then
		return
	end

	process_equipment_in_inventory(inventory, contents, context)
	if auto_sorted then
		if has_source then
			process_auto_sorted_items(inventory, contents, context)
		end
		return
	end

	if not has_source then
		return
	end
	for index = 1, #inventory do
		local stack = inventory[index]
		if stack and stack.valid_for_read then
			local pair = context.item_pairs_by_from[stack.name]
			if pair then
				common.try_stack(stack, pair, context)
			end
		end
	end
end

---@param entity_type string
---@param inventory_index defines.inventory
---@return boolean
local function auto_sorted_inventory(entity_type, inventory_index)
	local inventory = defines.inventory
	return (entity_type == "space-platform-hub" and inventory_index == inventory.hub_main)
		or (entity_type == "cargo-landing-pad" and inventory_index == inventory.cargo_landing_pad_main)
end

---@param entity LuaEntity
---@param context RaziRuntimeMergeContext
local function process_linked_container(entity, context)
	local force = entity.force
	if not force or not force.get_linked_inventory or not entity.link_id then
		return
	end
	local prototype_name = entity.prototype.name
	local key = tostring(force.index) .. ":" .. prototype_name .. ":" .. tostring(entity.link_id)
	if context.seen_linked[key] then
		return
	end
	context.seen_linked[key] = true
	local inventory = force.get_linked_inventory(prototype_name, entity.link_id)
	if inventory then
		M.process_inventory(inventory, context, false)
	end
end

---@param entity LuaEntity
---@param context RaziRuntimeMergeContext
function M.process_entity(entity, context)
	local key = common.entity_key(entity)
	if context.seen_entities[key] then
		return
	end
	context.seen_entities[key] = true
	if context.skip_inventories[key] then
		return
	end

	if entity.type == "linked-container" then
		process_linked_container(entity, context)
	else
		local maximum = entity.get_max_inventory_index and entity.get_max_inventory_index()
		for _, inventory_id in ipairs(maximum and common.inventories_through(maximum) or {}) do
			local inventory = entity.get_inventory(inventory_id)
			M.process_inventory(inventory, context, auto_sorted_inventory(entity.type, inventory_id))
		end
	end
	process_grid(entity.grid, context)

	local rocket = entity.type == "rocket-silo" and entity.rocket or nil
	if rocket and rocket.cargo_pod then
		M.process_entity(rocket.cargo_pod, context)
	end

	local driver
	if entity.type == "car" or entity.type == "spider-vehicle" then
		driver = entity.get_driver()
	end
	local passenger
	if entity.type == "car" or entity.type == "spider-vehicle" or entity.type == "cargo-pod" then
		passenger = entity.get_passenger()
	end
	if driver and driver.object_name ~= "LuaPlayer" then
		M.process_entity(driver, context)
	end
	if passenger and passenger.object_name ~= "LuaPlayer" then
		M.process_entity(passenger, context)
	end
end

---@param player LuaPlayer
---@param context RaziRuntimeMergeContext
local function process_player_filters(player, context)
	local cursor_ghost = player.cursor_ghost
	for _, pair in ipairs(context.item_pairs) do
		local replacement = common.replace_item_id_quality(cursor_ghost, pair.from, pair.to)
		if replacement then
			player.cursor_ghost = replacement
			if player.cursor_ghost and common.item_name(player.cursor_ghost) == pair.to
				and common.quality_name(player.cursor_ghost) == common.quality_name(replacement)
			then
				common.record_filter(context)
			else
				common.record_failure(context, pair.from)
			end
			break
		end
	end

	local width = player.quick_bar_width or 0
	for page = 1, QUICK_BAR_PAGES do
		for slot_index = 1, width do
			local slot = player.get_quick_bar_slot(page, slot_index)
			if slot and (slot.type == "filter" or slot.type == "remote") then
				for _, pair in ipairs(context.item_pairs) do
					local replacement = common.replace_item_filter(slot.filter, pair.from, pair.to)
					if replacement then
						local updated = common.copy(slot)
						updated.filter = replacement
						player.set_quick_bar_slot(page, slot_index, updated)
						if common.equal(player.get_quick_bar_slot(page, slot_index), updated) then
							common.record_filter(context)
						else
							common.record_failure(context, pair.from)
						end
						break
					end
				end
			end
		end
	end
end

---@return LuaPlayer[]
function M.sorted_players()
	return common.sorted_values(game.players, function(left, right)
		return left.index < right.index
	end)
end

---@param context RaziRuntimeMergeContext
---@param players LuaPlayer[]?
function M.process_players(context, players)
	players = players or M.sorted_players()
	for _, player in ipairs(players) do
		local maximum = player.get_max_inventory_index and player.get_max_inventory_index()
		for _, inventory_id in ipairs(maximum and common.inventories_through(maximum) or {}) do
			local inventory = player.get_inventory(inventory_id)
			M.process_inventory(inventory, context, inventory_id == defines.inventory.character_main)
		end
		if player.character then
			M.process_entity(player.character, context)
		end
		if player.cursor_stack then
			for _, pair in ipairs(context.item_pairs) do
				if common.try_stack(player.cursor_stack, pair, context) then
					break
				end
			end
		end
		process_player_filters(player, context)
		if player.cargo_pod then
			M.process_entity(player.cargo_pod, context)
		end
	end
end

return M
