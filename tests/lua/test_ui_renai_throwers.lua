---@diagnostic disable: missing-fields, need-check-nil, inject-field
-- The Renai subgroups move from Logistics and Combat to the razi-renai tab; a subgroup another mod moved stays.
-- Run from the mod root with the library bootstrap: tests/run.sh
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

local ui = require("prototypes.ui.renai_throwers")

local function make_raw()
	local raw = {
		["item-group"] = { logistics = { name = "logistics" }, combat = { name = "combat" } },
		["item-subgroup"] = {
			throwers = { name = "throwers", group = "logistics", order = "ca" },
			RT = { name = "RT", group = "logistics", order = "cb" },
			RTCannonStuff = { name = "RTCannonStuff", group = "logistics", order = "cc" },
			-- another mod moved it already
			RTTrainStuff = { name = "RTTrainStuff", group = "railway", order = "cd" },
			RTZiplineStuff = { name = "RTZiplineStuff", group = "combat", order = "b-a" },
			belt = { name = "belt", group = "logistics", order = "b" },
		},
	}
	local data = { raw = raw }
	function data.extend(_, prototypes)
		for _, prototype in ipairs(prototypes) do
			raw[prototype.type] = raw[prototype.type] or {}
			raw[prototype.type][prototype.name] = prototype
		end
	end
	return data
end

check(ui.kept["inserter"] and ui.kept["stack-inserter"] and not ui.kept["kr-superior-inserter"],
	"The throwers of the base inserters stay, the others do not")

local data = make_raw()
rawset(_G, "data", data)
rawset(_G, "mods", {})
ui.data_final_fixes()
check(data.raw["item-group"]["razi-renai"] == nil and #logs == 0, "Without RenaiTransportation nothing changes")

rawset(_G, "mods", { RenaiTransportation = "2.3.5" })
ui.data_final_fixes()
local group = data.raw["item-group"]["razi-renai"]
check(group and group.icon:find("__RenaiTransportation__", 1, true) == 1, "The tab exists with a Renai icon")
local subgroups = data.raw["item-subgroup"]
for _, name in ipairs({ "throwers", "RT", "RTCannonStuff", "RTZiplineStuff" }) do
	check(subgroups[name].group == "razi-renai", name .. " moves to the tab")
end
check(subgroups.throwers.order < subgroups.RT.order and subgroups.RTCannonStuff.order < subgroups.RTZiplineStuff.order,
	"Throwers come first, ziplines last")
check(subgroups.RTTrainStuff.group == "railway", "A subgroup another mod moved stays there")
check(subgroups.belt.group == "logistics", "Other subgroups stay")
check(#logs == 4, "Every move is logged")

local before = #logs
ui.data_final_fixes()
check(#logs == before, "A second run changes nothing")

print("renai_throwers: ok")
