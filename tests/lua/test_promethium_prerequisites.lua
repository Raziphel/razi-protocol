package.path = "./?.lua;./?/init.lua;" .. package.path
local Graph = require("__razi_lib__/lib/technology_graph")

local function check(value, message)
	if not value then error(message, 2) end
end

local function has(technology, name)
	for _, prerequisite in ipairs(technology.prerequisites or {}) do
		if prerequisite == name then return true end
	end
	return false
end

local function has_log(logs, expected)
	for _, message in ipairs(logs) do
		if message == expected then return true end
	end
	return false
end

local function price(name)
	return {unit = {count = 100, ingredients = {{name, 1}}}}
end

local function build(options)
	options = options or {}
	local technologies = {
		["galvanization-science-pack"] = {prerequisites = {}},
		["promethium-science-pack"] = {prerequisites = {"stellar-discovery-solar-system-edge"}},
		["foliax-promethium-five"] = {prerequisites = {}},
		["kr-quantum-computer"] = {prerequisites = {}},
		["quantum-processor"] = {prerequisites = {"electromagnetic-science-pack"}},
		["electromagnetic-science-pack"] = {prerequisites = {}},
		["kr-antimatter-reactor"] = {prerequisites = {}, unit = {ingredients = {
			{"galvanization-science-pack", 1}, {"automation-science-pack", 1}
		}}},
		["kr-antimatter-ammo"] = {prerequisites = {"kr-antimatter-reactor"}, unit = {ingredients = {
			{name = "galvanization-science-pack", amount = 1}, {name = "military-science-pack", amount = 1}
		}}},
		["kr-antimatter-reactor-equipment"] = {prerequisites = {"kr-antimatter-reactor"}, unit = {ingredients = {
			{"galvanization-science-pack", 1}
		}}},
		["fresh-promethium-tech"] = price("promethium-science-pack"),
		["partial-promethium-tech"] = {prerequisites = {"foliax-promethium-five"},
			unit = {ingredients = {{"promethium-science-pack", 1}}}},
		["both-promethium-sources-tech"] = {prerequisites = {"source-chain-leaf"},
			unit = {ingredients = {{"promethium-science-pack", 1}}}},
		["source-chain-leaf"] = {prerequisites = {"foliax-promethium-five", "kr-quantum-computer"}},
		["via-promethium-pack"] = {prerequisites = {"promethium-science-pack"}, unit = {
			ingredients = {{"promethium-science-pack", 1}}
		}},
		["aai-promethium-loader"] = {prerequisites = {"bm-activated-ai-control-unit"},
			unit = {ingredients = {{"promethium-science-pack", 1}}}},
		["bm-activated-ai-control-unit"] = {prerequisites = {"quantum-processor"},
			unit = {ingredients = {{"promethium-science-pack", 1}}}},
		["foliax-matter"] = {prerequisites = {"foliax-promethium-five"},
			research_trigger = {type = "craft-item", item = "promethium-science-pack", count = 1000}},
		["trigger-promethium-tech"] = {prerequisites = {},
			research_trigger = {type = "craft-item", item = {name = "promethium-science-pack"}, count = 1}},
		["other-trigger-tech"] = {prerequisites = {},
			research_trigger = {type = "craft-item", item = "automation-science-pack", count = 1}},
		["entity-trigger-tech"] = {prerequisites = {},
			research_trigger = {type = "build-entity", entity = "assembling-machine-1"}},
		["orbit-trigger-tech"] = {prerequisites = {},
			research_trigger = {type = "send-item-to-orbit", item = "promethium-science-pack"}},
		["hidden-promethium-tech"] = {hidden = true, prerequisites = {}, unit = {
			ingredients = {{"promethium-science-pack", 1}}
		}},
		["disabled-promethium-tech"] = {enabled = false, prerequisites = {}, unit = {
			ingredients = {{"promethium-science-pack", 1}}
		}},
		["cycle-promethium-tech"] = {prerequisites = {}, unit = {ingredients = {
			{name = "promethium-science-pack", amount = 1}
		}}},
		["promethium-cycle-source"] = {prerequisites = {"cycle-promethium-tech"}}
	}
	if options.cycle then
		technologies["foliax-promethium-five"].prerequisites = {"cycle-promethium-tech"}
	end
	if options.missing_foliax then technologies["foliax-promethium-five"] = nil end
	if options.hidden_quantum then technologies["kr-quantum-computer"].hidden = true end
	if options.galvanization_cycle then technologies["galvanization-science-pack"].prerequisites = {"kr-antimatter-reactor"} end
	if options.no_galvanization then technologies["galvanization-science-pack"] = nil end
	if options.no_reactor_galvanization then table.remove(technologies["kr-antimatter-reactor"].unit.ingredients, 1) end
	local logs = {}
	rawset(_G, "data", {raw = {technology = technologies}})
	rawset(_G, "log", function(message) logs[#logs + 1] = message end)
	package.loaded["prototypes.technology.gates.promethium_prerequisites"] = nil
	return technologies, logs, require("prototypes.technology.gates.promethium_prerequisites")
end

local technologies, logs, fix = build()
fix.data_final_fixes()
local reactor = technologies["kr-antimatter-reactor"]
local ammo = technologies["kr-antimatter-ammo"]
check(has(reactor, "galvanization-science-pack"), "The reactor waits for galvanization")
check(not has(ammo, "galvanization-science-pack")
	and not has(technologies["kr-antimatter-reactor-equipment"], "galvanization-science-pack"),
	"Antimatter ammo and equipment inherit galvanization through the reactor")
check(has(technologies["fresh-promethium-tech"], "foliax-promethium-five")
	and has(technologies["fresh-promethium-tech"], "kr-quantum-computer"),
	"A technology with no Promethium path gets both production prerequisites (" .. table.concat(
		technologies["fresh-promethium-tech"].prerequisites or {}, ", ") .. ")")
check(has(technologies["partial-promethium-tech"], "foliax-promethium-five")
	and has(technologies["partial-promethium-tech"], "kr-quantum-computer")
	and #technologies["partial-promethium-tech"].prerequisites == 2,
	"A technology missing one production prerequisite gets only the missing path")
check(has(technologies["via-promethium-pack"], "promethium-science-pack")
	and #technologies["via-promethium-pack"].prerequisites == 1,
	"A technology already gated by Promethium keeps its existing path")
check(#technologies["both-promethium-sources-tech"].prerequisites == 1
	and technologies["both-promethium-sources-tech"].prerequisites[1] == "source-chain-leaf",
	"A technology whose ancestors already contain both production sources is unchanged")
check(has(technologies["bm-activated-ai-control-unit"], "foliax-promethium-five")
	and has(technologies["bm-activated-ai-control-unit"], "kr-quantum-computer")
	and #technologies["bm-activated-ai-control-unit"].prerequisites == 3
	and has(technologies["bm-activated-ai-control-unit"], "quantum-processor")
	and #technologies["quantum-processor"].prerequisites == 1
	and #technologies["aai-promethium-loader"].prerequisites == 1
	and technologies["aai-promethium-loader"].prerequisites[1] == "bm-activated-ai-control-unit",
	"The Promethium parent gets the production prerequisites")
check(not has(technologies["aai-promethium-loader"], "foliax-promethium-five")
	and not has(technologies["aai-promethium-loader"], "kr-quantum-computer"),
	"The alphabetically earlier child inherits its parent's path without duplicate links")
check(#technologies["foliax-matter"].prerequisites == 2
	and has(technologies["foliax-matter"], "foliax-promethium-five")
	and has(technologies["foliax-matter"], "kr-quantum-computer"),
	"A Promethium craft trigger with its Foliax path gets only the Quantum Computer")
check(#technologies["trigger-promethium-tech"].prerequisites == 2
	and has(technologies["trigger-promethium-tech"], "foliax-promethium-five")
	and has(technologies["trigger-promethium-tech"], "kr-quantum-computer"),
	"A named-item Promethium craft trigger gets both production sources")
check(#technologies["other-trigger-tech"].prerequisites == 0
	and #technologies["entity-trigger-tech"].prerequisites == 0,
	"Other craft items and build-entity triggers are unchanged")
check(#technologies["orbit-trigger-tech"].prerequisites == 2
	and has(technologies["orbit-trigger-tech"], "foliax-promethium-five")
	and has(technologies["orbit-trigger-tech"], "kr-quantum-computer"),
	"Sending a Promethium science pack to orbit requires both production sources")
check(#technologies["hidden-promethium-tech"].prerequisites == 0
	and #technologies["disabled-promethium-tech"].prerequisites == 0,
	"Hidden and disabled Promethium technologies remain unchanged")
check(Graph.find_cycle(technologies) == nil, "The Promethium pass leaves the graph acyclic")
local before_logs = #logs
fix.data_final_fixes()
check(#logs == before_logs, "A repeated pass makes no further changes or logs")

local cyclic, cyclic_logs, cyclic_fix = build({cycle = true})
cyclic_fix.data_final_fixes()
check(not has(cyclic["cycle-promethium-tech"], "foliax-promethium-five")
	and has(cyclic["cycle-promethium-tech"], "kr-quantum-computer"),
	"A cyclic Foliax edge is skipped while the independent Quantum Computer edge is added")
check(Graph.find_cycle(cyclic) == nil, "Skipping a cyclic edge leaves the graph acyclic")
local cycle_logged = false
for _, message in ipairs(cyclic_logs) do
	if message == "razi-protocol: cycle-promethium-tech costs promethium science, but foliax-promethium-five would make a cycle" then
		cycle_logged = true
	end
end
check(cycle_logged, "The rejected cyclic prerequisite is logged")

local missing, missing_logs, missing_fix = build({missing_foliax = true})
missing_fix.data_final_fixes()

check(not has(missing["fresh-promethium-tech"], "kr-quantum-computer"),
	"The Promethium pass stops when one source technology is missing")
check(has_log(missing_logs,
	"razi-protocol: foliax-promethium-five is not available, promethium science prerequisites are unchanged"),
	"A missing Promethium source is logged")

local unavailable, unavailable_logs, unavailable_fix = build({hidden_quantum = true})
unavailable_fix.data_final_fixes()

check(not has(unavailable["fresh-promethium-tech"], "foliax-promethium-five"),
	"A hidden production technology prevents partial Promethium links")
check(has_log(unavailable_logs,
	"razi-protocol: kr-quantum-computer is not available, promethium science prerequisites are unchanged"),
	"An inactive Quantum Computer source is logged")

local no_galvanization, no_galvanization_logs, no_galvanization_fix = build({no_galvanization = true})
no_galvanization_fix.data_final_fixes()

check(not has(no_galvanization["kr-antimatter-reactor"], "galvanization-science-pack"),
	"Missing galvanization does not create an edge")
check(has_log(no_galvanization_logs,
	"razi-protocol: galvanization-science-pack is not available, antimatter research keeps its prerequisites"),
	"Missing galvanization is logged")
check(has(no_galvanization["fresh-promethium-tech"], "foliax-promethium-five"),
	"Missing galvanization does not prevent the Promethium pass")

for _, unavailable_parent in ipairs({{hidden = true}, {enabled = false}}) do
	local unavailable_galvanization, unavailable_galvanization_logs, unavailable_galvanization_fix = build()
	unavailable_galvanization["galvanization-science-pack"].hidden = unavailable_parent.hidden
	unavailable_galvanization["galvanization-science-pack"].enabled = unavailable_parent.enabled
	unavailable_galvanization_fix.data_final_fixes()
	check(not has(unavailable_galvanization["kr-antimatter-reactor"], "galvanization-science-pack"),
		"Hidden and disabled galvanization is not added")
	check(has_log(unavailable_galvanization_logs,
		"razi-protocol: galvanization-science-pack is not available, antimatter research keeps its prerequisites"),
		"Hidden and disabled galvanization is logged")
	check(has(unavailable_galvanization["fresh-promethium-tech"], "foliax-promethium-five"),
		"The Promethium pass runs when galvanization is unavailable")
end

local no_reactor_galvanization, no_reactor_logs, no_reactor_fix = build({no_reactor_galvanization = true})
no_reactor_fix.data_final_fixes()
check(not has(no_reactor_galvanization["kr-antimatter-reactor"], "galvanization-science-pack")
	and has(no_reactor_galvanization["kr-antimatter-ammo"], "galvanization-science-pack")
	and not has_log(no_reactor_logs, "razi-protocol: kr-antimatter-reactor now needs galvanization-science-pack"),
	"The reactor without galvanization in its price stays unchanged")

local absent_antimatter, absent_antimatter_logs, absent_antimatter_fix = build()
absent_antimatter["kr-antimatter-reactor"] = nil
absent_antimatter["kr-antimatter-ammo"] = nil
absent_antimatter["kr-antimatter-reactor-equipment"] = nil
absent_antimatter_fix.data_final_fixes()
check(has(absent_antimatter["fresh-promethium-tech"], "foliax-promethium-five"),
	"The Promethium pass runs without the antimatter technologies")
check(#absent_antimatter_logs > 0, "The pass logs Promethium prerequisite changes")
for _, message in ipairs(absent_antimatter_logs) do
	check(not message:find("kr-antimatter", 1, true), "Missing antimatter technologies are not logged")
end

local self_source, self_source_logs, self_source_fix = build()
self_source["foliax-promethium-five"].unit = price("promethium-science-pack").unit
self_source_fix.data_final_fixes()
check(has(self_source["foliax-promethium-five"], "kr-quantum-computer")
	and not has_log(self_source_logs,
		"razi-protocol: foliax-promethium-five costs promethium science, but foliax-promethium-five would make a cycle"),
	"Foliax research does not gain a self-cycle and still gets the Quantum Computer prerequisite")

local galvanization_cycle, galvanization_cycle_logs, galvanization_cycle_fix = build({galvanization_cycle = true})
galvanization_cycle_fix.data_final_fixes()
check(not has(galvanization_cycle["kr-antimatter-reactor"], "galvanization-science-pack")
	and has_log(galvanization_cycle_logs,
		"razi-protocol: kr-antimatter-reactor costs galvanization science, but galvanization-science-pack would make a cycle")
	and Graph.find_cycle(galvanization_cycle) == nil
	and has(galvanization_cycle["fresh-promethium-tech"], "foliax-promethium-five")
	and has(galvanization_cycle["fresh-promethium-tech"], "kr-quantum-computer"),
	"A galvanization cycle is logged and skipped while Promethium links are still added")

print("test_promethium_prerequisites: ok")
