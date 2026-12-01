package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(ok, message)
	if not ok then
		error(message, 2)
	end
end

local age_packs = {
	"ei-dark-age-tech", "ei-steam-age-tech", "ei-electricity-age-tech", "ei-computer-age-tech",
	"ei-advanced-computer-age-tech", "ei-alien-computer-age-tech", "ei-quantum-age-tech",
	"ei-fusion-quantum-age-tech", "ei-imersite-quantum-age-tech", "ei-matter-quantum-age-tech",
	"ei-exotic-age-tech", "ei-black-hole-exotic-age-tech",
}

local function copy(values)
	local result = {}
	for index, value in ipairs(values) do result[index] = value end
	return result
end

local function make_world(options)
	options = options or {}
	local tools, items = {}, {}
	for _, name in ipairs(age_packs) do
		if name ~= "ei-steam-age-tech" then items[name] = {} end
	end
	local labs = {
		lab = { inputs = { "automation-science-pack", "ei-black-hole-exotic-age-tech" } },
		biolab = { inputs = { "automation-science-pack", "ei-dark-age-tech", "ei-quantum-age-tech", "foreign-pack" } },
		["kr-advanced-lab"] = { inputs = { "automation-science-pack" } },
		["thermodynamics-lab"] = { inputs = { "automation-science-pack" } },
		["pressure-lab"] = { inputs = { "automation-science-pack" } },
		["kr-singularity-lab"] = { inputs = { "automation-science-pack" } },
		["omega-lab"] = { inputs = { "automation-science-pack" } },
		["ei-big-lab"] = {
			inputs = { "automation-science-pack", "ei-dark-age-tech", "ei-quantum-age-tech", "foreign-pack" },
		},
		["ei-dark-age-lab"] = { inputs = { "ei-dark-age-tech" } },
		["ei-dummy-lab"] = { inputs = { "ei-dark-age-tech", "foreign-pack" } },
		["modded-lab"] = { inputs = { "foreign-pack" } },
	}
	if options.no_thermodynamics_lab then labs["thermodynamics-lab"] = nil end
	if options.no_biolab then labs.biolab = nil end
	local logs = {}
	rawset(_G, "data", { raw = { tool = tools, item = items, lab = labs } })
	rawset(_G, "mods", options.no_mod and {} or { ["exotic-space-industries-razi"] = "3.2.1" })
	rawset(_G, "log", function(message) logs[#logs + 1] = message end)
	return { tools = tools, items = items, labs = labs, logs = logs }
end

local function has_input(lab, name)
	for _, input in ipairs(lab and lab.inputs or {}) do
		if input == name then return true end
	end
	return false
end

local function occurrences(lab, name)
	local count = 0
	for _, input in ipairs(lab and lab.inputs or {}) do
		if input == name then count = count + 1 end
	end
	return count
end

local lab_inputs = require("prototypes.compatibility.exotic-space-industries-razi.lab_inputs")
local world = make_world()
local labs = world.labs
local dark_lab_before = copy(labs["ei-dark-age-lab"].inputs)
local dummy_lab_before = copy(labs["ei-dummy-lab"].inputs)
local modded_lab_before = copy(labs["modded-lab"].inputs)
lab_inputs.data_final_fixes()

check(has_input(labs.lab, "ei-dark-age-tech"), "the base lab accepts the first age pack")
check(not has_input(labs.lab, "ei-steam-age-tech"), "a missing age pack is not added to native labs")
check(has_input(labs["omega-lab"], "ei-dark-age-tech"), "the highest lab accepts the first age pack")
for _, name in ipairs({ "pressure-lab", "kr-singularity-lab", "omega-lab" }) do
	check(has_input(labs[name], "ei-quantum-age-tech"), name .. " accepts the quantum age pack")
end
check(not has_input(labs["thermodynamics-lab"], "ei-quantum-age-tech"),
	"the thermodynamics lab does not accept quantum science")
check(not has_input(labs["kr-advanced-lab"], "ei-advanced-computer-age-tech"),
	"the advanced lab stays tier 2 when thermodynamics lab is installed")
check(has_input(labs["ei-big-lab"], "ei-dark-age-tech"), "the big lab accepts rank-1 age packs")
check(has_input(labs["ei-big-lab"], "ei-computer-age-tech"), "the big lab accepts rank-4 age packs")
check(not has_input(labs["ei-big-lab"], "ei-steam-age-tech"), "a missing age pack is not added to the big lab")
check(not has_input(labs["ei-big-lab"], "ei-advanced-computer-age-tech"), "the big lab excludes rank-5 packs")
check(not has_input(labs["ei-big-lab"], "ei-quantum-age-tech"), "the big lab excludes quantum science")
check(has_input(labs["ei-big-lab"], "foreign-pack"), "the big lab preserves non-ESI inputs")
check(not has_input(labs["ei-big-lab"], "ei-black-hole-exotic-age-tech"),
	"the big lab removes the higher ESI input copied from the base lab")
check(table.concat(labs["ei-big-lab"].inputs, ",")
	== "automation-science-pack,foreign-pack,ei-dark-age-tech,ei-electricity-age-tech,ei-computer-age-tech",
	"the big lab copies the biolab inputs and appends existing ranks 1-4 once")
check(table.concat(labs["ei-dark-age-lab"].inputs, ",") == table.concat(dark_lab_before, ","),
	"the ESI dark-age lab stays unchanged")
check(table.concat(labs["ei-dummy-lab"].inputs, ",") == table.concat(dummy_lab_before, ","),
	"the ESI dummy lab stays unchanged")
check(table.concat(labs["modded-lab"].inputs, ",") == table.concat(modded_lab_before, ","),
	"labs outside Razi's native list stay unchanged")

lab_inputs.data_final_fixes()
check(occurrences(labs["omega-lab"], "ei-quantum-age-tech") == 1, "a second pass does not duplicate lab inputs")

local fallback = make_world({ no_thermodynamics_lab = true })
lab_inputs.data_final_fixes()
check(has_input(fallback.labs["kr-advanced-lab"], "ei-advanced-computer-age-tech"),
	"the advanced lab takes tier 3 when thermodynamics lab is absent")

local no_biolab = make_world({ no_biolab = true })
lab_inputs.data_final_fixes()
check(has_input(no_biolab.labs["ei-big-lab"], "ei-black-hole-exotic-age-tech") == false,
	"the big lab removes high age packs when it falls back to lab inputs")
check(has_input(no_biolab.labs["ei-big-lab"], "automation-science-pack"), "the big lab falls back to base lab inputs")

local vanilla = make_world({ no_mod = true })
local vanilla_big_inputs = copy(vanilla.labs["ei-big-lab"].inputs)
lab_inputs.data_final_fixes()
check(table.concat(vanilla.labs["ei-big-lab"].inputs, ",") == table.concat(vanilla_big_inputs, ","),
	"no ESI mod leaves lab inputs unchanged")

print("test_esi_lab_inputs: ok")
