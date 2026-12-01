package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(ok, message)
	if not ok then
		error(message, 2)
	end
end

local function make_world(options)
	options = options or {}
	local turbine
	if not options.no_turbine then
		turbine = {
			max_power_output = options.turbine_power or "400MW",
			scale_fluid_usage = options.turbine_scale_fluid_usage,
		}
	end
	local pylon = {
		energy_source = {
			output_flow_limit = options.pylon_output_flow or "100GW",
		},
	}
	local logs = {}
	local generators = {}
	if turbine then
		generators["ei-big-turbine"] = turbine
	end
	rawset(_G, "data", {
		raw = {
			generator = generators,
			["electric-energy-interface"] = {
				["ei-energy-extractor-pylon"] = pylon,
			},
		},
	})
	rawset(_G, "mods", options.no_mod and {} or { ["exotic-space-industries-razi"] = "1.0.2" })
	rawset(_G, "log", function(message)
		logs[#logs + 1] = message
	end)
	package.loaded["prototypes.compatibility.exotic-space-industries-razi.power_caps"] = nil
	return { turbine = turbine, pylon = pylon, logs = logs }
end

local power_caps = require("prototypes.compatibility.exotic-space-industries-razi.power_caps")

-- Measured values receive their chapter caps, including the nested pylon output flow field.
local world = make_world()
power_caps.data_final_fixes()
check(world.turbine ~= nil and world.turbine.max_power_output == "200MW", "big turbine output is capped at 200MW")
check(world.turbine ~= nil and world.turbine.scale_fluid_usage == true,
	"big turbine scales fluid use to its capped output")
check(world.pylon.energy_source.output_flow_limit == "3GW", "pylon output flow is capped at 3GW")
check(world.logs[1] == "razi-protocol: esi: set ei-big-turbine max_power_output to 200MW",
	"setting the turbine cap is logged")
check(world.logs[2] == "razi-protocol: esi: set ei-energy-extractor-pylon energy_source.output_flow_limit to 3GW",
	"setting the pylon cap is logged")
check(world.logs[3] == "razi-protocol: esi: set ei-big-turbine scale_fluid_usage to true",
	"enabling scaled fluid use is logged")

-- Values changed by another mod are kept and reported.
world = make_world({ turbine_power = "410MW", turbine_scale_fluid_usage = false, pylon_output_flow = "4GW" })
power_caps.data_final_fixes()
check(world.turbine ~= nil and world.turbine.max_power_output == "410MW",
	"a different turbine output is left unchanged")
check(world.turbine ~= nil and world.turbine.scale_fluid_usage == false,
	"fluid scaling is left unchanged when the turbine cap is not applied")
check(world.pylon.energy_source.output_flow_limit == "4GW", "a different pylon output flow is left unchanged")
check(world.logs[1] == "razi-protocol: esi: ei-big-turbine max_power_output is 410MW, expected 400MW, left as is",
	"a conflicting turbine output is logged")
check(world.logs[2] == "razi-protocol: esi: ei-energy-extractor-pylon energy_source.output_flow_limit is 4GW, expected 100GW, left as is",
	"a conflicting pylon output flow is logged")

-- The compatibility pass is inert without ESI.
world = make_world({ no_mod = true })
power_caps.data_final_fixes()
check(world.turbine ~= nil and world.turbine.max_power_output == "400MW",
	"without ESI the turbine output stays unchanged")
check(world.pylon.energy_source.output_flow_limit == "100GW", "without ESI the pylon output stays unchanged")
check(#world.logs == 0, "without ESI the pass emits no logs")

-- A missing turbine does not prevent other compatibility caps from being applied.
world = make_world({ no_turbine = true })
power_caps.data_final_fixes()
check(world.turbine == nil, "the test world has no big turbine")
check(world.pylon.energy_source.output_flow_limit == "3GW", "the pylon output flow is capped without a turbine")
check(#world.logs == 1, "the missing turbine emits no log")

print("test_esi_power_caps: ok")
