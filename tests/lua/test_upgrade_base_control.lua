---@diagnostic disable: need-check-nil, undefined-field
package.path = "tests/load/upgrade-base/?.lua;./?.lua;./?/init.lua;" .. package.path

local function check(ok, message)
	if not ok then error(message, 2) end
end

local function filter(name, count, import_from)
	return {value = {type = "item", name = name, quality = {name = "normal"}},
		min = count, import_from = {name = import_from}}
end

local function explicit_migrated_slots(options)
	local slots = {
		["1-a"] = {[1] = filter("plutonium-238", 10, "nauvis")},
		["1-b"] = {[1] = {}, [3] = filter("plutonium-238", 40, "nauvis")},
		["1-c"] = {[1] = filter("ske_plutonium_238", 10, "nauvis"), [3] = filter("plutonium-238", 30, "vulcanus")},
		["2-a"] = {[1] = filter("platinum-plate", 10, "nauvis")},
		["2-b"] = {[1] = {}, [3] = filter("platinum-plate", 30, "nauvis")},
		["2-c"] = {[1] = {}, [3] = filter("platinum-plate", 30, "vulcanus")},
	}
	if options.inactive then
		slots = {
			["1-a"] = {[1] = filter("ske_plutonium_238", 10, "nauvis")},
			["1-b"] = {[1] = filter("ske_plutonium_238", 10, "nauvis"), [3] = filter("plutonium-238", 30, "nauvis")},
			["1-c"] = {[1] = filter("ske_plutonium_238", 10, "nauvis"), [3] = filter("plutonium-238", 30, "vulcanus")},
			["2-a"] = {[1] = filter("platin-plate", 10, "nauvis")},
			["2-b"] = {[1] = filter("platin-plate", 10, "nauvis"), [3] = filter("platinum-plate", 30, "nauvis")},
			["2-c"] = {[1] = filter("platin-plate", 10, "nauvis"), [3] = filter("platinum-plate", 30, "vulcanus")},
		}
	end
	if options.wrong_runtime_b then slots["1-b"][3].min = 30 end
	if options.old_runtime_a then slots["1-a"] = {[1] = filter("ske_plutonium_238", 10, "nauvis")} end
	if options.extra_item then slots["1-a"][2] = filter("unexpected-item", 1, "nauvis") end
	return slots
end

