local merge_pairs = require("merge-pairs")
local toggles = require("toggles")

local function record_skip(message)
	storage.skipped = storage.skipped or {}
	storage.skipped[#storage.skipped + 1] = message
end

local function version_at_least(version, minimum)
	local function parts(value)
		local result = {}
		for part in value:gmatch("%d+") do result[#result + 1] = tonumber(part) end
		return result
	end
	local left, right = parts(version), parts(minimum)
	for index = 1, math.max(#left, #right) do
		local a, b = left[index] or 0, right[index] or 0
		if a ~= b then return a > b end
	end
	return true
end

local function position_key(position)
	return string.format("%.1f,%.1f", position.x, position.y)
end

local function clear_area(surface)
	for _, entity in pairs(surface.find_entities_filtered{area = {{-32, -32}, {32, 32}}}) do
		if entity.valid and entity.force.name ~= "player" then entity.destroy() end
	end
end

local function concrete(surface, position)
	local center_x = position.x or position[1]
	local center_y = position.y or position[2]
	local tiles = {}
	for x = -2, 2 do
		for y = -2, 2 do
			tiles[#tiles + 1] = {name = "refined-concrete", position = {center_x + x, center_y + y}}
		end
	end
	surface.set_tiles(tiles, false)
end

local function build_entity(surface, name, position)
	if not prototypes.entity[name] then
		record_skip("missing prototype: " .. name)
		return nil
	end
	concrete(surface, position)
	local entity = surface.create_entity{name = name, position = position, force = game.forces.player}
	if not entity then record_skip("not built: " .. name) end
	return entity
end

local function build_machine(surface, name, recipe, position)
	if not prototypes.recipe[recipe] then
		record_skip("missing recipe: " .. recipe)
		return
	end
	local entity = build_entity(surface, name, position)
	if not entity then return end
	entity.set_recipe(recipe)
	storage.expected.machines[position_key(entity.position)] = {name = name, recipe = recipe}
	storage.counts.machines = storage.counts.machines + 1
end

local function add_items(chest, items)
	local inventory = chest.get_inventory(defines.inventory.chest)
	local expected = {}
	for _, item in ipairs(items) do
		local stack = {name = item.name, count = item.count, quality = item.quality or "normal"}
		local inserted = inventory.insert(stack)
		if inserted ~= item.count then record_skip("partial insert: " .. item.name) end
		local key = item.name .. "\0" .. stack.quality
		expected[key] = (expected[key] or 0) + inserted
	end
	storage.expected.chests[position_key(chest.position)] = {unit_number = chest.unit_number, contents = expected}
	storage.counts.chests = storage.counts.chests + 1
end

local function add_section(entity, group_name)
	local force = game.forces.player
	force.create_logistic_group(group_name)
	local sections = entity.get_logistic_sections()
	local section = sections and sections.add_section(group_name)
	if not section then
		record_skip("not built: section " .. group_name)
		return nil
	end
	return section
end

local function id_name(value)
	if value ~= nil and type(value) ~= "string" then return id_name(value.name) end
	return value
end

local function set_request(section, group, slot, name, count, import_from)
	local filter = {
		value = {type = "item", name = name, quality = "normal"},
		min = count,
		import_from = import_from,
	}
	local conflict = section.set_slot(slot, filter)
	local actual = section.get_slot(slot)
	if conflict or not actual.value or id_name(actual.value.name) ~= name or actual.min ~= count or id_name(actual.import_from) ~= import_from then
		record_skip("not built: " .. group .. ", slot " .. slot .. ", " .. name)
		return false
	end
	storage.counts.requests = storage.counts.requests + 1
	return true
end

local function add_expected_request(group, pair, case_name, name, count, import_from)
	local request = storage.expected.requests[group]
	if not request then
		request = {pair = pair, case = case_name, built = true, expected = {}}
		storage.expected.requests[group] = request
	end
	local key = name .. "\0normal\0" .. import_from
	request.expected[key] = (request.expected[key] or 0) + count
end

local function snapshot_startup()
	local startup = {}
	for name, setting in pairs(prototypes.mod_setting or {}) do
		if setting.mod == "razi-protocol" and setting.setting_type == "startup" then
			startup[name] = {default_value = setting.default_value, type = setting.type,
				allowed_values = setting.allowed_values, minimum_value = setting.minimum_value,
				maximum_value = setting.maximum_value, mod = setting.mod, setting_type = setting.setting_type}
		end
	end
	return startup
end

local function build()
	storage.built_version = script.active_mods["razi-protocol"]
	storage.skipped_pairs = {}
	storage.expected = {machines = {}, chests = {}, requests = {}, request_chests = {}, research = {}, spoil_time_modifier = 10}
	storage.startup = snapshot_startup()
	storage.skipped = {}
	storage.counts = {machines = 0, chests = 0, requests = 0}
	local surface = game.surfaces.nauvis
	surface.request_to_generate_chunks({0, 0}, 2)
	surface.force_generate_chunk_requests()
	clear_area(surface)

	build_machine(surface, "assembling-machine-2", "iron-gear-wheel", {-18, 0})
	build_machine(surface, "assembling-machine-2", "electronic-circuit", {-12, 0})
	build_machine(surface, "assembling-machine-2", "copper-cable", {-6, 0})
	build_machine(surface, "electric-furnace", "iron-plate", {0, 0})
	build_machine(surface, "chemical-plant", "plastic-bar", {6, 0})

	local steel = build_entity(surface, "steel-chest", {14, 0})
	if steel then
		local items = {
			{name = "iron-plate", count = 100}, {name = "copper-plate", count = 50},
			{name = "steel-plate", count = 20},
		}
		if prototypes.quality and prototypes.quality.uncommon and prototypes.item["iron-plate"] then
			items[#items + 1] = {name = "iron-plate", count = 10, quality = "uncommon"}
		end
		add_items(steel, items)
	end

	local requester = build_entity(surface, "requester-chest", {20, 0})
	local buffer = build_entity(surface, "buffer-chest", {26, 0})
	if requester then storage.expected.request_chests[position_key(requester.position)] = "requester-chest" end
	if buffer then storage.expected.request_chests[position_key(buffer.position)] = "buffer-chest" end
	if requester then add_section(requester, "razi-upgrade-base") end
	if buffer then add_section(buffer, "razi-upgrade-base") end
	for index, pair in ipairs(merge_pairs) do
		local map_version = storage.built_version or "0.0.0"
		if pair.kind == "json" and pair.since and version_at_least(map_version, pair.since) then
			storage.skipped_pairs[pair.from] = true
			record_skip(string.format("merge pair %s -> %s skipped for map version %s (migration shipped in %s)",
				pair.from, pair.to, map_version, pair.since))
		elseif not prototypes.item[pair.from] then
			record_skip("missing item: " .. pair.from)
		else
			for _, case_name in ipairs({"a", "b", "c"}) do
				local group = "razi-upgrade-base-" .. index .. "-" .. case_name
				local requester_section = requester and add_section(requester, group)
				local buffer_section = buffer and add_section(buffer, group)
				if not requester_section or not buffer_section then
					record_skip("not built: " .. group)
				else
					local needs_to = case_name ~= "a"
					if needs_to and not prototypes.item[pair.to] then
						record_skip("missing item: " .. pair.to)
					else
					local complete = true
					local import_from = case_name == "c" and "vulcanus" or "nauvis"
					if set_request(requester_section, group, 1, pair.from, 10, "nauvis") then
						add_expected_request(group, pair, case_name, pair.from, 10, "nauvis")
					else
						complete = false
					end
					if needs_to and set_request(requester_section, group, 3, pair.to, 30, import_from) then
						add_expected_request(group, pair, case_name, pair.to, 30, import_from)
					elseif needs_to then
						complete = false
					end
					if not complete then storage.expected.requests[group] = nil end
					end
				end
			end
		end
	end

	for _, technology in ipairs({"automation", "logistics", "electronics", "steel-processing", "logistic-system"}) do
		if game.forces.player.technologies[technology] then
			game.forces.player.technologies[technology].researched = true
			storage.expected.research[technology] = true
		else
			record_skip("missing technology: " .. technology)
		end
	end
	game.difficulty_settings.spoil_time_modifier = 10
	log(string.format("razi-upgrade-base: built %d machines, %d chests, %d requests, skipped %d",
		storage.counts.machines, storage.counts.chests, storage.counts.requests, #storage.skipped))
end

local function active_pair(pair)
	if pair.kind == "runtime" then
		local data = prototypes.mod_data and prototypes.mod_data["razi-merges"]
		local runtime_pairs = data and data.data and data.data.runtime_pairs
		if type(runtime_pairs) == "table" then
			for _, active in pairs(runtime_pairs) do
				if active.from == pair.from and active.to == pair.to then return true end
			end
		end
		return false
	end
	return prototypes.item[pair.to] ~= nil
end

local function translated(name)
	for _, pair in ipairs(merge_pairs) do
		if pair.from == name and active_pair(pair) then return pair.to end
	end
	return name
end

local function collect_chests(surface)
	local found, raw_found = {}, {}
	for _, entity in pairs(surface.find_entities_filtered{area = {{-32, -32}, {32, 32}}, type = "container"}) do
		local expected = storage.expected.chests[position_key(entity.position)]
		if expected then
			local contents = entity.get_inventory(defines.inventory.chest).get_contents()
			local actual, raw = {}, {}
			for _, item in ipairs(contents) do
				local raw_key = item.name .. "\0" .. item.quality
				raw[raw_key] = (raw[raw_key] or 0) + item.count
				local key = translated(item.name) .. "\0" .. item.quality
				actual[key] = (actual[key] or 0) + item.count
			end
			found[position_key(entity.position)] = actual
			raw_found[position_key(entity.position)] = raw
		end
	end
	return found, raw_found
end

local function add_problem(problems, check, where, expected, got)
	problems[#problems + 1] = {check = check, where = where, expected = expected, got = got}
end

-- Runtime merging keeps an incompatible old request in the manual queue; JSON
-- migration drops it when the target item is already in the section.
local EXPECTED_AFTER = {
	runtime = {
		a = {{"to", 10, "nauvis"}},
		b = {{"to", 40, "nauvis"}},
		c = {{"from", 10, "nauvis"}, {"to", 30, "vulcanus"}},
	},
	json = {
		a = {{"to", 10, "nauvis"}},
		b = {{"to", 30, "nauvis"}},
		c = {{"to", 30, "vulcanus"}},
	},
}

local function expected_after(pair, case_name, active)
	local slots
	if active then
		slots = EXPECTED_AFTER[pair.kind][case_name]
	else
		slots = {{"from", 10, "nauvis"}}
		if case_name ~= "a" then
			slots[#slots + 1] = {"to", 30, case_name == "c" and "vulcanus" or "nauvis"}
		end
	end
	local expected = {}
	for _, slot in ipairs(slots) do
		local item = slot[1] == "from" and pair.from or pair.to
		local key = item .. "\0normal\0" .. slot[3]
		expected[key] = (expected[key] or 0) + slot[2]
	end
	return expected
end

local function check_upgrade()
	local problems, merges = {}, {}
	local surface = game.surfaces.nauvis
	local expected_request_chests = storage.expected and storage.expected.request_chests or {}
	local request_chests_checked, request_chests_ok = 0, true
	for position, name in pairs(expected_request_chests) do
		request_chests_checked = request_chests_checked + 1
		local x, y = position:match("^([^,]+),(.+)$")
		local found = false
		for _, entity in pairs(surface.find_entities_filtered{
			position = {x = tonumber(x) or 0, y = tonumber(y) or 0}, radius = 0.1, type = "logistic-container",
		}) do
			if entity.type == "logistic-container" then found = true end
		end
		if not found then
			request_chests_ok = false
			add_problem(problems, "request chest", position, name, "missing")
		end
	end
	if request_chests_checked == 0 then request_chests_ok = false end
	local map_change = storage.changed or {}
	local pair_map = {}
	for _, pair in ipairs(merge_pairs) do pair_map[pair.from] = pair end
	for position, expected in pairs(storage.expected.machines) do
		local found
		local x, y = position:match("^([^,]+),(.+)$")
		local search_position = {x = tonumber(x) or 0, y = tonumber(y) or 0}
		for _, entity in pairs(surface.find_entities_filtered{position = search_position, radius = 0.1}) do
			if entity.name == expected.name then
				local recipe = entity.get_recipe()
				found = recipe and recipe.name == expected.recipe
			end
		end
		if not found then add_problem(problems, "machine", position, expected, "missing or recipe changed") end
	end
	local actual_chests, raw_chests = collect_chests(surface)
	for position, chest_snapshot in pairs(storage.expected.chests) do
		local expected = chest_snapshot.contents
		local actual = actual_chests[position] or {}
		local raw = raw_chests[position] or {}
		if not actual_chests[position] then
			add_problem(problems, "chest", position, chest_snapshot.unit_number, "missing")
		end
		for key, count in pairs(expected) do
			local name, quality = key:match("([^\0]+)\0(.+)")
			local translated_key = translated(name) .. "\0" .. quality
			if (actual[translated_key] or 0) < count then
				add_problem(problems, "chest", position .. ":" .. name, count, actual[translated_key] or 0)
			end
			if pair_map[name] and (raw[key] or 0) > 0 then
				add_problem(problems, "old item left in chest", position, 0, raw[key])
			end
		end
	end
	for index, pair in ipairs(merge_pairs) do
		local pair_skipped = storage.skipped_pairs and storage.skipped_pairs[pair.from]
		local pair_built = false
		if pair_skipped then
			for _, case_name in ipairs({"a", "b", "c"}) do
				merges[#merges + 1] = {from = pair.from, to = pair.to, kind = pair.kind, case = case_name,
					built = false, checked = false, active = active_pair(pair)}
			end
			goto next_pair
		end
		for _, case_name in ipairs({"a", "b", "c"}) do
			local name = "razi-upgrade-base-" .. index .. "-" .. case_name
			local expected_case = storage.expected.requests[name]
			local case_built = expected_case ~= nil
			local case_checked = case_built and request_chests_ok
			pair_built = pair_built or case_built
			for _, entity in pairs(surface.find_entities_filtered{area = {{-32, -32}, {32, 32}}, type = "logistic-container"}) do
				local got, has_group = {}, false
				local sections = entity.get_logistic_sections()
				if sections then
					for _, section in ipairs(sections.sections) do
						if section.group == name then
							has_group = true
							for slot = 1, section.filters_count do
								local filter = section.get_slot(slot)
								if filter.value then
									local item = id_name(filter.value.name)
									local quality = id_name(filter.value.quality) or "normal"
									local key = table.concat({item or "", quality, id_name(filter.import_from) or ""}, "\0")
									got[key] = (got[key] or 0) + (filter.min or 0)
								end
							end
						end
					end
				end
				if case_built then
					if not has_group then
						case_checked = false
						add_problem(problems, "request", name .. " at " .. position_key(entity.position), expected_case.expected, "group missing")
					else
						local active = active_pair(pair)
						local expected = expected_after(pair, case_name, active)
						for key, count in pairs(expected) do
							if got[key] ~= count then
								add_problem(problems, "request", name .. " at " .. position_key(entity.position), count, got[key] or 0)
							end
						end
						for key, count in pairs(got) do
							if expected[key] == nil then
								local item = key:match("^([^\0]+)")
								local check = item == pair.from and "old item left in a request" or "request"
								add_problem(problems, check, name .. " at " .. position_key(entity.position), "no extra key", {key = key, count = count})
							end
						end
					end
				end
			end
			merges[#merges + 1] = {from = pair.from, to = pair.to, kind = pair.kind, case = case_name,
				built = case_built, checked = case_checked, active = active_pair(pair)}
		end
		if pair_built and not active_pair(pair) then add_problem(problems, "pair inactive", pair.from, pair.to, false) end
		::next_pair::
	end
	for technology in pairs(storage.expected.research) do
		local tech = game.forces.player.technologies[technology]
		if not tech or not tech.researched then
			add_problem(problems, "research", technology, true, false)
		end
	end
	if game.difficulty_settings.spoil_time_modifier ~= storage.expected.spoil_time_modifier then
		add_problem(problems, "spoil_time_modifier", "map", storage.expected.spoil_time_modifier,
			game.difficulty_settings.spoil_time_modifier)
	end
	local startup = {}
	for name, value in pairs(settings.startup) do startup[name] = value.value end
	local changed_settings = toggles.select(storage.startup, prototypes.mod_setting or {})
	local report = {
		old_version = map_change.old_version,
		new_version = map_change.new_version,
		problems = problems,
		toggles = changed_settings,
		settings = startup,
		merges = merges,
		skipped = storage.skipped or {},
	}
	helpers.write_file("razi-upgrade-base.json", helpers.table_to_json(report))
	log("razi-upgrade-base: " .. #problems .. " problems")
end

script.on_init(build)
script.on_configuration_changed(function(event)
	storage.changed = event.mod_changes and event.mod_changes["razi-protocol"] or {}
end)
script.on_nth_tick(60, function()
	if storage.checked then return end
	storage.checked = true
	check_upgrade()
end)
