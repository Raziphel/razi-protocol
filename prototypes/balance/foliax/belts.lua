-- Foliax belts, undergrounds, splitters and its AAI loader move 90 items/s (speed 0.1875,
-- foliax_3.0.13/prototypes/entity.lua:2348, 2465, 2561), the speed of the Krastorio 2 superior belt of chapter 3,
-- but Foliax gives them in chapter 1. They become 60 items/s, the turbo belt of chapter 1. Copies keep their own
-- ratio to the base belt: the bioluminescent copies of Tenebris and the hidden fast versions of Panglia.
-- The underground keeps its reach of 31 tiles, so built underground pairs stay connected.
-- The three Foliax belt technologies also add +2, +4 and +6 to the bulk inserter capacity
-- (technology.lua:1095, 1216, 1478), more than the +10 of all base inserter capacity technologies; they lose it.
-- Run before aai-loaders.planet_tiers, which powers the loader like the Krastorio 2 loader of the same speed.

local M = {}

local base_speed = 0.1875
local new_speed = 0.125

local belt_types = {"transport-belt", "underground-belt", "splitter", "lane-splitter", "loader", "loader-1x1"}
local family = {
	["foliax-transport-belt"] = true,
	["foliax-underground-belt"] = true,
	["foliax-splitter"] = true,
	["aai-foliax-loader"] = true,
}

M.bulk_bonus = {
	["foliax-belts"] = 2,
	["foliax-belts-fast"] = 4,
	["foliax-belts-express"] = 6,
}

local function note(message)
	if log then
		log("razi-protocol: foliax: " .. message)
	end
end

local function base_name(name)
	local base = name:gsub("^bioluminescent%-", ""):gsub("_panglia_fast_version$", "")
	return base
end

local function slow_belts()
	local belt = data.raw["transport-belt"] and data.raw["transport-belt"]["foliax-transport-belt"]
	if not (belt and belt.speed == base_speed) then
		note("belts keep their speed: foliax-transport-belt is not at " .. base_speed)
		return
	end
	for _, type_name in ipairs(belt_types) do
		for name, prototype in pairs(data.raw[type_name] or {}) do
			if family[base_name(name)] and type(prototype.speed) == "number" then
				local old = prototype.speed
				prototype.speed = old * new_speed / base_speed
				note(name .. " speed changed from " .. old .. " to " .. prototype.speed)
			end
		end
	end
end

local function drop_bulk_bonus()
	local technologies = data.raw.technology or {}
	for name, amount in pairs(M.bulk_bonus) do
		local technology = technologies[name]
		local effects = technology and technology.effects
		if effects then
			for index = #effects, 1, -1 do
				local effect = effects[index]
				if effect.type == "bulk-inserter-capacity-bonus" and effect.modifier == amount then
					table.remove(effects, index)
					note(name .. " no longer adds " .. amount .. " to the bulk inserter capacity")
				end
			end
		end
	end
end

function M.data_final_fixes()
	if not (mods and mods["foliax"]) then
		return
	end
	slow_belts()
	drop_bulk_bonus()
end

return M
