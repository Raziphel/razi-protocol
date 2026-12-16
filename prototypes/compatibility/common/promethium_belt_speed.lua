-- LithiumBattery 8.2.3 redefines the Promethium belt prototypes at its 75/s default (prototypes/hea-belt.lua:268-273).
-- Keep that default on Razi's 120/s tier, while leaving a player-selected 90/s setting alone.
local promethium_belt_speed = {}

local DEFAULT_SPEED = 0.15625
local TARGET_SPEED = 0.25
local MEMBERS = {
	{"transport-belt", "promethium-transport-belt"},
	{"underground-belt", "promethium-underground-belt"},
	{"splitter", "promethium-splitter"},
}

local function set_default_speed(type_name, name)
	local prototype = data.raw[type_name] and data.raw[type_name][name]
	if prototype and prototype.speed == DEFAULT_SPEED then
		prototype.speed = TARGET_SPEED
		log("razi-protocol: " .. name .. " runs at the pinned Promethium speed of 120/s")
	end
end

function promethium_belt_speed.data_final_fixes()
	local speed = settings and settings.startup and settings.startup["ao-hea-belt-speed"]
	if not (mods and mods.LithiumBattery and mods["biological-machines-promethium-belts"]
		and speed and speed.value == "75/s") then
		return
	end

	for _, member in ipairs(MEMBERS) do
		set_default_speed(member[1], member[2])
	end
end

return promethium_belt_speed
