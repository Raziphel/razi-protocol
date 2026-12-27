---@diagnostic disable: lowercase-global, missing-fields, undefined-field, inject-field
-- Checks the old-save crushed-coal migration against Factorio-shaped runtime mocks.
package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(ok, message)
	if not ok then
		error(message, 2)
	end
end

local function copy(value)
	if type(value) ~= "table" then
		return value
	end
	local result = {}
	for key, item in pairs(value) do
		result[key] = copy(item)
	end
	return result
end

local function item_stack(name, count, quality, options)
	options = options or {}
	local stack = {
		name = name,
		count = count,
		quality = {name = quality or "normal"},
		valid_for_read = count > 0,
		set_calls = 0,
	}
	stack.can_set_stack = function()
		return not options.reject_can_set
	end
	stack.set_stack = function(value)
		stack.set_calls = stack.set_calls + 1
		if options.reject_set then
			return false
		end
		stack.name = value.name
		stack.count = value.count
		stack.quality = {name = value.quality or "normal"}
		stack.valid_for_read = value.count > 0
		return true
	end
	return stack
end

local function sort_slots(slots)
	table.sort(slots, function(left, right)
		local left_name = left.valid_for_read and left.name or "~"
		local right_name = right.valid_for_read and right.name or "~"
		if left_name ~= right_name then
			return left_name < right_name
		end
		return (left.quality and left.quality.name or "normal") < (right.quality and right.quality.name or "normal")
	end)
end

