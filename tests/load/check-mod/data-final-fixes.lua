-- Runs after every other mod in the data stage of tests/load/run.sh (the name sorts last and it needs razi-protocol).
-- Stops the load on what the game would only fail on later, or not at all, and logs the numbers that have a limit.
local problems = {}

local function count(prototypes)
	local total = 0
	for _ in pairs(prototypes or {}) do
		total = total + 1
	end
	return total
end

-- a lab that lists a science pack twice (razi adds pack lists to labs of other mods)
for name, lab in pairs(data.raw.lab or {}) do
	local seen = {}
	for _, input in ipairs(lab.inputs or {}) do
		if seen[input] then
			problems[#problems + 1] = "lab " .. name .. " lists " .. input .. " twice in inputs"
		end
		seen[input] = true
	end
end

---@param version string "2.1.25"
---@param minimum integer[] {2, 1, 25}
---@return boolean
local function at_least(version, minimum)
	local parts = {}
	for number in string.gmatch(version, "%d+") do
		parts[#parts + 1] = tonumber(number)
	end
	for i, wanted in ipairs(minimum) do
		local have = parts[i] or 0
		if have ~= wanted then
			return have > wanted
		end
	end
	return true
end

-- Engine limits by prototype type (ids are 8 or 16 bit). The check fails from 90 % of the limit, so a mod update that
-- adds a few more is caught before players hit the limit; recipes fail earlier, from 55000 (84 %), as before.
-- Measured on 2.1.25 (2026-12-02): autoplace-control 255, collision-layer 256, trivial-smoke 255; tile-effect 32 before
-- 2.1.25 and 255 from it; recipe ids are 16 bit.
local limits = {
	["tile-effect"] = at_least(mods["base"], {2, 1, 25}) and 255 or 32,
	["trivial-smoke"] = 255,
	["autoplace-control"] = 255,
	["collision-layer"] = 256,
	recipe = 65535,
}
local fail_from = {recipe = 55000}
local limit_order = {"tile-effect", "trivial-smoke", "autoplace-control", "collision-layer", "recipe"}
local counts = {}
for _, type_name in ipairs(limit_order) do
	local total, limit = count(data.raw[type_name]), limits[type_name]
	counts[#counts + 1] = type_name .. " " .. total .. " of " .. limit
	local threshold = fail_from[type_name] or math.floor(limit * 0.9)
	if total >= threshold then
		problems[#problems + 1] = type_name .. ": " .. total .. " of " .. limit .. ", the check fails from " .. threshold
	end
end

-- Every visible route end with zero pull leaves platforms without a stopping point.
local routes = data.raw["space-connection"] or {}
local planets = data.raw.planet or {}
local locations = data.raw["space-location"] or {}
local checked_routes = 0
local reported_locations = {}
for connection_name, connection in pairs(routes) do
	if not connection.hidden then
		checked_routes = checked_routes + 1
		for _, endpoint in ipairs({connection.from, connection.to}) do
			local location = planets[endpoint] or locations[endpoint]
			if location and not location.hidden and (location.gravity_pull or 0) == 0
				and not reported_locations[endpoint] then
				problems[#problems + 1] = "space location " .. endpoint .. " ends route " .. connection_name .. " with gravity_pull 0"
				reported_locations[endpoint] = true
			end
		end
	end
end

log("razi-load-check: " .. table.concat(counts, ", ") .. ", labs " .. count(data.raw.lab) .. ", routes " .. checked_routes)

local invariants = require("invariants")
local exceptions = require("exceptions")
local check_problems, unused_exceptions, warnings = invariants.check(data.raw, exceptions, mods)
for _, problem in ipairs(check_problems) do
	problems[#problems + 1] = problem
end

local reachability = require("reachability")
local script_researched = invariants.active_script_researched(exceptions, mods)
local script_sources, unused_script_sources = reachability.active_script_sources(data.raw, exceptions.script_sources)
local computed = reachability.compute(data.raw, script_researched, script_sources)
local reachability_used = {}
local optional_worlds = require("__razi-protocol__/prototypes/world/systems/optional_worlds")
local ends = { "razi-intergalactic-transceiver-signal", "razi-convergence-ignition" }
if optional_worlds.final_technology then
	ends[#ends + 1] = optional_worlds.final_technology
else
	warnings[#warnings + 1] = "optional_worlds.final_technology is not set"
end
for _, warning in ipairs(reachability.check(data.raw, computed, ends, exceptions.reachability, reachability_used)) do
	warnings[#warnings + 1] = warning
end
for name in pairs(exceptions.reachability or {}) do
	if not reachability_used[name] then unused_exceptions[#unused_exceptions + 1] = "reachability." .. name end
end

local asteroid_levels = require("__razi-protocol__/lib/difficulty/asteroids")
local asteroid_gate = require("__razi-protocol__/prototypes/world/asteroids/huge_asteroid_gate")
local difficulty = require("__razi-protocol__/lib/difficulty/presets")
local exchange_rules = {}
for _, rule in ipairs(require("__razi-protocol__/prototypes/industry/exchanges/exchange_rules")) do
	exchange_rules[#exchange_rules + 1] = rule
end
for _, module_name in ipairs({
	"__razi-protocol__/prototypes/industry/exchanges/modded_planet_exchanges",
	"__razi-protocol__/prototypes/industry/exchanges/first_frontier_industry",
}) do
	for _, rule in ipairs(require(module_name).rules) do exchange_rules[#exchange_rules + 1] = rule end
end
for _, group in pairs(require("__razi-protocol__/prototypes/industry/components/network_premium")) do
	for _, rule in ipairs(group) do exchange_rules[#exchange_rules + 1] = rule end
end

local previous_script, previous_prototypes = script, prototypes
script = { active_mods = mods }
prototypes = { technology = data.raw.technology }
local journal_data = require("__razi-protocol__/scripts/journal/data")
script, prototypes = previous_script, previous_prototypes

local used_new = { asteroid_levels = {}, exchanges = {}, self_consumption = {}, journal_order = {} }
invariants.asteroid_levels(data.raw, asteroid_levels, asteroid_gate,
	difficulty.effective("razi-asteroid-difficulty-scale", "balanced"), exceptions.asteroid_levels,
	warnings, used_new.asteroid_levels)
invariants.exchanges(data.raw, exchange_rules, exceptions.exchanges, warnings, used_new.exchanges)
invariants.self_consumption(data.raw, exceptions.self_consumption, warnings, used_new.self_consumption)
invariants.journal_order(data.raw, computed, journal_data.quests, journal_data.chapters,
	exceptions.journal_order, warnings, used_new.journal_order)
for _, group in ipairs({ "asteroid_levels", "exchanges", "self_consumption", "journal_order" }) do
	for name in pairs(exceptions[group] or {}) do
		if not used_new[group][name] then unused_exceptions[#unused_exceptions + 1] = group .. "." .. name end
	end
end
for _, name in ipairs(unused_script_sources) do unused_exceptions[#unused_exceptions + 1] = "script_sources." .. name end
table.sort(unused_exceptions)
for _, warning in ipairs(warnings) do
	log("razi-load-check: notice " .. warning)
end
if #unused_exceptions > 0 then
	log("razi-load-check: unused exceptions " .. table.concat(unused_exceptions, ", "))
end

if mods["Smart_Inserters"] then
	local startup = settings and settings.startup or {}
	local function check_setting(name, expected)
		local setting = startup[name]
		if not setting or setting.value ~= expected then
			problems[#problems + 1] = "Smart_Inserters setting " .. name .. " must be " .. tostring(expected)
		end
	end

	check_setting("si-range-adder", "inserter")
	for _, name in ipairs({
		"si-disable-inserters-consumption",
		"si-disable-long-inserters",
		"si-range-technologies",
		"si-diagonal-technologies",
		"si-offset-technologies",
	}) do
		check_setting(name, false)
	end
	check_setting("si-inserters-chase-belt-items", true)

	for name, expected in pairs({
		inserter = 0.035,
		["fast-inserter"] = 0.1,
		["long-handed-inserter"] = 0.05,
	}) do
		local inserter = data.raw.inserter and data.raw.inserter[name]
		if not inserter then
			problems[#problems + 1] = "Smart_Inserters is missing inserter " .. name
		elseif type(inserter.extension_speed) ~= "number" or math.abs(inserter.extension_speed - expected) > 1e-9 then
			problems[#problems + 1] = "Smart_Inserters changed " .. name .. " extension_speed"
		end
	end

	local long_handed = data.raw.inserter and data.raw.inserter["long-handed-inserter"]
	if not long_handed or long_handed.fast_replaceable_group ~= "long-handed-inserter" then
		problems[#problems + 1] = "Smart_Inserters changed long-handed-inserter fast_replaceable_group"
	end
	if not long_handed or long_handed.next_upgrade ~= "kr-superior-long-inserter" then
		problems[#problems + 1] = "Smart_Inserters changed long-handed-inserter next_upgrade"
	end
	for name, inserter in pairs(data.raw.inserter or {}) do
		if type(inserter.fast_replaceable_group) == "string"
			and string.find(inserter.fast_replaceable_group, "razi-long-handed-inserter", 1, true) then
			problems[#problems + 1] = "Smart_Inserters left the group marker on " .. name
		end
	end
end

if #problems > 0 then
	error("razi-load-check: " .. table.concat(problems, "; "))
end
