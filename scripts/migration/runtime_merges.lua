local common = require("scripts.migration.runtime_merges.common")
local inventory = require("scripts.migration.runtime_merges.inventory")
local umr = require("scripts.migration.runtime_merges.umr")
local world = require("scripts.migration.runtime_merges.world")
local fluid_migration = require("scripts.migration.runtime_merges.fluids")
local belts = require("scripts.migration.runtime_merges.belts")
local entity_filters = require("scripts.migration.runtime_merges.entity_filters")
local logistics = require("scripts.migration.runtime_merges.logistics")
local plans = require("scripts.migration.runtime_merges.plans")

local M = {}
-- 2: landed cargo pods are searched too. Pairs that version 1 finished get one more pass, over those pods only.
local MIGRATION_VERSION = 2
local MAX_FAILURES = 3

---@param pair RaziRuntimeMergePair
---@return string
local function state_key(pair)
	return pair.kind .. ":" .. pair.from
end

---@return RaziRuntimeMergePair[]?
local function active_pairs()
	local mod_data = prototypes.mod_data and prototypes.mod_data["razi-merges"]
	if not mod_data or not mod_data.data then
		return nil
	end
	local result = {}
	local runtime_pairs = mod_data.data.runtime_pairs or {}
	if type(runtime_pairs) ~= "table" then
		return result
	end
	for _, pair in ipairs(runtime_pairs) do
		if type(pair) == "table" and type(pair.kind) == "string" and type(pair.from) == "string"
			and type(pair.to) == "string" and type(pair.chain) == "string"
		then
			if pair.kind == "items" or pair.kind == "fluids" then
				result[#result + 1] = {
					kind = pair.kind,
					from = pair.from,
					to = pair.to,
					chain = pair.chain,
				}
			else
				log("razi-protocol: skipped runtime merge " .. pair.kind .. " " .. pair.from .. " -> " .. pair.to)
			end
		end
	end
	table.sort(result, function(left, right)
		if left.kind ~= right.kind then
			return left.kind < right.kind
		end
		return left.from < right.from
	end)
	return result
end

