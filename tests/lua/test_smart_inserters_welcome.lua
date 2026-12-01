---@diagnostic disable: lowercase-global, missing-fields
-- Checks that razi keeps its Smart Inserters text and does not print it itself.
-- Run from the mod root with the library bootstrap: tests/run.sh
package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(ok, message)
	if not ok then
		error(message, 2)
	end
end

-- Player creation no longer prints the Smart Inserters welcome.
local file = assert(io.open("scripts/events/players.lua", "r"))
local source = file:read("*a")
file:close()
check(not source:find("smart_inserters", 1, true), "player creation does not print the welcome")

-- Both languages keep the text that Smart Inserters prints after its intro.
for _, language in ipairs({ "en", "ru" }) do
	file = assert(io.open("locale/" .. language .. "/compat.cfg", "r"))
	source = file:read("*a")
	file:close()
	check(source:find("[smart-inserters]\nwelcome=", 1, true), language .. " has the welcome")
end

print("test_smart_inserters_welcome: ok")
