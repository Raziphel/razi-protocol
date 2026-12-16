---@diagnostic disable: missing-fields
-- Big-Monsters clones use their own locale keys only while they still carry mferrari_lib's base-name value.
package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(condition, message)
	if not condition then
		error(message, 2)
	end
end

local logs = {}
rawset(_G, "log", function(line)
	logs[#logs + 1] = line
end)

local base_name = {"entity-name.big-demolisher"}
local other_name = {"entity-name.some-other-name"}
rawset(_G, "data", {raw = {
	["segmented-unit"] = {
		["mf_big-demolisher"] = {localised_name = {base_name[1]}},
		["mf_medium-demolisher"] = {localised_name = other_name},
	},
}})

local fix = require("prototypes.fixes.Big-Monsters.clone_names")
fix.data_final_fixes()

local renamed = data.raw["segmented-unit"]["mf_big-demolisher"].localised_name --[[@as table]]
check(renamed[1] == "entity-name.mf_big-demolisher",
	"A clone with the base name did not receive its own locale key")
check(data.raw["segmented-unit"]["mf_medium-demolisher"].localised_name == other_name,
	"A clone with a name from another source was changed")
check(#logs == 1 and logs[1]:find("^razi%-protocol: "), "Expected a log for the one changed clone")

fix.data_final_fixes()
check(#logs == 1, "A second pass logged or changed the clone again")

rawset(_G, "data", {raw = {}})
logs = {}
fix.data_final_fixes()
check(#logs == 0, "An absent clone was logged")

print("test_big_monsters_clone_names: ok")