---@param active_list RaziRuntimeMergePair[]
---@return table<string, RaziRuntimeMergeMigrationState>, RaziRuntimeMergePair[], boolean
local function prepare_state(active_list)
	local states = storage.razi_runtime_merges or {}
	storage.razi_runtime_merges = states
	local legacy_states = storage.razi_crushed_coal
	if type(legacy_states) == "table" then
		for from, state in pairs(legacy_states) do
			if type(from) == "string" and type(state) == "table" then
				local key = "items:" .. from
				if states[key] == nil then
					states[key] = state
				end
			end
			legacy_states[from] = nil
		end
	end
	storage.razi_crushed_coal = nil

	local active = {}
	for _, pair in ipairs(active_list) do
		active[state_key(pair)] = pair
	end
	for key in pairs(states) do
		if not active[key] then
			states[key] = nil
		end
	end

	local pending = {}
	local pods_only = true
	for _, pair in ipairs(active_list) do
		local key = state_key(pair)
		local state = states[key]
		local missed_pods = type(state) == "table" and state.version == 1 and state.to == pair.to and state.chain == pair.chain
			and (state.status == "done" or state.status == "done_with_leftover")
		if type(state) ~= "table" or state.to ~= pair.to or state.chain ~= pair.chain
			or state.version ~= MIGRATION_VERSION
		then
			state = {to = pair.to, chain = pair.chain, version = MIGRATION_VERSION, failures = 0}
			states[key] = state
		end
		if state.status ~= "done" and state.status ~= "done_with_leftover" then
			pending[#pending + 1] = pair
			pods_only = pods_only and missed_pods
		end
	end
	return states, pending, pods_only
end

---@param pairs RaziRuntimeMergePair[]
---@param pending RaziRuntimeMergePair[]
---@param forces LuaForce[]
---@param players LuaPlayer[]
---@param pods_only boolean
---@return RaziRuntimeMergeContext
local function run_migration(pairs, pending, forces, players, pods_only)
	---@type RaziRuntimeMergeContext
	local context = {
		item_pairs = {},
		item_pairs_by_from = {},
		fluid_pairs = {},
		fluid_pairs_by_from = {},
		failures = {},
		stats = {stacks = 0, filters = 0, plans = 0, left = 0, fluids = 0, fluid_left = 0, refused = 0, spilled = 0},
		seen_entities = {},
		seen_inventories = {},
		seen_grids = {},
		seen_fluid_segments = {},
		seen_linked = {},
		skip_inventories = {},
	}
	for _, pair in ipairs(pending) do
		local list, by_from
		if pair.kind == "fluids" then
			list, by_from = context.fluid_pairs, context.fluid_pairs_by_from
		else
			list, by_from = context.item_pairs, context.item_pairs_by_from
		end
		list[#list + 1] = pair
		by_from[pair.from] = pair
	end

	umr.disable_old_recipes(forces, pairs)
	if #pending == 0 then
		return context
	end

	-- A full search takes half a minute on a large save.
	if pods_only then
		for _, entry in ipairs(world.collect({"temporary-container"})) do
			for _, entity in ipairs(entry.entities) do
				inventory.process_entity(entity, context)
			end
		end
		return context
	end

	local surfaces = world.collect()
	fluid_migration.process_surfaces(surfaces, context)
	for _, entry in ipairs(surfaces) do
		umr.process_surface(entry.surface, entry.entities, context)
	end
	for _, entry in ipairs(surfaces) do
		for _, entity in ipairs(entry.entities) do
			inventory.process_entity(entity, context)
		end
	end
	inventory.process_players(context, players)

	for _, entry in ipairs(surfaces) do
		belts.process_entities(entry.entities, context)
	end
	for _, entry in ipairs(surfaces) do
		entity_filters.process_entities(entry.entities, context)
	end
	for _, entry in ipairs(surfaces) do
		logistics.process_entities(entry.entities, context)
	end
	logistics.process_players(players, context)
	logistics.process_groups(forces, context)
	for _, entry in ipairs(surfaces) do
		plans.process_entities(entry.entities, context)
	end
	return context
end

---@param states table<string, RaziRuntimeMergeMigrationState>
---@param pending RaziRuntimeMergePair[]
---@param context RaziRuntimeMergeContext
---@return string
local function finish_state(states, pending, context)
	local retry_notes = {}
	for _, pair in ipairs(pending) do
		local state = states[state_key(pair)]
		local failures = context.failures[pair.from] or 0
		if failures > 0 then
			state.failures = (state.failures or 0) + 1
			if state.failures >= MAX_FAILURES then
				state.status = "done_with_leftover"
			else
				state.status = nil
			end
			retry_notes[#retry_notes + 1] = pair.from .. "=" .. state.failures
		else
			state.failures = 0
			state.status = "done"
		end
	end
	return table.concat(retry_notes, ", ")
end

function M.on_init()
	storage.razi_runtime_merges = {}
end

---@param _event EventData
function M.on_configuration_changed(_event)
	local active_list = active_pairs()
	if not active_list then
		return
	end
	local states, pending, pods_only = prepare_state(active_list)
	local forces = common.sorted_values(game.forces, function(left, right)
		return left.index < right.index
	end)
	local players = inventory.sorted_players()
	local context = run_migration(active_list, pending, forces, players, pods_only)
	if #pending == 0 then
		return
	end
	local retry_notes = finish_state(states, pending, context)
	local retry_text = retry_notes ~= "" and ("; refusals " .. retry_notes) or ""
	log(("razi-protocol: runtime merge migration moved %d stacks and %.3f fluid units, %d filters and %d plans, "
		.. "spilled %d items, %d items and %.3f fluid units left%s")
		:format(context.stats.stacks, context.stats.fluids, context.stats.filters, context.stats.plans,
			context.stats.spilled, context.stats.left, context.stats.fluid_left, retry_text))
end

return M
