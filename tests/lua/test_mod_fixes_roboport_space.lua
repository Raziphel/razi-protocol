---@diagnostic disable: missing-fields
-- Placeable roboports without a pressure or gravity limit follow the vanilla pressure minimum.
package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(condition, message)
	if not condition then
		error(message, 2)
	end
end

local logs = {}
rawset(_G, "log", function(message)
	logs[#logs + 1] = message
end)

local function roboport(minable, placeable_by, surface_conditions)
	return {
		minable = minable and {},
		placeable_by = placeable_by and { { item = "test-roboport", count = 1 } },
		surface_conditions = surface_conditions,
	}
end

local function install(roboports)
	logs = {}
	rawset(_G, "data", { raw = { roboport = roboports } })
	rawset(_G, "mods", {})
	return roboports
end

local function pressure_condition(conditions)
	for _, condition in pairs(conditions or {}) do
		if condition.property == "pressure" then
			return condition
		end
	end
	return nil
end

local function logged(name)
	local count = 0
	for _, message in ipairs(logs) do
		if message:find("razi-protocol: " .. name .. " requires pressure of at least 5", 1, true) then
			count = count + 1
		end
	end
	return count
end

local fix = require("prototypes.fixes.common.roboport_space")
local ports = install({
	roboport = roboport(true, false, { { property = "pressure", min = 5, max = 50000 } }),
	fi_robo_port = roboport(true, false, { { property = "pressure", max = 50000 } }),
	fi_robo_charger = roboport(true, false),
	["bioluminescent-fi_robo_port"] = roboport(true, false,
		{ { property = "pressure", min = 7, max = 50000 } }),
	["harene-infused-fi_robo_charger"] = roboport(true, false,
		{ { property = "pressure", min = 0, max = 50000 } }),
	placeable_only = roboport(false, true, {
		{ property = "pressure", min = 0, max = 50000 },
		{ property = "planetaris-dust-concentration", min = 50, max = 100 },
	}),
	gravity_below_one = roboport(true, false, { { property = "gravity", min = 0.9 } }),
	pressure_restricted = roboport(true, false, { { property = "pressure", min = 1, max = 50000 } }),
	gravity_restricted = roboport(true, false, { { property = "gravity", min = 1 } }),
	fi_robo_x = roboport(true, false, { { property = "pressure", min = 10 } }),
	not_placeable = roboport(false, false, { { property = "pressure", max = 50000 } }),
	["aai-signal-sender"] = roboport(true, false, { { property = "pressure", max = 50000 } }),
	["aai-signal-sender-logistic-mode"] = roboport(false, true, { { property = "pressure", max = 50000 } }),
	["aai-signal-receiver-construction-mode"] = roboport(true, false, { { property = "pressure", max = 50000 } }),
	["bioluminescent-aai-signal-sender-construction-mode"] = roboport(true, false,
		{ { property = "pressure", max = 50000 } }),
	["bioluminescent-aai-signal-receiver-logistic-mode"] = roboport(false, true,
		{ { property = "pressure", max = 50000 } }),
})

fix.data_final_fixes()

local fi_pressure = pressure_condition(ports.fi_robo_port.surface_conditions)
check(fi_pressure and fi_pressure.min == 5 and fi_pressure.max == 50000,
	"fi_robo_port gets the vanilla minimum and keeps its maximum")
local charger_pressure = pressure_condition(ports.fi_robo_charger.surface_conditions)
check(charger_pressure and charger_pressure.min == 5, "fi_robo_charger gets a pressure condition")
local harene_pressure = pressure_condition(ports["harene-infused-fi_robo_charger"].surface_conditions)
check(harene_pressure and harene_pressure.min == 5 and harene_pressure.max == 50000,
	"a copied 248k roboport with no positive minimum gets the vanilla minimum")
local placeable_pressure = pressure_condition(ports.placeable_only.surface_conditions)
check(placeable_pressure and placeable_pressure.min == 5 and placeable_pressure.max == 50000,
	"placeable_by alone is enough and its pressure maximum stays")
check(ports.placeable_only.surface_conditions[2].property == "planetaris-dust-concentration",
	"other surface conditions stay in place")
local gravity_pressure = pressure_condition(ports.gravity_below_one.surface_conditions)
check(gravity_pressure and gravity_pressure.min == 5, "gravity below one does not keep a port off space platforms")

for _, name in ipairs({
	"roboport", "bioluminescent-fi_robo_port", "pressure_restricted", "gravity_restricted", "fi_robo_x",
	"not_placeable", "aai-signal-sender", "aai-signal-sender-logistic-mode", "aai-signal-receiver-construction-mode",
	"bioluminescent-aai-signal-sender-construction-mode", "bioluminescent-aai-signal-receiver-logistic-mode",
}) do
	local condition = pressure_condition(ports[name].surface_conditions)
	if name:find("aai-signal-", 1, true) or name:find("bioluminescent-aai-signal-", 1, true) then
		check(condition and condition.min == nil and condition.max == 50000, name .. " stays unchanged")
	end
	if name == "roboport" then
		check(condition and condition.min == 5, "vanilla roboport stays unchanged")
	elseif name == "bioluminescent-fi_robo_port" then
		check(condition and condition.min == 7, "a copied roboport with positive pressure stays unchanged")
	elseif name == "pressure_restricted" then
		check(condition and condition.min == 1, "any positive pressure minimum already excludes space platforms")
	elseif name == "gravity_restricted" then
		check(not condition and ports[name].surface_conditions[1].min == 1, "gravity minimum one stays unchanged")
	elseif name == "fi_robo_x" then
		check(condition and condition.min == 10, "an existing stronger pressure minimum stays unchanged")
	elseif name == "not_placeable" then
		check(condition and condition.min == nil, "a non-placeable prototype stays unchanged")
	end
end

check(#logs == 5, "only the five placeable roboports without a space restriction are logged")
for _, name in ipairs({ "fi_robo_port", "fi_robo_charger", "harene-infused-fi_robo_charger", "placeable_only", "gravity_below_one" }) do
	check(logged(name) == 1, name .. " has one change log")
end
fix.data_final_fixes()
check(#logs == 5, "the repeated pass makes no further changes")

ports = install({ orphan = roboport(true, false) })
fix.data_final_fixes()
check(ports.orphan.surface_conditions == nil and #logs == 0,
	"without the vanilla pressure condition, roboports stay unchanged")
install(nil)
fix.data_final_fixes()
check(#logs == 0, "without roboport prototypes, nothing is logged")

print("test_mod_fixes_roboport_space: ok")
