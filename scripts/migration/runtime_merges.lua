local common = require("scripts.migration.runtime_merges.common")
local inventory = require("scripts.migration.runtime_merges.inventory")
local umr = require("scripts.migration.runtime_merges.umr")
local world = require("scripts.migration.runtime_merges.world")
local belts = require("scripts.migration.runtime_merges.belts")
local entity_filters = require("scripts.migration.runtime_merges.entity_filters")
local logistics = require("scripts.migration.runtime_merges.logistics")
local plans = require("scripts.migration.runtime_merges.plans")

local M = {}
local MIGRATION_VERSION = 1
local MAX_FAILURES = 3

---@return RaziRuntimeMergePair[]?
local function active_pairs()
	local mod_data = prototypes.mod_data and prototypes.mod_data["razi-merges"]
	if not mod_data or not mod_data.data then
		return nil
	end
	---@type RaziRuntimeMergePair[]
	local result = {}
	local runtime_pairs = mod_data.data.runtime_pairs or {}
	if type(runtime_pairs) ~= "table" then
		return {}
	end
	---@type RaziRuntimeMergePair[]
	local checked_runtime_pairs = runtime_pairs
	for _, pair in ipairs(checked_runtime_pairs) do
		if type(pair) == "table" and type(pair.from) == "string" and type(pair.to) == "string" then
			result[#result + 1] = {from = pair.from, to = pair.to}
		end
	end
	table.sort(result, function(left, right)
		return left.from < right.from
	end)
	return result
end

---@param active_list RaziRuntimeMergePair[]
---@return table<string, RaziRuntimeMergeMigrationState>, RaziRuntimeMergePair[]
local function prepare_state(active_list)
	local states = storage.razi_crushed_coal or {}
	storage.razi_crushed_coal = states
	---@type table<string, RaziRuntimeMergePair>
	local active = {}
	for _, pair in ipairs(active_list) do
		active[pair.from] = pair
	end
	for from in pairs(states) do
		if not active[from] then
			states[from] = nil
		end
	end

	---@type RaziRuntimeMergePair[]
	local pending = {}
	for _, pair in ipairs(active_list) do
		local state = states[pair.from]
		if type(state) ~= "table" or state.to ~= pair.to or state.version ~= MIGRATION_VERSION then
			state = {to = pair.to, version = MIGRATION_VERSION, failures = 0}
			states[pair.from] = state
		end
		if state.status ~= "done" and state.status ~= "done_with_leftover" then
			pending[#pending + 1] = pair
		end
	end
	return states, pending
end

---@param pairs RaziRuntimeMergePair[]
---@param pending RaziRuntimeMergePair[]
---@param forces LuaForce[]
---@param players LuaPlayer[]
---@return RaziRuntimeMergeContext
local function run_migration(pairs, pending, forces, players)
	---@type RaziRuntimeMergeContext
	local context = {
		pairs = pending,
		pairs_by_from = {},
		failures = {},
		stats = {stacks = 0, filters = 0, plans = 0, left = 0, refused = 0, spilled = 0},
		seen_entities = {},
		seen_inventories = {},
		seen_grids = {},
		seen_linked = {},
		skip_inventories = {},
	}
	for _, pair in ipairs(pending) do
		context.pairs_by_from[pair.from] = pair
	end

	umr.disable_old_recipes(forces, pairs)
	if #pending == 0 then
		return context
	end

	local surfaces = world.collect()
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
		local state = states[pair.from]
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
	storage.razi_crushed_coal = {}
end

---@param _event EventData
function M.on_configuration_changed(_event)
	local active_list = active_pairs()
	if not active_list then
		return
	end
	local states, pending = prepare_state(active_list)
	local forces = common.sorted_values(game.forces, function(left, right)
		return left.index < right.index
	end)
	local players = inventory.sorted_players()
	local context = run_migration(active_list, pending, forces, players)
	if #pending == 0 then
		return
	end
	local retry_notes = finish_state(states, pending, context)
	local retry_text = retry_notes ~= "" and ("; refusals " .. retry_notes) or ""
	log(("razi-protocol: crushed coal migration moved %d stacks, %d filters and %d plans, spilled %d items, %d left%s")
		:format(context.stats.stacks, context.stats.filters, context.stats.plans, context.stats.spilled,
			context.stats.left, retry_text))
end

return M