local function scenario(options)
	options = options or {}
	local report, logs, entities, groups = {problems = {}}, {}, {}, {}
	local function make_section(group)
		local section = {group = group, filters = {}, filters_count = 3}
		groups[group] = groups[group] or section.filters
		section.set_slot = function(slot, requested)
			for occupied, current in pairs(section.filters) do
				if current.value and current.value.name == requested.value.name
					and current.value.quality.name == requested.value.quality then return occupied end
			end
			section.filters[slot] = {value = {type = requested.value.type, name = requested.value.name,
				quality = {name = requested.value.quality}}, min = requested.min,
				import_from = {name = requested.import_from}}
		end
		section.get_slot = function(slot) return section.filters[slot] or {} end
		return section
	end
	local surface = {
		request_to_generate_chunks = function() end,
		force_generate_chunk_requests = function() end,
		set_tiles = function(tiles, correct_tiles)
			check(type(tiles) == "table" and tiles[1] and tiles.tiles == nil, "set_tiles must use positional arguments")
			check(correct_tiles == false, "set_tiles correct_tiles flag must be false")
		end,
		find_entities_filtered = function(filters)
			local found = {}
			for _, entity in ipairs(entities) do
				if filters.position then
					if math.abs(entity.position.x - filters.position.x) < 0.2
						and math.abs(entity.position.y - filters.position.y) < 0.2 then found[#found + 1] = entity end
				elseif filters.type == "container" and entity.type == "container" then
					found[#found + 1] = entity
				elseif filters.type == "logistic-container" and entity.type == "logistic-container" then
					found[#found + 1] = entity
				end
			end
			return found
		end,
		create_entity = function(spec)
			local position = {x = spec.position[1], y = spec.position[2]}
			local inventory = {items = {}}
			local entity = {name = spec.name, position = position, force = spec.force, valid = true,
				type = (spec.name == "requester-chest" or spec.name == "buffer-chest") and "logistic-container" or "container",
				unit_number = #entities + 1, inventory = inventory}
			entity.set_recipe = function(recipe) entity.recipe = {name = recipe} end
			entity.get_recipe = function() return entity.recipe end
			entity.get_inventory = function()
				inventory.insert = function(stack)
					inventory.items[#inventory.items + 1] = {name = stack.name, quality = stack.quality, count = stack.count}
					return stack.count
				end
				inventory.get_contents = function() return inventory.items end
				return inventory
			end
			entity.get_logistic_sections = function()
				return {sections = entity.sections or {}, add_section = function(group)
					entity.sections = entity.sections or {}
					local section = make_section(group)
					entity.sections[#entity.sections + 1] = section
					return section
				end}
			end
			entities[#entities + 1] = entity
			return entity
		end,
	}
	local tech = {}
	for _, name in ipairs({"automation", "logistics", "electronics", "steel-processing", "logistic-system"}) do
		tech[name] = {researched = false}
	end
	local force = {name = "player", technologies = tech, create_logistic_group = function() end}
	local mod_settings = {old = {mod = "razi-protocol", setting_type = "startup", type = "bool-setting", default_value = false}}
	local item_prototypes = { ["iron-plate"] = {}, ["copper-plate"] = {}, ["steel-plate"] = {},
		["ske_plutonium_238"] = {}, ["plutonium-238"] = {}, ["platin-plate"] = {}, ["platinum-plate"] = {}}
	if options.missing_from then item_prototypes["ske_plutonium_238"] = nil; item_prototypes["platin-plate"] = nil end
	local hooks = {}
	local active_version = options.version or "3.6.1"
	rawset(_G, "storage", {})
	rawset(_G, "prototypes", {entity = { ["assembling-machine-2"] = {}, ["electric-furnace"] = {}, ["chemical-plant"] = {},
		["steel-chest"] = {}, ["requester-chest"] = {}, ["buffer-chest"] = {}},
		recipe = { ["iron-gear-wheel"] = {}, ["electronic-circuit"] = {}, ["copper-cable"] = {}, ["iron-plate"] = {}, ["plastic-bar"] = {}},
		item = item_prototypes, quality = {uncommon = {}}, mod_setting = mod_settings,
		mod_data = { ["razi-merges"] = {data = {runtime_pairs = options.inactive and {} or {
			{from = "ske_plutonium_238", to = "plutonium-238"}}}}}})
	rawset(_G, "defines", {inventory = {chest = 1}})
	rawset(_G, "settings", {startup = {old = {value = false}}})
	rawset(_G, "game", {surfaces = {nauvis = surface}, forces = {player = force},
		difficulty_settings = {spoil_time_modifier = 1}})
	rawset(_G, "script", {
		active_mods = { ["razi-protocol"] = active_version },
		on_init = function(fn) hooks.init = fn end,
		on_configuration_changed = function(fn) hooks.changed = fn end,
		on_nth_tick = function(_, fn) hooks.tick = fn end,
	})
	rawset(_G, "helpers", {table_to_json = function(value) return value end, write_file = function(_, value) report = value end})
	rawset(_G, "log", function(message) logs[#logs + 1] = message end)
	package.loaded["control"] = nil
	dofile("tests/load/upgrade-base/control.lua")
	hooks.init()
	if options.old_storage then
		storage.expected.request_chests = nil
	end
	if options.missing_requester or options.missing_buffer then
		local missing_x = options.missing_requester and 20 or 26
		for index, entity in ipairs(entities) do
			if entity.position.x == missing_x and entity.position.y == 0 then
				table.remove(entities, index)
				break
			end
		end
	elseif options.replace_requester then
		for _, entity in ipairs(entities) do
			if entity.position.x == 20 and entity.position.y == 0 then entity.name = "replacement-logistic-chest" end
		end
	end
	local duplicate_result
	for _, entity in ipairs(entities) do
		if entity.type == "logistic-container" and entity.position.x == 20 then
			for _, section in ipairs(entity.sections) do
				if section.group == "razi-upgrade-base-1-b" then
					duplicate_result = section.set_slot(2, {
						value = {type = "item", name = "ske_plutonium_238", quality = "normal"},
						min = 1, import_from = "nauvis",
					})
				end
			end
			break
		end
	end
	local post_slots = explicit_migrated_slots(options)
	for _, entity in ipairs(entities) do
		for _, item in ipairs(entity.inventory.items) do
			if item.name == "ske_plutonium_238" then item.name = "plutonium-238" end
			if item.name == "platin-plate" then item.name = "platinum-plate" end
		end
		if entity.type == "logistic-container" then
			for index = #entity.sections, 1, -1 do
				local section = entity.sections[index]
				local pair_index, case_name = section.group:match("razi%-upgrade%-base%-(%d+)%-(%a)$")
				if options.missing_group and entity.position.x == 26 and section.group == options.missing_group then
					table.remove(entity.sections, index)
				else
					if pair_index then
						local simulated = {}
						for slot, value in pairs(post_slots[pair_index .. "-" .. case_name] or {}) do
							simulated[slot] = value.value and filter(value.value.name, value.min, value.import_from.name) or {}
						end
						section.filters = simulated
					end
				end
			end
		end
	end
	if options.inactive then item_prototypes["platinum-plate"] = nil end
	if options.reset_spoil then game.difficulty_settings.spoil_time_modifier = 1 end
	hooks.changed({mod_changes = { ["razi-protocol"] = {old_version = active_version, new_version = "3.7.2"}}})
	hooks.tick()
	return report, storage, logs, surface, groups, entities, duplicate_result
end

local good, good_storage, _, surface, _, _, duplicate_result = scenario()
check(good.old_version == "3.6.1" and good.new_version == "3.7.2", "upgrade versions must be reported")
check(#good.problems == 0, "the six explicit migrated request layouts should pass")
check(good_storage.counts.requests == 10, "all six request cases must build ten slots")
check(good_storage.expected.request_chests["20.0,0.0"] == "requester-chest"
	and good_storage.expected.request_chests["26.0,0.0"] == "buffer-chest", "both request chest positions must be recorded")
check(#good.merges == 6, "both pairs must report all three cases")

local function assert_missing_request_chest(report, chest_position)
	local found = false
	for _, problem in ipairs(report.problems) do
		if problem.check == "request chest" and problem.where == chest_position
			and problem.expected ~= "missing" and problem.got == "missing" then found = true end
	end
	check(found, "missing request chest must report its position and expected prototype")
	for _, merge in ipairs(report.merges) do
		if merge.built then check(not merge.checked, "missing request chest must make built merge cases unchecked") end
	end
end

local missing_requester = scenario({missing_requester = true})
assert_missing_request_chest(missing_requester, "20.0,0.0")
local missing_buffer = scenario({missing_buffer = true})
assert_missing_request_chest(missing_buffer, "26.0,0.0")
local replaced_requester = scenario({replace_requester = true})
for _, problem in ipairs(replaced_requester.problems) do
	check(problem.check ~= "request chest", "a different logistic container prototype at the position is acceptable")
end
local old_request_chests = scenario({old_storage = true})
for _, merge in ipairs(old_request_chests.merges) do
	if merge.built then check(not merge.checked, "old storage without request_chests must leave built cases unchecked") end
end

local before_shipped, before_storage = scenario({version = "3.6.1"})
local equal_shipped, equal_storage = scenario({version = "3.7.0"})
local newer_shipped, newer_storage = scenario({version = "3.7.1"})
local ten_shipped, ten_storage = scenario({version = "3.10.0"})
local function assert_json_skipped(report, storage, version)
	local count = 0
	for _, merge in ipairs(report.merges) do
		if merge.kind == "json" then
			count = count + 1
			if version == "3.6.1" then
				check(merge.built and merge.checked, "unshipped JSON pair must be built and checked")
			else
				check(not merge.built and not merge.checked, "shipped JSON pair must be reported unbuilt and unchecked")
			end
		elseif merge.kind == "runtime" then
			check(merge.built and merge.checked, "runtime pair is always built and checked")
		end
	end
	check(count == 3, "JSON pair must retain all three report cases")
	if version == "3.6.1" then
		check(storage.counts.requests == 10, "JSON pair is built before its migration ships")
		check(not storage.skipped_pairs["ske_plutonium_238"], "runtime pair is never skipped")
		check(not storage.skipped_pairs["platin-plate"], "JSON pair is built before its migration ships")
	else
		check(storage.counts.requests == 5, "JSON pair is not built after its migration ships")
		check(storage.skipped_pairs["platin-plate"], "JSON pair skip decision is saved during build")
		check(not storage.skipped_pairs["ske_plutonium_238"], "runtime pair is never skipped")
		check(#report.problems == 0, "skipped JSON pair adds no problems")
		check(table.concat(report.skipped, " "):find(version, 1, true), "skip reason includes map version")
	end
end
assert_json_skipped(before_shipped, before_storage, "3.6.1")
assert_json_skipped(equal_shipped, equal_storage, "3.7.0")
assert_json_skipped(newer_shipped, newer_storage, "3.7.1")
assert_json_skipped(ten_shipped, ten_storage, "3.10.0")

local table_call_ok = pcall(surface.set_tiles, {tiles = {{name = "refined-concrete", position = {0, 0}}}}, false)
check(not table_call_ok, "set_tiles must reject a table-shaped call")
check(duplicate_result == 1, "a second slot for the same item and quality must return the occupied slot")

local wrong_count = scenario({wrong_runtime_b = true})
local has_request = false
for _, problem in ipairs(wrong_count.problems) do
	if problem.check == "request" then has_request = true end
end
check(has_request, "runtime b with 30 instead of 40 must fail request validation")

local leftover = scenario({old_runtime_a = true})
local has_leftover = false
for _, problem in ipairs(leftover.problems) do
	if problem.check == "old item left in a request" then has_leftover = true end
end
check(has_leftover, "runtime a with its old item remaining must be reported")

local extra = scenario({extra_item = true})
local has_extra_request = false
for _, problem in ipairs(extra.problems) do
	if problem.check == "request" then has_extra_request = true end
end
check(has_extra_request, "an extra request key must fail request validation")

local missing = scenario({missing_group = "razi-upgrade-base-1-a"})
local has_positioned_request = false
for _, problem in ipairs(missing.problems) do
	if problem.check == "request" and problem.where:find("26.0,0.0", 1, true) then has_positioned_request = true end
end
check(has_positioned_request, "a missing group in one chest must identify that chest position")

local inactive = scenario({inactive = true})
check(#inactive.problems == 2, "inactive pairs with unchanged slots should have only one pair inactive problem each")
for _, problem in ipairs(inactive.problems) do
	check(problem.check == "pair inactive", "unchanged requests on an inactive pair should not produce request failures")
end

local absent, absent_storage = scenario({missing_from = true, inactive = true})
check(#absent.problems == 0, "missing old items are skipped without a merge failure")
check(#absent_storage.skipped > 0, "missing old items are reported as skipped")

local spoil = scenario({reset_spoil = true})
local has_spoil = false
for _, problem in ipairs(spoil.problems) do
	if problem.check == "spoil_time_modifier" then has_spoil = true end
end
check(has_spoil, "a reset spoil modifier must be a problem")

return true
