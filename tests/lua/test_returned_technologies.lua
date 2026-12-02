---@diagnostic disable: missing-fields, lowercase-global, inject-field, param-type-mismatch, need-check-nil, assign-type-mismatch, undefined-field
-- uranium-mining, which BZ takes out of the game, counts as researched again when uranium-processing is.
package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(condition, message)
	if not condition then
		error(message, 2)
	end
end

local returned = require("scripts.migration.returned_technologies")

local prints, logs = {}, {}
rawset(_G, "log", function(line) logs[#logs + 1] = line end)

local function run(technologies)
	prints, logs = {}, {}
	rawset(_G, "game", {forces = {player = {
		name = "player",
		technologies = technologies,
		print = function(message) prints[#prints + 1] = message end,
	}}})
	returned.on_configuration_changed()
end

local function technologies(mining, processing)
	return {
		["uranium-mining"] = {researched = mining, localised_name = {"technology-name.uranium-mining"}},
		["uranium-processing"] = {researched = processing, prerequisites = {["uranium-mining"] = {}}},
	}
end

local list = technologies(false, true)
run(list)
check(list["uranium-mining"].researched, "uranium-mining comes back with uranium-processing")
check(#logs == 1 and #prints == 1 and prints[1][1] == "razi-removed-mods.researched-again"
	and prints[1][2][1] == "technology-name.uranium-mining", "the player is told once")
run(list)
check(#logs == 0 and #prints == 0, "a second configuration change says nothing")

list = technologies(false, false)
run(list)
check(not list["uranium-mining"].researched and #prints == 0, "no research is given without proof")

list = technologies(false, true)
list["uranium-processing"].prerequisites = {}
run(list)
check(not list["uranium-mining"].researched, "a later technology that does not need it proves nothing")

-- With BZ the technology does not exist.
list = technologies(false, true)
list["uranium-mining"] = nil
run(list)
check(#logs == 0 and #prints == 0, "with BZ nothing happens")

for _, language in ipairs({"en", "ru"}) do
	local file = assert(io.open("locale/" .. language .. "/removed_mods.cfg", "r"))
	local source = file:read("*a")
	file:close()
	check(source:find("researched-again=", 1, true) ~= nil, language .. " locale has the message")
end

print("test_returned_technologies: ok")
