-- Runtime: moved resources are kept off existing Nauvis chunks and are added to their destination surfaces.
-- Run from the mod root: lua5.2 tests/lua/test_nauvis_resources_runtime.lua
package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(ok, message)
	if not ok then error(message, 2) end
end

local function deepcopy(value)
	if type(value) ~= "table" then return value end
	local copy = {}
	for key, entry in pairs(value) do
		copy[key] = deepcopy(entry)
	end
	return copy
end

local function same_array(actual, expected, message)
	check(#actual == #expected, message .. ": expected " .. #expected .. " entries, got " .. #actual)
	for index, value in ipairs(expected) do
		check(actual[index] == value, message .. ": unexpected entry at " .. index .. ": " .. tostring(actual[index]))
	end
end

---@class RaziNauvisRuntimeTestSurface
---@field name string
---@field writes integer
---@field settings fun(): table
---@field set_settings fun(settings: table)
---@return RaziNauvisRuntimeTestSurface
local function make_surface(name, settings)
	local writes = 0
	local current = deepcopy(settings)
	local object = {name = name, writes = 0}
	setmetatable(object, {
		__index = function(_, key)
			if key == "map_gen_settings" then return deepcopy(current) end
			if key == "writes" then return writes end
		end,
		__newindex = function(_, key, value)
			if key == "map_gen_settings" then
				writes = writes + 1
				object.writes = writes
				current = deepcopy(value)
			else
				rawset(object, key, value)
			end
		end,
	})
	function object.settings()
		return deepcopy(current)
	end
	function object.set_settings(value)
		writes = writes + 1
		object.writes = writes
		current = deepcopy(value)
	end
	return object
end

local resource_list = require("lib.nauvis_resources")
local runtime = require("scripts.world.nauvis_resources")
local resource_names = {}
for _, entry in ipairs(resource_list.moved) do resource_names[#resource_names + 1] = entry.name end

local function make_settings(names, value)
	local entries = {}
	for _, name in ipairs(names) do entries[name] = deepcopy(value) end
	return entries
end

---@class RaziNauvisRuntimeTestWorld
---@field active_mods table<string, string>
---@field entity_prototypes table<string, table>
---@field control_prototypes table<string, table>
---@field logs string[]
---@field nauvis RaziNauvisRuntimeTestSurface
---@field fulgora RaziNauvisRuntimeTestSurface?
---@return RaziNauvisRuntimeTestWorld
local function prepare(options)
	options = options or {}
	local active_mods, entity_prototypes, recipe_prototypes, control_prototypes = {}, {}, {}, {}
	for _, entry in ipairs(resource_list.moved) do
		for _, mod_name in ipairs(entry.mods) do active_mods[mod_name] = "1.0.0" end
		entity_prototypes[entry.name] = {type = "resource"}
		if entry.recipe then
			recipe_prototypes[entry.recipe] = {ingredients = {{type = "item", name = entry.ingredient or "test-input"}}}
		end
		if not (options.no_control and options.no_control[entry.name]) then
			control_prototypes[entry.name] = {type = "autoplace-control"}
		end
	end
	for _, mod_name in ipairs(options.missing_mods or {}) do active_mods[mod_name] = nil end
	for _, name in ipairs(options.missing_entities or {}) do entity_prototypes[name] = nil end
	for _, name in ipairs(options.missing_controls or {}) do control_prototypes[name] = nil end

	local nauvis = make_surface("nauvis", {
		seed = 1234,
		autoplace_controls = make_settings(resource_names, {frequency = 1, size = 1, richness = 1}),
		autoplace_settings = {entity = {settings = make_settings(resource_names, {frequency = 1, size = 1, richness = 1})},
			tile = {settings = { ["grass-1"] = {} }}},
	})
	local surfaces = {}
	if not options.no_nauvis then surfaces.nauvis = nauvis end
	---@type RaziNauvisRuntimeTestSurface?
	local fulgora
	if not options.no_fulgora then
		fulgora = make_surface("fulgora", {
			autoplace_controls = {},
			autoplace_settings = {entity = {settings = {}}},
		})
		surfaces.fulgora = fulgora
	end

	local logs = {}
	rawset(_G, "storage", {})
	rawset(_G, "script", {active_mods = active_mods})
	rawset(_G, "prototypes", {
		entity = entity_prototypes,
		recipe = recipe_prototypes,
		autoplace_control = control_prototypes,
	})
	rawset(_G, "game", {surfaces = surfaces})
	rawset(_G, "log", function(message) logs[#logs + 1] = message end)
	return {
		active_mods = active_mods,
		entity_prototypes = entity_prototypes,
		control_prototypes = control_prototypes,
		logs = logs,
		nauvis = nauvis,
		fulgora = fulgora,
	}
end

local function entity_setting(surface, name)
	local settings = surface.settings().autoplace_settings
	return settings and settings.entity and settings.entity.settings and settings.entity.settings[name]
end

local function control_setting(surface, name)
	return surface.settings().autoplace_controls[name]
end

local function check_off(setting, message)
	check(setting and setting.frequency == 0 and setting.size == 0 and setting.richness == 0, message)
end

local function includes(values, wanted)
	for _, value in ipairs(values) do
		if value == wanted then return true end
	end
	return false
end

local function includes_log(logs, wanted)
	for _, value in ipairs(logs) do
		if value == wanted then return true end
	end
	return false
end

-- All five resources are switched off on old Nauvis and Imersite is enabled in both Fulgora tables.
local world = prepare()
local first_fulgora = assert(world.fulgora)
local changed = runtime.apply()
same_array(changed, {"nauvis", "fulgora"}, "changed surfaces")
check(storage.razi_nauvis_resources ~= nil, "the storage table is created on first use")
for _, name in ipairs(resource_names) do
	check_off(entity_setting(world.nauvis, name), "Nauvis entity entry is off for " .. name)
	check_off(control_setting(world.nauvis, name), "Nauvis control entry is off for " .. name)
	local saved = storage.razi_nauvis_resources[name] and storage.razi_nauvis_resources[name].nauvis
	local saved_record = assert(type(saved) == "table" and saved,
		"Nauvis ownership and original settings are recorded for " .. name)
	local saved_entity = assert(saved_record.entity,
		"Nauvis ownership and original settings are recorded for " .. name)
	local saved_control = assert(saved_record.control,
		"Nauvis ownership and original settings are recorded for " .. name)
	check(saved_entity.frequency == 1 and saved_control.frequency == 1,
		"Nauvis ownership and original settings are recorded for " .. name)
end
check(type(entity_setting(world.fulgora, "kr-imersite")) == "table"
	and next(entity_setting(world.fulgora, "kr-imersite")) == nil, "Fulgora gets an empty entity setting for Imersite")
check(type(control_setting(world.fulgora, "kr-imersite")) == "table"
	and next(control_setting(world.fulgora, "kr-imersite")) == nil, "Fulgora gets an empty control setting for Imersite")
check(storage.razi_nauvis_resources["kr-imersite"].to == true, "Fulgora ownership is recorded for Imersite")
check(world.nauvis.writes == 1 and first_fulgora.writes == 1, "each surface is assigned once")
check(world.nauvis.settings().seed == 1234 and world.nauvis.settings().autoplace_settings.tile.settings["grass-1"],
	"unrelated map generation settings survive")
check(#world.logs == 6, "each changed surface resource is logged")

-- BZ's ore_fix writes an empty entry only for nil values; the zero-frequency entries stop it from restoring Nauvis.
local after_ore_fix = world.nauvis.settings()
for _, name in ipairs(resource_names) do
	local entries = after_ore_fix.autoplace_settings.entity.settings
	if entries[name] == nil then entries[name] = {} end
	check_off(entries[name], "the BZ nil-only repair leaves OFF in place for " .. name)
end

local log_count = #world.logs
changed = runtime.apply()
same_array(changed, {}, "second pass changed surfaces")
check(world.nauvis.writes == 1 and first_fulgora.writes == 1, "an idempotent pass does not reassign surfaces")
check(#world.logs == log_count, "an idempotent pass does not log again")

-- The control prototype gates all autoplace_controls writes; entity settings still receive OFF.
world = prepare({no_control = {zircon = true}})
runtime.apply()
check_off(entity_setting(world.nauvis, "zircon"), "zircon entity setting is switched off without a control prototype")
check(control_setting(world.nauvis, "zircon").frequency == 1, "zircon's control entry is untouched without its prototype")

world.control_prototypes.zircon = {type = "autoplace-control"}
runtime.apply()
check_off(control_setting(world.nauvis, "zircon"), "a control added after the snapshot is switched off")
world.active_mods.bzzirconium = nil
runtime.apply()
check_off(control_setting(world.nauvis, "zircon"), "a control added after the snapshot is not restored")
check(not includes_log(world.logs,
	"razi-protocol: kept zircon on nauvis (changed after Razi switched it off)"),
	"a control added after the snapshot does not produce a kept log")

-- Fulgora may not exist in an old save; Nauvis still receives its removal settings.
world = prepare({no_fulgora = true})
changed = runtime.apply()
same_array(changed, {"nauvis"}, "Nauvis-only save changed surfaces")
for _, name in ipairs(resource_names) do check_off(entity_setting(world.nauvis, name), "Nauvis is updated without Fulgora") end

-- Removing Imersite-Asteroids restores the Nauvis entry and removes the Fulgora entry owned by razi.
world = prepare()
local imersite_fulgora = assert(world.fulgora)
runtime.apply()
world.active_mods["Imersite-Asteroids"] = nil
changed = runtime.apply()
same_array(changed, {"nauvis", "fulgora"}, "Imersite removal changed surfaces")
check(type(entity_setting(world.nauvis, "kr-imersite")) == "table"
	and entity_setting(world.nauvis, "kr-imersite").frequency == 1
	and entity_setting(world.nauvis, "kr-imersite").size == 1
	and entity_setting(world.nauvis, "kr-imersite").richness == 1,
	"Nauvis Imersite entity settings are restored")
check(type(control_setting(world.nauvis, "kr-imersite")) == "table"
	and control_setting(world.nauvis, "kr-imersite").frequency == 1
	and control_setting(world.nauvis, "kr-imersite").size == 1
	and control_setting(world.nauvis, "kr-imersite").richness == 1,
	"Nauvis Imersite control settings are restored")
check(entity_setting(imersite_fulgora, "kr-imersite") == nil and control_setting(imersite_fulgora, "kr-imersite") == nil,
	"the Fulgora entries owned by razi are removed")
check(storage.razi_nauvis_resources["kr-imersite"] == nil, "Imersite ownership marks are cleared")

-- Player edits made after Razi switches a resource off survive restoration independently per entry.
world = prepare()
runtime.apply()
local player_settings = world.nauvis.settings()
player_settings.autoplace_settings.entity.settings.zircon.frequency = 3
world.nauvis.set_settings(player_settings)
world.active_mods.bzzirconium = nil
runtime.apply()
check(entity_setting(world.nauvis, "zircon").frequency == 3,
	"a changed Nauvis entity setting is kept when its resource is restored")
check(control_setting(world.nauvis, "zircon").frequency == 1,
	"an unchanged Nauvis control setting is restored when its entity setting changed")
check(storage.razi_nauvis_resources.zircon == nil, "changed Nauvis settings clear their ownership state")
check(includes_log(world.logs,
	"razi-protocol: kept zircon on nauvis (changed after Razi switched it off)"),
	"a changed Nauvis setting is logged as kept")

world = prepare()
runtime.apply()
player_settings = world.nauvis.settings()
player_settings.autoplace_controls.zircon.frequency = 3
world.nauvis.set_settings(player_settings)
world.active_mods.bzzirconium = nil
runtime.apply()
check(entity_setting(world.nauvis, "zircon").frequency == 1,
	"an unchanged Nauvis entity setting is restored when its control setting changed")
check(control_setting(world.nauvis, "zircon").frequency == 3,
	"a changed Nauvis control setting is kept when its resource is restored")

-- Reapplying the disable after a player edit moves that edit into the restore snapshot.
world = prepare()
runtime.apply()
player_settings = world.nauvis.settings()
player_settings.autoplace_settings.entity.settings.zircon.frequency = 3
player_settings.autoplace_controls.zircon.frequency = 4
world.nauvis.set_settings(player_settings)
runtime.apply()

local repeated_snapshot = assert(storage.razi_nauvis_resources.zircon.nauvis,
	"the repeated switch-off keeps a Nauvis snapshot")
local repeated_entity = assert(repeated_snapshot.entity, "the repeated switch-off keeps an entity snapshot")
local repeated_control = assert(repeated_snapshot.control, "the repeated switch-off keeps a control snapshot")
check(repeated_entity.frequency == 3 and repeated_control.frequency == 4,
	"a changed setting replaces the restore snapshot before being switched off again")
check_off(entity_setting(world.nauvis, "zircon"), "a repeated switch-off writes OFF after saving the edit")
check_off(control_setting(world.nauvis, "zircon"), "a repeated control switch-off writes OFF after saving the edit")
world.active_mods.bzzirconium = nil
runtime.apply()
check(entity_setting(world.nauvis, "zircon").frequency == 3,
	"a setting saved by a repeated switch-off is restored")
check(control_setting(world.nauvis, "zircon").frequency == 4,
	"a control setting saved by a repeated switch-off is restored")

-- A zero size is a player choice too; preserve the independent entity and control values.
world = prepare()
local custom_settings = world.nauvis.settings()
custom_settings.autoplace_settings.entity.settings.zircon = {frequency = 1, size = 0, richness = 3}
custom_settings.autoplace_controls.zircon = {frequency = 2, size = 0, richness = 4}
world.nauvis.set_settings(custom_settings)
runtime.apply()
local saved_zircon = assert(type(storage.razi_nauvis_resources.zircon.nauvis) == "table"
	and storage.razi_nauvis_resources.zircon.nauvis,
	"the original size-zero entries are copied to storage")
local saved_zircon_entity = assert(saved_zircon.entity,
	"the original size-zero entries are copied to storage")
local saved_zircon_control = assert(saved_zircon.control,
	"the original size-zero entries are copied to storage")
check(saved_zircon_entity.size == 0 and saved_zircon_entity.richness == 3
	and saved_zircon_control.frequency == 2 and saved_zircon_control.size == 0
	and saved_zircon_control.richness == 4, "the original size-zero entries are copied to storage")
world.active_mods.bzzirconium = nil
runtime.apply()
check(entity_setting(world.nauvis, "zircon").frequency == 1
	and entity_setting(world.nauvis, "zircon").size == 0
	and entity_setting(world.nauvis, "zircon").richness == 3, "the original size-zero entity entry is restored")
check(control_setting(world.nauvis, "zircon").frequency == 2
	and control_setting(world.nauvis, "zircon").size == 0
	and control_setting(world.nauvis, "zircon").richness == 4, "the original size-zero control entry is restored")

-- A game started while Imersite was moved has no Nauvis entry to remember: the entry of a new game is used.
world = prepare()
custom_settings = world.nauvis.settings()
custom_settings.autoplace_settings.entity.settings["kr-imersite"] = nil
custom_settings.autoplace_controls["kr-imersite"] = nil
world.nauvis.set_settings(custom_settings)
rawset(world.nauvis, "planet", {prototype = {map_gen_settings = {
	autoplace_controls = {["kr-imersite"] = {frequency = 5, size = 1, richness = 1}},
	autoplace_settings = {entity = {settings = {["kr-imersite"] = {frequency = 6, size = 1, richness = 1}}}},
}}})
runtime.apply()
check_off(entity_setting(world.nauvis, "kr-imersite"), "a missing Nauvis entry is switched off")
world.active_mods["Imersite-Asteroids"] = nil
runtime.apply()
check(entity_setting(world.nauvis, "kr-imersite").frequency == 6
	and control_setting(world.nauvis, "kr-imersite").frequency == 5,
	"a missing Nauvis entry is restored from the planet")

-- New records preserve absent entries; legacy boolean records retain the old empty-entry restore behavior.
world = prepare()
custom_settings = world.nauvis.settings()
custom_settings.autoplace_settings.entity.settings.zircon = nil
custom_settings.autoplace_controls.zircon = nil
world.nauvis.set_settings(custom_settings)
runtime.apply()

local saved_absent_zircon = assert(type(storage.razi_nauvis_resources.zircon.nauvis) == "table"
	and storage.razi_nauvis_resources.zircon.nauvis,
	"an absent entity entry and a managed absent control entry are represented")
check(saved_absent_zircon.entity == nil and saved_absent_zircon.control_managed == true,
	"an absent entity entry and a managed absent control entry are represented")
world.active_mods.bzzirconium = nil
runtime.apply()
check(entity_setting(world.nauvis, "zircon") == nil and control_setting(world.nauvis, "zircon") == nil,
	"absent player entries are restored as absent")

world = prepare()
local legacy_settings = world.nauvis.settings()
legacy_settings.autoplace_settings.entity.settings.zircon = {frequency = 0, size = 0, richness = 0}
legacy_settings.autoplace_controls.zircon = {frequency = 0, size = 0, richness = 0}
world.nauvis.set_settings(legacy_settings)
storage.razi_nauvis_resources = {zircon = {nauvis = true}}
legacy_settings = world.nauvis.settings()
legacy_settings.autoplace_settings.entity.settings.zircon.frequency = 3
legacy_settings.autoplace_controls.zircon.frequency = 3
world.nauvis.set_settings(legacy_settings)
runtime.apply()
check(storage.razi_nauvis_resources.zircon.nauvis == true,
	"a repeated switch-off leaves the legacy boolean ownership record unchanged")
check_off(entity_setting(world.nauvis, "zircon"), "a repeated legacy switch-off restores OFF")
check_off(control_setting(world.nauvis, "zircon"), "a repeated legacy control switch-off restores OFF")
world.active_mods.bzzirconium = nil
runtime.apply()
check(next(entity_setting(world.nauvis, "zircon")) == nil and next(control_setting(world.nauvis, "zircon")) == nil,
	"a legacy boolean ownership record still restores empty entries")
check(storage.razi_nauvis_resources.zircon == nil, "the legacy ownership record is cleared after restore")

-- Removing bzzirconium also removes the saved zircon records when both prototypes disappear.
world = prepare()
runtime.apply()
world.active_mods.bzzirconium = nil
world.entity_prototypes.zircon = nil
world.control_prototypes.zircon = nil
changed = runtime.apply()
check(includes(changed, "nauvis"), "Nauvis is reassigned when the removed zircon entries are cleared")
check(entity_setting(world.nauvis, "zircon") == nil and control_setting(world.nauvis, "zircon") == nil,
	"removed zircon prototypes leave no Nauvis settings")
check(storage.razi_nauvis_resources.zircon == nil, "the removed zircon ownership mark is cleared")
check(not includes_log(world.logs,
	"razi-protocol: kept zircon on nauvis (changed after Razi switched it off)"),
	"removed prototypes do not produce a kept log")

-- A resource that was not marked by razi and is not moved keeps even foreign OFF entries.
world = prepare()
for _, entry in ipairs(resource_list.moved) do
	for _, mod_name in ipairs(entry.mods) do world.active_mods[mod_name] = nil end
end
local before = world.nauvis.settings()
before.autoplace_settings.entity.settings.zircon = {frequency = 0, size = 0, richness = 0}
before.autoplace_controls.zircon = {frequency = 0, size = 0, richness = 0}
world.nauvis.set_settings(before)
local writes_before = world.nauvis.writes
changed = runtime.apply()
same_array(changed, {}, "unowned entries changed surfaces")
check(world.nauvis.writes == writes_before, "unowned entries do not trigger an assignment")
check_off(entity_setting(world.nauvis, "zircon"), "a foreign entity OFF setting is kept")
check_off(control_setting(world.nauvis, "zircon"), "a foreign control OFF setting is kept")

-- A save started on another planet may not have Nauvis yet.
prepare({no_nauvis = true, no_fulgora = true})
changed = runtime.apply()
same_array(changed, {}, "save without surfaces changed surfaces")

rawset(_G, "storage", nil)
rawset(_G, "script", nil)
rawset(_G, "prototypes", nil)
rawset(_G, "game", nil)
rawset(_G, "log", nil)
print("test_nauvis_resources_runtime: ok")
