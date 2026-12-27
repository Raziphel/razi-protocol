package.path = "./?.lua;./?/init.lua;" .. package.path

local native_require = require
local calls = {}
local promethium_ran = false
local target = "prototypes.technology.gates.promethium_prerequisites"

local function check(condition, message)
	if not condition then error(message, 2) end
end

local function stub_for(module_name)
	return setmetatable({}, {__index = function(_, method)
		return function(...)
			local arguments = {...}
			calls[#calls + 1] = {module = module_name, method = method, arguments = arguments}
			if module_name == target and method == "data_final_fixes" then promethium_ran = true end
		end
	end})
end

rawset(_G, "data", {raw = {["space-connection"] = {}}})
rawset(_G, "mods", {})
rawset(_G, "require", function(module_name)
	if module_name == "data-final-fixes" then return native_require(module_name) end
	return stub_for(module_name)
end)
require("data-final-fixes")
rawset(_G, "require", native_require)

local function find_call(module_name, method, argument)
	for index, call in ipairs(calls) do
		if call.module == module_name and call.method == method
			and (argument == nil or call.arguments[1] == argument) then
			return index
		end
	end
end

local guard = "prototypes.compatibility.common.outer_science_arrival_guard"
local promethium = find_call(target, "data_final_fixes")
local cycle_check = find_call("prototypes.fixes.PlanetAthos.athos_cycle_guard", "repair", "after-all-razi-technology")
local last_guard
for index, call in ipairs(calls) do
	if call.module == guard and call.method == "data_final_fixes" then
		last_guard = index
	end
end

check(promethium_ran, "data-final-fixes must run the Promethium prerequisite pass")
check(last_guard and promethium, "The arrival guards and Promethium pass must both run")
check(last_guard and last_guard < promethium, "Promethium prerequisites must run after the repeated arrival guards")
check(cycle_check and promethium < cycle_check, "Promethium prerequisites must run before the final cycle check")

print("test_data_final_fixes_promethium: ok")
