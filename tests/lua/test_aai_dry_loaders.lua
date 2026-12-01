---@diagnostic disable: lowercase-global, missing-fields
-- Checks that Krastorio 2 loaders are re-enabled when aai-loaders is removed.
-- Run from the mod root with the library bootstrap: tests/run.sh
package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(ok, message)
	if not ok then
		error(message, 2)
	end
end

local dry_loaders = require("scripts.compatibility.aai-loaders.dry_loaders")

local function entity(name, disabled_by_script)
	local disabled = disabled_by_script
	local writes = 0
	local instance = { name = name }
	setmetatable(instance, {
		__index = function(_, key)
			if key == "disabled_by_script" then
				return disabled
			end
		end,
		__newindex = function(target, key, value)
			if key == "disabled_by_script" then
				disabled = value
				writes = writes + 1
			else
				rawset(target, key, value)
			end
		end,
	})
	return instance, function()
		return disabled, writes
	end
end

local function surface(entities)
	local instance = { searches = 0 }
	instance.find_entities_filtered = function(filter)
		instance.searches = instance.searches + 1
		check(type(filter.name) == "table", "The loader lookup uses a list of prototype names")
		local result = {}
		for _, candidate in ipairs(entities) do
			for _, name in ipairs(filter.name) do
				check(prototypes.entity[name] ~= nil, "The lookup skips missing entity prototypes")
				if candidate.name == name then
					result[#result + 1] = candidate
					break
				end
			end
		end
		return result
	end
	return instance
end

local function set_runtime(entity_prototypes, surfaces)
	local logs = {}
	rawset(_G, "prototypes", { entity = entity_prototypes })
	rawset(_G, "game", { surfaces = surfaces })
	rawset(_G, "log", function(message)
		logs[#logs + 1] = message
	end)
	return logs
end

local disabled_nauvis, disabled_nauvis_state = entity("kr-loader", true)
local enabled_nauvis, enabled_nauvis_state = entity("kr-loader", false)
local disabled_vulcanus, disabled_vulcanus_state = entity("kr-loader", true)
local nauvis = surface({ disabled_nauvis, enabled_nauvis })
local vulcanus = surface({ disabled_vulcanus })
local logs = set_runtime({ ["kr-loader"] = {} }, { nauvis = nauvis, vulcanus = vulcanus })

dry_loaders.on_configuration_changed({
	mod_changes = { ["aai-loaders"] = { old_version = "0.3.0", new_version = nil } },
})
local disabled, writes = disabled_nauvis_state()
check(disabled == false and writes == 1, "A disabled Krastorio 2 loader is re-enabled")
disabled, writes = enabled_nauvis_state()
check(disabled == false and writes == 0, "An enabled loader is left untouched")
disabled, writes = disabled_vulcanus_state()
check(disabled == false and writes == 1, "Loaders on every surface are re-enabled")
check(nauvis.searches == 1 and vulcanus.searches == 1, "Each surface is searched once")
check(#logs == 1 and logs[1] == "razi-protocol: 2 Krastorio 2 loaders switched back on after aai-loaders was removed",
	"Re-enabled loaders are logged once with their count")

local updated_surface = surface({})
logs = set_runtime({ ["kr-loader"] = {} }, { nauvis = updated_surface })
dry_loaders.on_configuration_changed({
	mod_changes = { ["aai-loaders"] = { old_version = "0.3.0", new_version = "0.3.1" } },
})
check(updated_surface.searches == 0 and #logs == 0, "Updating aai-loaders does not change loader state")

local unchanged_surface = surface({})
logs = set_runtime({ ["kr-loader"] = {} }, { nauvis = unchanged_surface })
dry_loaders.on_configuration_changed({ mod_changes = {} })
check(unchanged_surface.searches == 0 and #logs == 0, "An unrelated configuration change does not change loader state")

local no_prototype_surface = surface({})
logs = set_runtime({}, { nauvis = no_prototype_surface })
dry_loaders.on_configuration_changed({
	mod_changes = { ["aai-loaders"] = { old_version = "0.3.0", new_version = nil } },
})
check(no_prototype_surface.searches == 0 and #logs == 0, "Missing loader prototypes are skipped")

local file = assert(io.open("scripts/events/lifecycle.lua", "r"))
local source = file:read("*a")
file:close()
check(source:find('require("scripts.compatibility.aai-loaders.dry_loaders")', 1, true),
	"The lifecycle loads the dry loader compatibility module")
check(source:find("aai_dry_loaders.on_configuration_changed(event)", 1, true),
	"The lifecycle calls the dry loader handler on configuration changes")

print("test_aai_dry_loaders: ok")