local function inventory(contents, options)
	options = options or {}
	local slots = {}
	for index = 1, options.size or math.max(#contents, 4) do
		slots[index] = item_stack("", 0)
		slots[index].valid_for_read = false
	end
	for index, item in ipairs(contents) do
		slots[index] = item
	end
	local filters = copy(options.filters or {})
	local value = {}
	setmetatable(value, {__index = slots})
	for index, stack in ipairs(slots) do
		value[index] = stack
	end
	value.is_filtered = function()
		return next(filters) ~= nil
	end
	value.get_filter = function(index)
		return copy(filters[index])
	end
	value.set_filter = function(index, filter)
		if options.reject_filter then
			return false
		end
		filters[index] = copy(filter)
		return true
	end
	value.get_contents = function()
		local totals = {}
		for _, stack in ipairs(slots) do
			if stack.valid_for_read then
				local quality = stack.quality and stack.quality.name or "normal"
				local key = stack.name .. "\0" .. quality
				if not totals[key] then
					totals[key] = {name = stack.name, quality = {name = quality}, count = 0}
				end
				totals[key].count = totals[key].count + stack.count
			end
		end
		local result = {}
		for _, item in pairs(totals) do
			result[#result + 1] = item
		end
		return result
	end
	value.insert = function(item)
		local remaining = item.count
		local quality = item.quality or "normal"
		for _, stack in ipairs(slots) do
			if stack.valid_for_read and stack.name == item.name
				and (stack.quality and stack.quality.name or "normal") == quality
			then
				stack.count = stack.count + remaining
				remaining = 0
				break
			end
		end
		if remaining > 0 then
			for _, stack in ipairs(slots) do
				if not stack.valid_for_read then
					stack.name = item.name
					stack.count = remaining
					stack.quality = {name = quality}
					stack.valid_for_read = true
					remaining = 0
					break
				end
			end
		end
		if options.reorder_on_insert then
			sort_slots(slots)
		end
		return item.count - remaining
	end
	value.remove = function(item)
		local maximum = options.remove_limits and options.remove_limits[item.name] or item.count
		local remaining = item.count
		---@type number
		local removed_total = 0
		local quality = item.quality or "normal"
		for _, stack in ipairs(slots) do
			if removed_total < maximum and stack.valid_for_read and stack.name == item.name
				and (stack.quality and stack.quality.name or "normal") == quality
			then
				local removed = math.min(remaining, stack.count, maximum - removed_total)
				stack.count = stack.count - removed
				remaining = remaining - removed
				removed_total = removed_total + removed
				if stack.count == 0 then
					stack.valid_for_read = false
					stack.name = ""
				end
				if remaining == 0 or removed_total == maximum then
					break
				end
			end
		end
		if options.reorder_on_insert then
			sort_slots(slots)
		end
		return removed_total
	end
	value._slots = slots
	value._filters = filters
	return value
end

local next_unit = 0
local function entity(entity_type, inventories, name)
	next_unit = next_unit + 1
	local result = {
		type = entity_type,
		name = name or entity_type .. "-" .. next_unit,
		unit_number = next_unit,
		valid = true,
		position = {x = next_unit, y = 0},
		inventories = inventories or {},
	}
	result.get_max_inventory_index = function()
		return #result.inventories
	end
	result.get_inventory = function(index)
		return result.inventories[index]
	end
	return result
end

local function force()
	local value = {index = 1, recipes = {}, linked_calls = 0, groups = {}, group_names = {}}
	value.get_linked_inventory = function()
		value.linked_calls = value.linked_calls + 1
		return value.linked_inventory
	end
	value.get_logistic_groups = function(group_type)
		return value.group_names[group_type] or {}
	end
	value.get_logistic_group = function(name, group_type)
		return value.groups[tostring(group_type) .. ":" .. name]
	end
	return value
end

local function make_surface(entities)
	local value = {index = 1, entities = entities, searches = 0}
	value.find_entities_filtered = function(filter)
		value.searches = value.searches + 1
		local allowed = {}
		for _, entity_type in ipairs(filter.type) do
			allowed[entity_type] = true
		end
		local result = {}
		for _, candidate in ipairs(entities) do
			if allowed[candidate.type] then
				result[#result + 1] = candidate
			end
		end
		return result
	end
	value.spilled = {}
	value.spill_item_stack = function(stack)
		value.spilled[#value.spilled + 1] = copy(stack)
	end
	return value
end

local function player(index, main_inventory)
	local slots = {}
	local value = {
		index = index,
		inventories = {main_inventory},
		quick_bar_width = 1,
		quick_slots = slots,
	}
	value.get_max_inventory_index = function()
		return #value.inventories
	end
	value.get_inventory = function(inventory_index)
		return value.inventories[inventory_index]
	end
	value.get_quick_bar_slot = function(page, slot)
		return copy(slots[page .. ":" .. slot])
	end
	value.set_quick_bar_slot = function(page, slot, filter)
		slots[page .. ":" .. slot] = copy(filter)
	end
	return value
end

local function logistic_section(slots, options)
	options = options or {}
	local value = {
		is_manual = options.is_manual ~= false,
		group = options.group or "",
		filters_count = options.filters_count or 4,
		active = options.active,
		multiplier = options.multiplier,
		set_calls = 0,
		filters = slots,
		index = options.index or 1,
		owner = options.owner or false,
		type = options.type or "request",
		valid = true,
	}
	local current = copy(slots)
	value.get_slot = function(index)
		return copy(current[index])
	end
	value.set_slot = function(index, filter)
		if options.is_manual == false then
			error("set_slot called on a non-manual section")
		end
		value.set_calls = value.set_calls + 1
		if options.conflict_index then
			return options.conflict_index
		end
		if not options.silent then
			current[index] = copy(filter)
		end
	end
	value.clear_slot = function(index)
		if options.is_manual == false then
			error("clear_slot called on a non-manual section")
		end
		if not options.silent_clear then
			current[index] = nil
		end
	end
	value._slots = current
	setmetatable(value, {__index = function(_, key)
		error("unexpected logistic section field: " .. tostring(key), 2)
	end})
	return value
end

local function encode_runtime_pairs(pairs)
	local result = {}
	for _, pair in ipairs(pairs or {}) do
		result[#result + 1] = {
			kind = pair.kind or "items",
			from = pair.from,
			to = pair.to,
			chain = pair.chain or (pair.from .. ">" .. pair.to),
		}
	end
	return result
end

local function set_runtime_pairs(pairs)
	prototypes.mod_data["razi-merges"].data.runtime_pairs = encode_runtime_pairs(pairs)
end

local function set_runtime(pairs, entities, players, current_force, extras)
	extras = extras or {}
	local all_entities = entities or {}
	local entity_prototypes = {}
	for _, candidate in ipairs(all_entities) do
		entity_prototypes[candidate.name] = {name = candidate.name, type = candidate.type}
	end
	for _, entity_type in ipairs({"cargo-pod", "entity-ghost", "item-entity", "item-request-proxy"}) do
		entity_prototypes["mock-" .. entity_type] = {name = "mock-" .. entity_type, type = entity_type}
	end
	local surface = make_surface(all_entities)
	local active_force = current_force or force()
	local logs = {}
	rawset(_G, "storage", {})
	rawset(_G, "prototypes", {
		mod_data = extras.no_mod_data and {} or { ["razi-merges"] = {data = {runtime_pairs = encode_runtime_pairs(pairs)}} },
		entity = entity_prototypes,
		item = extras.items or {},
		recipe = extras.recipes or {},
	})
	rawset(_G, "defines", {
		inventory = {
			fuel = 0,
			character_main = 1,
			hub_main = 2,
			cargo_landing_pad_main = 3,
			crafter_input = 1,
		},
		logistic_group_type = {with_trash = 1, roboport = 2},
		logistic_mode = {none = 0, storage = 1},
		transport_line = {left_line = 1},
		events = {on_configuration_changed = 1},
	})
	rawset(_G, "game", {
		forces = current_force and {[active_force.index] = active_force} or {},
		players = players or {},
		surfaces = {[surface.index] = surface},
	})
	rawset(_G, "log", function(message)
		logs[#logs + 1] = message
	end)
	return surface, active_force, logs
end

local migration = require("scripts.migration.runtime_merges")
local common = require("scripts.migration.runtime_merges.common")

local function on_configuration_changed()
	---@type EventData
	local event = {
		name = defines.events.on_configuration_changed,
		tick = 0,
		migration_applied = false,
		migrations = {},
		mod_changes = {},
		mod_startup_settings_changed = false,
	}
	migration.on_configuration_changed(event)
end

---@type LuaQualityPrototype
local rare_quality = {name = "rare"}
---@type {quality?: string|LuaQualityPrototype}
local quality_object = {quality = rare_quality}
check(common.quality_name({quality = "rare"}) == "rare"
	and common.quality_name(quality_object) == "rare", "quality ids and prototypes keep their names")

-- Initialization is empty; a missing mod-data prototype is a complete no-op.
set_runtime({}, {}, {})
migration.on_init()
check(next(storage.razi_runtime_merges) == nil, "on_init creates empty migration state")
set_runtime({}, {}, {}, nil, {no_mod_data = true})
storage.razi_runtime_merges = {keep = {to = "keep", version = 1, failures = 0, status = "done"}}
on_configuration_changed()
check(storage.razi_runtime_merges.keep ~= nil, "missing mod-data leaves migration state alone")

local initial_stack = item_stack("fi_crushed_coal", 1)
local initial_entity = entity("container", {inventory({initial_stack})})
set_runtime({{from = "fi_crushed_coal", to = "crushed-coal"}}, {initial_entity})
migration.on_init()
check(next(storage.razi_runtime_merges) == nil, "on_init starts empty even when a pair is active")
on_configuration_changed()
check(initial_stack.name == "crushed-coal", "the first configuration change performs the migration")

-- A landed cargo pod leaves its cargo in a temporary container.
local landed_stack = item_stack("fi_crushed_coal", 5)
local landed_container = entity("temporary-container", {inventory({landed_stack})}, "cargo-pod-container")
set_runtime({{from = "fi_crushed_coal", to = "crushed-coal"}}, {landed_container})
on_configuration_changed()
check(landed_stack.name == "crushed-coal", "cargo of a landed pod is renamed")

-- Rare stacks move in a chest and on a belt line, preserving quality.
local chest_inventory = inventory({item_stack("fi_crushed_coal", 4, "rare")}, {
	filters = {[1] = {name = "fi_crushed_coal", quality = "rare"}},
})
local chest = entity("container", {chest_inventory}, "rare-chest")
local belt = entity("transport-belt")
local belt_stack = item_stack("fi_crushed_coal", 3, "rare")
local line = {
	get_item_count = function(filter)
		check(filter.name == "fi_crushed_coal", "belt lookup uses the source item name")
		return belt_stack.valid_for_read and belt_stack.count or 0
	end,
	get_detailed_contents = function()
		return {{stack = belt_stack}}
	end,
}
belt.get_max_transport_line_index = function()
	return 1
end
belt.get_transport_line = function(index)
	check(index == 1, "belt line index starts at one")
	return line
end
local _, _, logs = set_runtime({{from = "fi_crushed_coal", to = "ei-crushed-coal"}}, {chest, belt})
on_configuration_changed()
check(chest_inventory._slots[1].name == "ei-crushed-coal"
	and chest_inventory._slots[1].quality.name == "rare", "rare chest coal is renamed")
check(chest_inventory._filters[1].name == "ei-crushed-coal", "inventory filter moves before its stack")
check(belt_stack.name == "ei-crushed-coal" and belt_stack.quality.name == "rare", "rare belt coal is renamed")
check(storage.razi_runtime_merges["items:fi_crushed_coal"].status == "done", "a complete pass finishes its pair")
check(#logs == 1 and logs[1]:find("moved 2 stacks", 1, true), "one summary log counts moved stacks")
local prior_searches = game.surfaces[1].searches
on_configuration_changed()
check(game.surfaces[1].searches == prior_searches and #logs == 1, "a completed pair is not scanned again")

-- A refused stack increments the retry count; a later successful configuration completes it.
local refused_stack = item_stack("fi_crushed_coal", 2, "normal", {reject_set = true})
local refused_entity = entity("container", {inventory({refused_stack})})
set_runtime({{from = "fi_crushed_coal", to = "crushed-coal"}}, {refused_entity})
on_configuration_changed()
check(storage.razi_runtime_merges["items:fi_crushed_coal"].failures == 1
	and storage.razi_runtime_merges["items:fi_crushed_coal"].status == nil, "set_stack refusal is retried")
refused_stack.set_stack = function(value)
	refused_stack.name = value.name
	refused_stack.quality = {name = value.quality}
	return true
end
on_configuration_changed()
check(refused_stack.name == "crushed-coal"
	and storage.razi_runtime_merges["items:fi_crushed_coal"].status == "done", "retry succeeds after a refusal clears")

local filtered_stack = item_stack("fi_crushed_coal", 1, "normal", {reject_can_set = true})
local filtered_inventory = inventory({filtered_stack}, {filters = {[1] = {name = "iron-plate"}}})
local filtered_entity = entity("container", {filtered_inventory})
set_runtime({{from = "fi_crushed_coal", to = "crushed-coal"}}, {filtered_entity})
on_configuration_changed()
check(filtered_stack.name == "fi_crushed_coal" and filtered_stack.set_calls == 0
	and storage.razi_runtime_merges["items:fi_crushed_coal"].failures == 1,
	"a stack rejected by a different slot filter is retained and retried")

local function filter_entity(entity_type, ghost_type, filter, silent)
	local value = entity(entity_type)
	if entity_type == "loader" or entity_type == "loader-1x1" then
		value.get_max_transport_line_index = function()
			return 0
		end
	end
	value.ghost_type = ghost_type
	value.filter_slot_count = 1
	value._filter = copy(filter)
	value.get_filter = function()
		return copy(value._filter)
	end
	value.set_filter = function(_, replacement)
		if not silent then
			value._filter = copy(replacement)
		end
	end
	return value
end

local inserter_filter = filter_entity("inserter", nil, {name = "fi_crushed_coal", quality = "rare"})
set_runtime({{from = "fi_crushed_coal", to = "crushed-coal"}}, {inserter_filter})
on_configuration_changed()
check(inserter_filter._filter.name == "crushed-coal" and inserter_filter._filter.quality == "rare",
	"inserter filter moves and preserves quality")

local silent_loader_filter = filter_entity("loader", nil, {name = "fi_crushed_coal"}, true)
set_runtime({{from = "fi_crushed_coal", to = "crushed-coal"}}, {silent_loader_filter})
on_configuration_changed()
check(silent_loader_filter._filter.name == "fi_crushed_coal"
	and storage.razi_runtime_merges["items:fi_crushed_coal"].failures == 1,
	"a silent entity.set_filter refusal is detected by reading the filter back")

local permanent_stack = item_stack("fi_crushed_coal", 1, "normal", {reject_set = true})
local permanent_entity = entity("container", {inventory({permanent_stack})})
set_runtime({{from = "fi_crushed_coal", to = "crushed-coal"}}, {permanent_entity})
for _ = 1, 3 do
	on_configuration_changed()
end
check(storage.razi_runtime_merges["items:fi_crushed_coal"].failures == 3
	and storage.razi_runtime_merges["items:fi_crushed_coal"].status == "done_with_leftover",
	"three refused configuration changes leave a recorded manual remainder")
local completed_searches = game.surfaces[1].searches
on_configuration_changed()
check(game.surfaces[1].searches == completed_searches, "done_with_leftover pairs stop retrying")

-- Auto-sorted player storage, cursor contents, cursor ghost, quick bar and saved requests move.
local main = inventory({item_stack("z-item", 1), item_stack("fi_crushed_coal", 5)}, {reorder_on_insert = true})
local active_player = player(1, main)
active_player.cursor_stack = item_stack("fi_crushed_coal", 1, "rare")
active_player.cursor_ghost = {name = "fi_crushed_coal", quality = "rare"}
active_player.quick_slots["1:1"] = {type = "filter", filter = {name = "fi_crushed_coal"}}
active_player.saved_logistic_filters = {sections = {{filters = {
	{value = {type = "item", name = "fi_crushed_coal", quality = "normal", comparator = "="}, min = 3, max = 6},
}}}}
set_runtime({{from = "fi_crushed_coal", to = "crushed-coal"}}, {}, {[1] = active_player})
on_configuration_changed()
check(main._slots[1].name == "crushed-coal" and main._slots[2].name == "z-item",
	"auto-sorted player inventory may reorder while old coal moves")
check(active_player.cursor_stack.name == "crushed-coal" and active_player.cursor_stack.quality.name == "rare",
	"cursor stack keeps quality")
check(active_player.cursor_ghost.name == "crushed-coal", "cursor ghost filter moves")
check(active_player.quick_slots["1:1"].filter.name == "crushed-coal", "quick bar filter moves")
check(active_player.saved_logistic_filters.sections[1].filters[1].value.name == "crushed-coal",
	"saved player logistic filters move")

-- If removal from an auto-sorted inventory is partial, undo the excess target insertion.
local partial_inventory = inventory({item_stack("fi_crushed_coal", 5)}, {
	size = 4,
	reorder_on_insert = true,
	remove_limits = {fi_crushed_coal = 2},
})
local partial_player = player(2, partial_inventory)
set_runtime({{from = "fi_crushed_coal", to = "crushed-coal"}}, {}, {[2] = partial_player})
on_configuration_changed()
local partial_totals = {}
for _, item in ipairs(partial_inventory.get_contents()) do
	partial_totals[item.name] = item.count
end
check(partial_totals["fi_crushed_coal"] == 3 and partial_totals["crushed-coal"] == 2,
	"partial source removal rolls back the unmatched target insertion")

-- An armor item in a chest exposes its equipment grid; burner fuel moves without changing current burn.
local burner_inventory = inventory({item_stack("fi_crushed_coal", 2)})
local burning_item = {name = "burner-equipment", position = {x = 0, y = 0}, burner = {
	inventory = burner_inventory,
	currently_burning = {name = "existing-fuel"},
}}
local armor_stack = item_stack("power-armor", 1)
armor_stack.grid = {equipment = {burning_item}}
local armor_chest = entity("container", {inventory({armor_stack})})
set_runtime({{from = "fi_crushed_coal", to = "crushed-coal"}}, {armor_chest}, {}, nil, {
	items = { ["power-armor"] = {equipment_grid = {}} },
})
on_configuration_changed()
check(burner_inventory._slots[1].name == "crushed-coal", "equipment burner inventory moves from chest armor")
check(burning_item.burner.currently_burning.name == "existing-fuel", "currently_burning is not changed")

-- Vehicle passengers are scanned as entities; saved infinity filters and storage filters also move.
local passenger = entity("character", {inventory({item_stack("fi_crushed_coal", 1)})})
local car = entity("car")
car.get_driver = function()
	return nil
end
car.get_passenger = function()
	return passenger
end
local infinity = entity("infinity-container")
infinity.prototype = {logistic_mode = "storage"}
infinity.storage_filter = {name = "fi_crushed_coal", quality = "rare"}
infinity.infinity_container_filters = {{name = "fi_crushed_coal", count = 5}}
local saved_source_filter = {
	value = {type = "item", name = "fi_crushed_coal", quality = "normal", comparator = "="},
	min = 3,
}
infinity.saved_request_filters = {sections = {{filters = {copy(saved_source_filter)}}}}
infinity.saved_storage_filters = {sections = {{filters = {copy(saved_source_filter)}}}}
set_runtime({{from = "fi_crushed_coal", to = "crushed-coal"}}, {car, infinity})
on_configuration_changed()
check(passenger.inventories[1]._slots[1].name == "crushed-coal", "vehicle passenger inventories move")
check(infinity.storage_filter.name == "crushed-coal"
	and infinity.infinity_container_filters[1].name == "crushed-coal", "infinity storage filters move")
check(infinity.saved_request_filters.sections[1].filters[1].value.name == "crushed-coal"
	and infinity.saved_storage_filters.sections[1].filters[1].value.name == "crushed-coal",
	"saved infinity request and storage filters move")

-- Linked containers share one inventory lookup and one pass.
local linked_force = force()
linked_force.linked_inventory = inventory({item_stack("fi_crushed_coal", 1)})
local linked_a = entity("linked-container", {}, "linked-a")
local linked_b = entity("linked-container", {}, "linked-b")
for _, linked in ipairs({linked_a, linked_b}) do
	linked.force = linked_force
	linked.prototype = {name = "shared-chest"}
	linked.link_id = 99
end
set_runtime({{from = "fi_crushed_coal", to = "crushed-coal"}}, {linked_a, linked_b}, {}, linked_force)
on_configuration_changed()
check(linked_force.linked_calls == 1, "a linked inventory is looked up once per link key")
check(linked_force.linked_inventory._slots[1].name == "crushed-coal", "linked inventory contents move")

-- Two runtime pairs in one auto-sorted hub merge at their own qualities.
local hub_inventory = inventory({
	item_stack("fi_crushed_coal", 2, "rare"),
	item_stack("ei-crushed-coal", 3, "normal"),
	item_stack("crushed-coal", 7, "rare"),
}, {size = 8, reorder_on_insert = true})
local hub = entity("space-platform-hub", {inventory({}), hub_inventory})
set_runtime({
	{from = "fi_crushed_coal", to = "crushed-coal"},
	{from = "ei-crushed-coal", to = "crushed-coal"},
}, {hub})
on_configuration_changed()
local totals = {}
for _, item in ipairs(hub_inventory.get_contents()) do
	totals[item.name .. ":" .. item.quality.name] = item.count
end
check(totals["crushed-coal:rare"] == 9 and totals["crushed-coal:normal"] == 3,
	"two pairs merge independently without mixing qualities")

-- A missing UMR target leaves both its recipe assignment and input untouched.
local old_recipe = {name = "umr_interface_fi_crushed_coal_recipe"}
local umr_input = inventory({item_stack("fi_crushed_coal", 4)})
local missing_target_machine = entity("assembling-machine", {umr_input})
missing_target_machine._recipe = old_recipe
missing_target_machine._quality = {name = "rare"}
missing_target_machine.get_recipe = function()
	return missing_target_machine._recipe, missing_target_machine._quality
end
missing_target_machine.set_recipe = function()
	error("missing UMR recipe must not be assigned")
end
local umr_force = force()
umr_force.recipes[old_recipe.name] = {enabled = true}
set_runtime({{from = "fi_crushed_coal", to = "crushed-coal"}}, {missing_target_machine}, {}, umr_force)
on_configuration_changed()
check(umr_force.recipes[old_recipe.name].enabled == false, "old UMR recipe is disabled")
check(umr_input._slots[1].name == "fi_crushed_coal", "missing target leaves the whole machine inventory alone")
check(storage.razi_runtime_merges["items:fi_crushed_coal"].status == "done", "manual UMR remainder does not block completion")

-- A confirmed UMR recipe change preserves recipe quality and returns expelled source coal.
local expel_input = inventory({})
local expelled_machine = entity("assembling-machine", {expel_input})
expelled_machine._recipe = old_recipe
expelled_machine._quality = {name = "rare"}
expelled_machine.get_recipe = function()
	return expelled_machine._recipe, expelled_machine._quality
end
expelled_machine.set_recipe = function(recipe, quality)
	check(recipe == "umr_interface_crushed-coal_recipe" and quality == "rare",
		"UMR target recipe and quality use Factorio 2.1 argument order")
	expelled_machine._recipe = {name = recipe}
	expelled_machine._quality = {name = quality}
	return {{name = "fi_crushed_coal", count = 2, quality = "rare"}}
end
set_runtime({{from = "fi_crushed_coal", to = "crushed-coal"}}, {expelled_machine}, {}, force(), {
	recipes = { ["umr_interface_crushed-coal_recipe"] = {} },
})
on_configuration_changed()
check(expelled_machine._recipe.name == "umr_interface_crushed-coal_recipe"
	and expelled_machine._quality.name == "rare", "UMR recipe change is read back with quality")
check(expel_input._slots[1].name == "crushed-coal" and expel_input._slots[1].quality.name == "rare",
	"expelled source coal returns to the UMR input as its target")

local recipe_ghost = entity("entity-ghost")
recipe_ghost.ghost_type = "assembling-machine"
recipe_ghost.ghost_prototype = {get_inventory_size = function() return 0 end}
recipe_ghost._recipe = old_recipe
recipe_ghost._quality = {name = "rare"}
recipe_ghost.get_recipe = function()
	return recipe_ghost._recipe, recipe_ghost._quality
end
recipe_ghost.set_recipe = function(recipe, quality)
	recipe_ghost._recipe = {name = recipe}
	recipe_ghost._quality = {name = quality}
end
set_runtime({{from = "fi_crushed_coal", to = "crushed-coal"}}, {recipe_ghost}, {}, force(), {
	recipes = { ["umr_interface_crushed-coal_recipe"] = {} },
})
on_configuration_changed()
check(recipe_ghost._recipe.name == "umr_interface_crushed-coal_recipe"
	and recipe_ghost._quality.name == "rare", "UMR assembling-machine ghost recipe and quality move")

local unchanged_recipe_ghost = entity("entity-ghost")
unchanged_recipe_ghost.ghost_type = "assembling-machine"
unchanged_recipe_ghost.ghost_prototype = {get_inventory_size = function() return 0 end}
unchanged_recipe_ghost._recipe = old_recipe
unchanged_recipe_ghost._quality = {name = "normal"}
unchanged_recipe_ghost.get_recipe = function()
	return unchanged_recipe_ghost._recipe, unchanged_recipe_ghost._quality
end
unchanged_recipe_ghost.set_recipe = function()
	error("missing UMR ghost target must not be assigned")
end
set_runtime({{from = "fi_crushed_coal", to = "crushed-coal"}}, {unchanged_recipe_ghost})
on_configuration_changed()
check(unchanged_recipe_ghost._recipe.name == old_recipe.name,
	"UMR ghost without a target recipe remains untouched")

-- An empty set_recipe result is not proof of success: readback refusal is retried.
local unchanged_machine = entity("assembling-machine", {inventory({})})
unchanged_machine._recipe = old_recipe
unchanged_machine._quality = {name = "normal"}
unchanged_machine.get_recipe = function()
	return unchanged_machine._recipe, unchanged_machine._quality
end
unchanged_machine.set_recipe = function()
	return {}
end
set_runtime({{from = "fi_crushed_coal", to = "crushed-coal"}}, {unchanged_machine}, {}, force(), {
	recipes = { ["umr_interface_crushed-coal_recipe"] = {} },
})
on_configuration_changed()
check(storage.razi_runtime_merges["items:fi_crushed_coal"].failures == 1,
	"empty expelled list with unchanged recipe counts as a refusal")

-- Named groups are edited once, with compatible delivery settings merged.
local target_filter = {value = {type = "item", name = "crushed-coal", quality = "normal", comparator = "="}, min = 5, max = 12,
	import_from = "platform-a", request_from = "platform-b", minimum_delivery_count = 10}
local source_filter = {value = {type = "item", name = "fi_crushed_coal", quality = "normal", comparator = "="}, min = 3, max = nil,
	import_from = "platform-a", request_from = "platform-b", minimum_delivery_count = 10}
local named_section = logistic_section({[1] = source_filter, [2] = target_filter}, {
	group = "coal-requests", active = true, multiplier = 2,
})
local second_member = logistic_section({}, {is_manual = false, group = "coal-requests"})
named_section.index = 1
second_member.index = 2
local group_force = force()
group_force.group_names[1] = {"coal-requests"}
group_force.groups["1:coal-requests"] = {filters = {}, members = {second_member, named_section}}
local group_entity_a = entity("roboport")
local group_entity_b = entity("constant-combinator")
for _, candidate in ipairs({group_entity_a, group_entity_b}) do
	candidate.get_logistic_point = function()
		return {sections = true, sections_count = 1, get_section = function() return named_section end}
	end
end
set_runtime({{from = "fi_crushed_coal", to = "crushed-coal"}}, {group_entity_a, group_entity_b}, {}, group_force)
on_configuration_changed()
check(named_section._slots[1] == nil, "group source slot is cleared after target readback")
check(named_section._slots[2].min == 8 and named_section._slots[2].max == nil,
	"compatible group filters add minimums and let nil maximum win")
check(named_section.set_calls == 1 and named_section.active == true and named_section.multiplier == 2,
	"a named group is edited once while section settings stay intact")

-- A delivery collision stays as a manual leftover; a silent set_slot refusal is retried.
local collision_source = copy(source_filter)
collision_source.import_from = "platform-x"
local collision_section = logistic_section({[1] = collision_source, [2] = target_filter})
local collision_force = force()
collision_force.group_names[1] = {"collision"}
collision_force.groups["1:collision"] = {filters = {}, members = {collision_section}}
set_runtime({{from = "fi_crushed_coal", to = "crushed-coal"}}, {}, {}, collision_force)
on_configuration_changed()
check(collision_section._slots[1].value.name == "fi_crushed_coal",
	"different import_from settings leave the old group slot in place")
check(storage.razi_runtime_merges["items:fi_crushed_coal"].status == "done",
	"a delivery collision is a manual remainder rather than a refusal")

local silent_section = logistic_section({[1] = source_filter}, {silent = true})
local silent_force = force()
silent_force.group_names[1] = {"silent"}
silent_force.groups["1:silent"] = {filters = {}, members = {silent_section}}
set_runtime({{from = "fi_crushed_coal", to = "crushed-coal"}}, {}, {}, silent_force)
on_configuration_changed()
check(storage.razi_runtime_merges["items:fi_crushed_coal"].failures == 1
	and silent_section._slots[1].value.name == "fi_crushed_coal", "silent set_slot refusal is detected by readback")

local conflict_section = logistic_section({[1] = source_filter, [2] = target_filter}, {conflict_index = 2})
local conflict_force = force()
conflict_force.group_names[1] = {"conflict"}
conflict_force.groups["1:conflict"] = {filters = {}, members = {conflict_section}}
set_runtime({{from = "fi_crushed_coal", to = "crushed-coal"}}, {}, {}, conflict_force)
on_configuration_changed()
check(storage.razi_runtime_merges["items:fi_crushed_coal"].failures == 1
	and conflict_section._slots[1].value.name == "fi_crushed_coal",
	"set_slot conflict return leaves the source filter and records a refusal")

-- Ghost filters and proxy plans keep zero-based inventory positions and validate the target stack.
local target_inventory = inventory({item_stack("fi_crushed_coal", 2, "rare")})
local target_entity = entity("container", {target_inventory})
local proxy = entity("item-request-proxy", {})
proxy.insert_plan = {{id = {name = "fi_crushed_coal", quality = "rare"}, items = {in_inventory = {}}}}
proxy.removal_plan = {{
	id = {name = "fi_crushed_coal", quality = "rare"},
	items = {in_inventory = {{inventory = 1, stack = 0, count = 2}}, grid_count = 0},
}}
proxy.proxy_target = target_entity
local ghost = entity("entity-ghost", {})
ghost.ghost_prototype = {get_inventory_size = function() return 1 end}
ghost.get_max_inventory_index = function() return 1 end
ghost._filter = {name = "fi_crushed_coal", quality = "rare"}
ghost.get_inventory_filter = function()
	return copy(ghost._filter)
end
ghost.set_inventory_filter = function(_, _, filter)
	ghost._filter = copy(filter)
	return true
end
ghost.insert_plan = {{id = {name = "fi_crushed_coal"}, items = {in_inventory = {}}}}
set_runtime({{from = "fi_crushed_coal", to = "crushed-coal"}}, {target_entity, proxy, ghost})
on_configuration_changed()
check(target_inventory._slots[1].name == "crushed-coal", "plan target inventory moves before plans are checked")
check(proxy.insert_plan[1].id.name == "crushed-coal" and proxy.removal_plan[1].id.name == "crushed-coal",
	"proxy insert and validated removal plans are renamed")
check(ghost.insert_plan[1].id.name == "crushed-coal" and ghost._filter.name == "crushed-coal",
	"ghost insert plan and inventory filter are renamed")

local filterless_ghost = entity("entity-ghost")
filterless_ghost.ghost_prototype = {get_inventory_size = function(inventory_id)
	if inventory_id == 1 or inventory_id == 2 then
		return 1
	end
	return nil
end}
filterless_ghost.get_max_inventory_index = function()
	return 2
end
local filtered_ghost_inventories = {[2] = {[1] = {name = "fi_crushed_coal"}}}
filterless_ghost.get_inventory_filter = function(inventory_id, index)
	if inventory_id == 1 then
		error("Given inventory does not have filters.")
	end
	if inventory_id == 2 and index == 1 then
		return copy(filtered_ghost_inventories[2][1])
	end
	error("Unexpected ghost filter read")
end
filterless_ghost.set_inventory_filter = function(inventory_id, index, filter)
	if inventory_id == 2 and index == 1 then
		filtered_ghost_inventories[2][1] = copy(filter)
		return true
	end
	error("Unexpected ghost filter write")
end
set_runtime({{from = "fi_crushed_coal", to = "crushed-coal"}}, {filterless_ghost})
local filterless_ghost_ok = pcall(on_configuration_changed)
check(filterless_ghost_ok, "a filterless ghost inventory does not stop the migration")
check(filtered_ghost_inventories[2][1].name == "crushed-coal",
	"a later filtered ghost inventory is still renamed")

local quality_ghost = entity("entity-ghost")
quality_ghost.quality = {name = "rare"}
quality_ghost.ghost_prototype = {get_inventory_size = function(inventory_id, quality)
	if inventory_id ~= 1 then
		return nil
	end
	if quality and quality.name == "rare" then
		return 2
	end
	return 1
end}
quality_ghost.get_max_inventory_index = function()
	return 1
end
local quality_ghost_filters = {[2] = {name = "fi_crushed_coal"}}
quality_ghost.get_inventory_filter = function(inventory_id, index)
	if inventory_id == 1 and index == 1 then
		return nil
	end
	if inventory_id == 1 and index == 2 then
		return copy(quality_ghost_filters[2])
	end
	error("Unexpected quality ghost filter read")
end
quality_ghost.set_inventory_filter = function(inventory_id, index, filter)
	if inventory_id == 1 and index == 2 then
		quality_ghost_filters[2] = copy(filter)
		return true
	end
	error("Unexpected quality ghost filter write")
end
set_runtime({{from = "fi_crushed_coal", to = "crushed-coal"}}, {quality_ghost})
on_configuration_changed()
check(quality_ghost_filters[2].name == "crushed-coal",
	"a quality ghost filter beyond the base inventory size is renamed")

-- A wrong removal position remains untouched; changed targets reset the versioned state.
local stale_proxy = entity("item-request-proxy", {})
stale_proxy.removal_plan = {{
	id = {name = "fi_crushed_coal"},
	items = {in_inventory = {{inventory = 1, stack = 0, count = 1}}},
}}
stale_proxy.proxy_target = entity("container", {inventory({item_stack("iron-plate", 1)})})
set_runtime({{from = "fi_crushed_coal", to = "crushed-coal"}}, {stale_proxy})
on_configuration_changed()
check(stale_proxy.removal_plan[1].id.name == "fi_crushed_coal", "a mismatched removal position stays old")
local prior = storage.razi_runtime_merges["items:fi_crushed_coal"]
prior.failures = 2
prior.status = nil
set_runtime_pairs({{from = "fi_crushed_coal", to = "ei-crushed-coal"}})
on_configuration_changed()
check(storage.razi_runtime_merges["items:fi_crushed_coal"].to == "ei-crushed-coal"
	and storage.razi_runtime_merges["items:fi_crushed_coal"].failures == 0, "changing the target resets migration progress")
set_runtime_pairs({{from = "fi_crushed_coal", to = "crushed-coal"}})
on_configuration_changed()
check(storage.razi_runtime_merges["items:fi_crushed_coal"].to == "crushed-coal", "the selected target can change again")

local chain_state = storage.razi_runtime_merges["items:fi_crushed_coal"]
chain_state.failures = 2
chain_state.status = nil
set_runtime_pairs({{from = "fi_crushed_coal", to = "crushed-coal", chain = "crushed-coal>ei-crushed-coal>fi_crushed_coal"}})
on_configuration_changed()
check(storage.razi_runtime_merges["items:fi_crushed_coal"].chain == "crushed-coal>ei-crushed-coal>fi_crushed_coal"
	and storage.razi_runtime_merges["items:fi_crushed_coal"].failures == 0,
	"changing the owner chain resets migration progress even when the target stays the same")

-- The selected target and chain can move A -> B -> A without reusing completed state.
set_runtime({{from = "fi_crushed_coal", to = "owner-a", chain = "owner-a>fi_crushed_coal"}}, {})
on_configuration_changed()
set_runtime_pairs({{from = "fi_crushed_coal", to = "owner-b", chain = "owner-b>fi_crushed_coal"}})
on_configuration_changed()
check(storage.razi_runtime_merges["items:fi_crushed_coal"].to == "owner-b", "owner A can change to owner B")
set_runtime_pairs({{from = "fi_crushed_coal", to = "owner-a", chain = "owner-a>fi_crushed_coal"}})
on_configuration_changed()
check(storage.razi_runtime_merges["items:fi_crushed_coal"].to == "owner-a", "owner B can change back to owner A")

-- A pair that version 1 finished gets one more pass, and only over landed pods.
local late_stack, late_chest_stack = item_stack("fi_crushed_coal", 3), item_stack("fi_crushed_coal", 2)
local late_entities = {
	entity("temporary-container", {inventory({late_stack})}),
	entity("container", {inventory({late_chest_stack})}, "steel-chest"),
}
set_runtime({{from = "fi_crushed_coal", to = "crushed-coal", chain = "crushed-coal>fi_crushed_coal"}}, late_entities)
storage.razi_runtime_merges = {["items:fi_crushed_coal"] = {
	to = "crushed-coal", chain = "crushed-coal>fi_crushed_coal", version = 1, failures = 0, status = "done",
}}
on_configuration_changed()
check(late_stack.name == "crushed-coal", "cargo of a landed pod in an already merged save is converted")
check(late_chest_stack.name == "fi_crushed_coal", "the extra pass does not search the whole world")
check(storage.razi_runtime_merges["items:fi_crushed_coal"].version == 2
	and storage.razi_runtime_merges["items:fi_crushed_coal"].status == "done", "the finished pair is stored with the new version")

-- A pair that version 1 did not finish still needs the whole world.
late_stack, late_chest_stack = item_stack("fi_crushed_coal", 3), item_stack("fi_crushed_coal", 2)
late_entities[1] = entity("temporary-container", {inventory({late_stack})})
late_entities[2] = entity("container", {inventory({late_chest_stack})}, "steel-chest")
set_runtime({{from = "fi_crushed_coal", to = "crushed-coal", chain = "crushed-coal>fi_crushed_coal"}}, late_entities)
storage.razi_runtime_merges = {["items:fi_crushed_coal"] = {
	to = "crushed-coal", chain = "crushed-coal>fi_crushed_coal", version = 1, failures = 1,
}}
on_configuration_changed()
check(late_stack.name == "crushed-coal" and late_chest_stack.name == "crushed-coal", "an unfinished pair is retried everywhere")

-- So does a pair whose materials were merged through another chain.
late_chest_stack = item_stack("fi_crushed_coal", 2)
late_entities[2] = entity("container", {inventory({late_chest_stack})}, "steel-chest")
set_runtime({{from = "fi_crushed_coal", to = "crushed-coal", chain = "crushed-coal>fi_crushed_coal"}}, late_entities)
storage.razi_runtime_merges = {["items:fi_crushed_coal"] = {
	to = "crushed-coal", chain = "another>crushed-coal>fi_crushed_coal", version = 1, failures = 0, status = "done",
}}
on_configuration_changed()
check(late_chest_stack.name == "crushed-coal", "a changed chain searches the whole world")

-- Old saves move source-keyed state into the kind-prefixed runtime namespace and discard the old field.
set_runtime({{from = "fi_crushed_coal", to = "crushed-coal", chain = "crushed-coal>fi_crushed_coal"}}, {})
storage.razi_crushed_coal = {fi_crushed_coal = {to = "crushed-coal", version = 1, failures = 1}}
on_configuration_changed()
check(storage.razi_runtime_merges["items:fi_crushed_coal"].to == "crushed-coal"
	and storage.razi_runtime_merges["items:fi_crushed_coal"].chain == "crushed-coal>fi_crushed_coal"
	and storage.razi_crushed_coal == nil,
	"legacy coal state is migrated and its old storage field is removed")

local mixed_belt = entity("transport-belt")
local mixed_belt_stack = item_stack("fi_crushed_coal", 1)
local mixed_line = {
	get_item_count = function(filter)
		check(filter.name == "fi_crushed_coal", "belt handler should receive only item pairs")
		return mixed_belt_stack.valid_for_read and mixed_belt_stack.count or 0
	end,
	get_detailed_contents = function() return {{stack = mixed_belt_stack}} end,
}
mixed_belt.get_max_transport_line_index = function() return 1 end
mixed_belt.get_transport_line = function() return mixed_line end
local mixed_fluid = {name = "fi_strong_acid", amount = 10, temperature = 20}
local mixed_tank = entity("storage-tank")
mixed_tank.fluids_count = 1
mixed_tank.has_fluid_segment = function() return false end
mixed_tank.get_fluid = function(index)
	check(index == 1, "fluid handler should read the fluid box")
	return mixed_fluid
end
mixed_tank.set_fluid = function(index, fluid)
	check(index == 1 and fluid.name == "new-acid", "fluid handler should receive only fluid pairs")
	mixed_fluid = fluid
	return fluid.amount
end
mixed_tank.get_fluid_filter = function() return nil end
local _, _, fluid_logs = set_runtime({
	{from = "fi_crushed_coal", to = "crushed-coal"},
	{kind = "fluids", from = "fi_strong_acid", to = "new-acid"},
}, {mixed_belt, mixed_tank})
on_configuration_changed()
check(mixed_belt_stack.name == "crushed-coal" and mixed_fluid.name == "new-acid",
	"one migration pass should route item and fluid pairs to their matching handlers")
check(storage.razi_runtime_merges["items:fi_crushed_coal"].status == "done"
	and storage.razi_runtime_merges["fluids:fi_strong_acid"].status == "done" and fluid_logs[1],
	"both item and fluid pair states should complete in one pass")

set_runtime_pairs({})
on_configuration_changed()
check(storage.razi_runtime_merges["items:fi_crushed_coal"] == nil, "removing a pair clears its saved state")

print("test_runtime_merges: ok")
