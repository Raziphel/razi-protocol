---@diagnostic disable: undefined-field
-- Research gates of the seven systems (technology/seven_system_gates.lua, technology/system_gate_links.lua) on a mocked data.raw.
-- Run from the mod root with the library bootstrap:
--   LUA_INIT=@tests/lua/razi_lib_bootstrap.lua RAZI_LIB_PATH=<RaziLib> lua5.2 tests/lua/test_seven_system_gates.lua
package.path = "./?.lua;./?/init.lua;" .. package.path
local TechnologyGraph = require("__razi_lib__/lib/technology_graph")

local function check(ok, message)
	if not ok then
		error(message, 2)
	end
end

local function contains(list, value)
	for _, entry in ipairs(list or {}) do
		if entry == value then
			return true
		end
	end
	return false
end

local function has_pack(ingredients, name)
	for _, ingredient in ipairs(ingredients or {}) do
		if (ingredient.name or ingredient[1]) == name then return true end
	end
	return false
end

local cards = {
	"calidus-tech-card", "solaris-tech-card", "nyxaris-tech-card", "vibrant-tech-card",
	"vespera-tech-card", "beetlejuice-tech-card", "umbra-tech-card"
}

local logged = {}
local function technology(name, prerequisites, unlocks, packs, trigger)
	local effects = {}
	for _, recipe in ipairs(unlocks or {}) do
		effects[#effects + 1] = {type = "unlock-recipe", recipe = recipe}
	end
	local ingredients = {}
	for _, pack in ipairs(packs or {}) do
		ingredients[#ingredients + 1] = {pack, 1}
	end
	return {type = "technology", name = name, prerequisites = prerequisites or {}, effects = effects,
		unit = not trigger and {count = 10, time = 30, ingredients = ingredients} or nil,
		research_trigger = trigger}
end

local function build(list, recipes, tool_names, item_names)
	local raw = {technology = {}, item = {}, recipe = recipes or {}, tool = {}}
	for _, card in ipairs(cards) do
		raw.item[card] = {type = "item", name = card}
	end
	for _, name in ipairs(tool_names or {}) do
		raw.tool[name] = {type = "tool", name = name}
	end
	for _, name in ipairs(item_names or {}) do
		raw.item[name] = {type = "item", name = name}
	end
	for _, pack in ipairs({"agricultural-science-pack", "cryogenic-science-pack"}) do
		raw.item[pack] = {type = "item", name = pack}
	end
	for _, definition in ipairs(list) do
		raw.technology[definition.name] = definition
	end
	rawset(_G, "data", {raw = raw})
	rawset(_G, "mods", {})
	logged = {}
	rawset(_G, "log", function(message) logged[#logged + 1] = message end)
	for _, module in ipairs({"prototypes.technology.gates.seven_system_gates", "prototypes.technology.gates.system_gate_links"}) do
		package.loaded[module] = nil
	end
	require("prototypes.technology.gates.seven_system_gates").data_final_fixes()
	require("prototypes.technology.gates.system_gate_links").data_final_fixes()
	return raw.technology
end

local function has_cycle(technologies)
	local state = {}
	local function visit(name)
		state[name] = 1
		for _, parent in ipairs(technologies[name].prerequisites or {}) do
			if technologies[parent] then
				if state[parent] == 1 then return true end
				if not state[parent] and visit(parent) then return true end
			end
		end
		state[name] = 2
		return false
	end
	for name in pairs(technologies) do
		if not state[name] and visit(name) then return true end
	end
	return false
end

-- (a) A trigger research becomes a priced one; the prerequisites are replaced and absent ones are dropped.
local techs = build({
	technology("space-science-pack"),
	technology("solaris-discovery", {"planet-discovery-fulgora"}, nil, nil, {type = "build-entity", entity = "lab"}),
	technology("nyxaris-discovery", {"planet-discovery-corrundum"}),
	technology("planet-discovery-vulcanus", {"asteroid-collector"}),
	technology("planet-discovery-castra", {"solaris-discovery"}, {"solaris-tech-card"}, {"calidus-tech-card"}),
	technology("vibrant-discovery", {"planet-discovery-missing"})
})
check(techs["solaris-discovery"].research_trigger == nil, "The trigger must be replaced by a price")
check(techs["solaris-discovery"].unit.count == 650, "Solaris costs 650 units")
check(techs["solaris-discovery"].unit.ingredients[1][1] == "calidus-tech-card", "Solaris costs the Calidus card")
check(techs["solaris-discovery"].prerequisites[1] == "space-science-pack" and #techs["solaris-discovery"].prerequisites == 1,
	"Solaris follows the space science pack only")
check(#techs["planet-discovery-vulcanus"].prerequisites == 1 and techs["planet-discovery-vulcanus"].prerequisites[1] == "solaris-discovery",
	"Vulcanus follows Solaris")
check(not contains(techs["vibrant-discovery"].prerequisites, "planet-discovery-missing"), "An absent prerequisite is dropped")
check(not has_cycle(techs), "The gates must not create a cycle")

-- (b) A replacement that would close a cycle is dropped.
techs = build({
	technology("space-science-pack"),
	technology("nyxaris-discovery"),
	technology("planet-discovery-gleba", {"planet-discovery-apia-carnova"}),
	technology("planet-discovery-apia-carnova", {"planet-discovery-gleba"})
})
check(not has_cycle(techs), "Mutually dependent technologies stay acyclic")

-- (c) Aquilo follows Rubia although Rubia used to follow Aquilo.
techs = build({
	technology("space-science-pack"),
	technology("planet-discovery-muria"),
	technology("planet-discovery-aquilo", {"vibrant-discovery"}),
	technology("planet-discovery-rubia", {"planet-discovery-aquilo"})
})
check(contains(techs["planet-discovery-aquilo"].prerequisites, "planet-discovery-rubia"), "Aquilo must follow Rubia")
check(contains(techs["planet-discovery-rubia"].prerequisites, "planet-discovery-muria"), "Rubia follows Muria")
check(not has_cycle(techs), "Aquilo and Rubia stay acyclic")

-- (d) A technology priced in a card gets the technology that unlocks the card.
techs = build({
	technology("space-science-pack"),
	technology("planet-discovery-castra", {"solaris-discovery"}, {"solaris-tech-card"}, {"calidus-tech-card"}),
	technology("solaris-discovery", {"space-science-pack"}),
	technology("nyxaris-discovery", {"space-science-pack"}),
	technology("system-discovery-dea-dia", {"nyxaris-discovery"}),
	technology("planet-discovery-dea-dia", {"system-discovery-dea-dia"}, nil, {"solaris-tech-card"})
})
check(contains(techs["planet-discovery-dea-dia"].prerequisites, "planet-discovery-castra"), "The Solaris card needs Castra")
check(not has_cycle(techs), "Card links stay acyclic")

-- (e) A technology that unlocks the card and is priced in it gets no self-link.
techs = build({
	technology("planet-discovery-castra", {}, {"solaris-tech-card"}, {"solaris-tech-card"})
})
check(#techs["planet-discovery-castra"].prerequisites == 0, "No self-link")

-- (f) A technology priced in a planet pack keeps the research that unlocks the pack.
techs = build({
	technology("space-science-pack"),
	technology("metallurgic-science-pack", {}, {"metallurgic-science-pack"}),
	technology("tungsten-flow", {"space-science-pack"}, nil, {"metallurgic-science-pack"}),
	technology("tungsten-after", {"metallurgic-science-pack"}, nil, {"metallurgic-science-pack"})
})
check(contains(techs["tungsten-flow"].prerequisites, "metallurgic-science-pack"), "The pack research is restored")
check(#techs["tungsten-after"].prerequisites == 1, "An ancestor pack research is not repeated")
check(not has_cycle(techs), "Pack links stay acyclic")

-- (g) A pack whose research needs the card it is part of is dropped from the card recipe.
local function recipe(name, ingredients, enabled, results)
	local list = {}
	for _, ingredient in ipairs(ingredients) do
		list[#list + 1] = {type = "item", name = ingredient, amount = 1}
	end
	return {type = "recipe", name = name, ingredients = list, enabled = enabled, results = results}
end

-- (g0) Science packs in existing system-card recipes become prerequisites of research paid in that card.
local card_packs = {
	"production-science-pack", "utility-science-pack", "military-science-pack", "alternate-science-pack"
}
local card_research = {
	technology("space-science-pack"),
	technology("production-science-pack", {"cycle-priced"}, {"production-science-pack"}),
	technology("utility-science-pack", {"production-science-pack"}, {"utility-science-pack"}),
	technology("military-science-pack", {}, {"military-science-pack"}),
	technology("alternate-science-pack", {}, {"alternate-science-pack"}),
	technology("production-pack-user", {}, nil, {"production-science-pack"}),
	technology("utility-pack-user", {}, nil, {"utility-science-pack"}),
	technology("military-pack-user", {}, nil, {"military-science-pack"}),
	technology("wood-processing", {}, {"wood"}),
	technology("alternate-card-recipe", {}, {"calidus-card-variant"}),
	technology("solaris-discovery", {}, nil, {"calidus-tech-card"}),
	technology("nyxaris-discovery", {}, nil, {"calidus-tech-card"}),
	technology("planet-discovery-vulcanus", {}, nil, {"calidus-tech-card"}),
	technology("planet-discovery-gleba", {}, nil, {"calidus-tech-card"}),
	technology("planet-discovery-moshine", {}, nil, {"calidus-tech-card"}),
	technology("missing-card-priced", {}, nil, {"solaris-tech-card"}),
	technology("cycle-priced", {}, nil, {"calidus-tech-card"}),
}
local card_tools = {
	"production-science-pack", "utility-science-pack", "military-science-pack", "alternate-science-pack"
}
local function make_card_recipes()
	return {
		["calidus-tech-card"] = recipe("calidus-tech-card", {
			"production-science-pack", "utility-science-pack", "military-science-pack", "wood"
		}),
		["calidus-card-variant"] = recipe("calidus-card-variant", {"alternate-science-pack"}, false, {
			{type = "item", name = "calidus-tech-card", amount = 1}
		}),
	}
end
techs = build(card_research, make_card_recipes(), card_tools, {"wood"})
for _, name in ipairs({"solaris-discovery", "nyxaris-discovery", "planet-discovery-vulcanus",
	"planet-discovery-gleba", "planet-discovery-moshine"}) do
	for _, pack in ipairs(card_packs) do
		check(TechnologyGraph.reaches(techs, name, pack), name .. " requires " .. pack .. " from the Calidus card recipe")
	end
end
check(not TechnologyGraph.reaches(techs, "solaris-discovery", "wood-processing"),
	"An item ingredient without research use stays out of the gate")
for _, pack in ipairs(card_packs) do
	check(not TechnologyGraph.reaches(techs, "missing-card-priced", pack),
		"A missing system-card recipe adds no science-pack links")
end
check(not TechnologyGraph.reaches(techs, "cycle-priced", "production-science-pack"),
	"A science-pack link that would make a cycle is skipped")
check(not has_cycle(techs), "Science-pack links stay acyclic")

-- (g1) Vanilla science packs can be item prototypes, as in the player's Krastorio 2 set.
local item_packs = {
	"production-science-pack", "utility-science-pack", "military-science-pack", "alternate-science-pack", "wood"
}
techs = build(card_research, make_card_recipes(), nil, item_packs)
for _, name in ipairs({"solaris-discovery", "nyxaris-discovery", "planet-discovery-vulcanus",
	"planet-discovery-gleba", "planet-discovery-moshine"}) do
	for _, pack in ipairs({"production-science-pack", "utility-science-pack", "military-science-pack"}) do
		check(TechnologyGraph.reaches(techs, name, pack), name .. " requires item science pack " .. pack)
	end
end
check(not TechnologyGraph.reaches(techs, "solaris-discovery", "wood-processing"),
	"An item ingredient that is not a science pack stays out of the gate")

-- (g) A pack whose research needs the card it is part of is dropped from the card recipe.
build({
	technology("space-science-pack"),
	technology("planet-discovery-castra", {}, {"solaris-tech-card"}, {"calidus-tech-card"}),
	technology("vibrant-discovery", {"planet-discovery-castra"}, nil, {"solaris-tech-card"}),
	technology("pack-research", {"vibrant-discovery"}, {"loop-pack"}, {"space-science-pack"}),
	technology("safe-research", {}, {"safe-pack"}, {"space-science-pack"}),
	technology("late-research", {"pack-research", "safe-research"}, nil, {"loop-pack", "safe-pack"})
}, {
	["solaris-tech-card"] = recipe("solaris-tech-card", {"loop-pack", "safe-pack", "space-science-pack"})
})
local solaris = data.raw.recipe["solaris-tech-card"]
local kept = solaris.ingredients or {}
check(#kept == 2, "Only the looping pack is dropped")
check((kept[1] or {}).name == "safe-pack" and (kept[2] or {}).name == "space-science-pack", "The other packs stay")
local removal_logged = false
for _, message in ipairs(logged) do
	removal_logged = removal_logged or string.find(message, "solaris-tech-card no longer needs loop-pack", 1, true) ~= nil
end
check(removal_logged, "The removal is logged")

-- (h) A recipe that is enabled from the start waits for no research: a technology that unlocks it again
-- (Foliax and copper cable) is not a way from a pack to the card. Ribbonia prices technologies in plain items,
-- which puts such items among the packs the cycle search walks through.
build({
	technology("space-science-pack"),
	technology("planet-discovery-castra", {}, {"solaris-tech-card"}, {"calidus-tech-card"}),
	technology("reunlock-cable", {"planet-discovery-castra"}, {"cable"}),
	technology("cable-user", {}, nil, {"cable"}),
	technology("chem-research", {}, {"chem-pack"}, {"space-science-pack"}),
	technology("late-research", {"chem-research"}, nil, {"chem-pack", "safe-pack"})
}, {
	["calidus-tech-card"] = recipe("calidus-tech-card", {"chem-pack", "safe-pack", "space-science-pack"}),
	["chem-pack"] = recipe("chem-pack", {"cable"}, false),
	["cable"] = recipe("cable", {}, true)
})
local calidus = data.raw.recipe["calidus-tech-card"].ingredients
check(#calidus == 3, "An unlock of a recipe that is enabled from the start does not drop a pack from the card")
for _, message in ipairs(logged) do
	check(not string.find(message, "calidus-tech-card no longer needs", 1, true), "No pack is dropped: " .. message)
end

-- (h2) A recipe that several technologies unlock is available after the first of them: a late alternative
-- (Foliax and steel plate) does not make the packs made from it wait for the card.
build({
	technology("space-science-pack"),
	technology("planet-discovery-castra", {}, {"solaris-tech-card"}, {"calidus-tech-card"}),
	technology("steel-processing", {}, {"steel"}),
	technology("late-steel", {"planet-discovery-castra"}, {"steel"}),
	technology("steel-user", {}, nil, {"steel"}),
	technology("chem-research", {}, {"chem-pack"}, {"space-science-pack"}),
	technology("late-research", {"chem-research"}, nil, {"chem-pack", "safe-pack"})
}, {
	["calidus-tech-card"] = recipe("calidus-tech-card", {"chem-pack", "safe-pack", "space-science-pack"}),
	["chem-pack"] = recipe("chem-pack", {"steel"}, false),
	["steel"] = recipe("steel", {}, false)
})
check(#data.raw.recipe["calidus-tech-card"].ingredients == 3, "A late second unlock does not drop a pack from the card")

-- (h3) When every technology that unlocks the recipe waits for the card, the pack does wait for it.
build({
	technology("space-science-pack"),
	technology("planet-discovery-castra", {}, {"solaris-tech-card"}, {"calidus-tech-card"}),
	technology("late-steel", {"planet-discovery-castra"}, {"steel"}),
	technology("later-steel", {"planet-discovery-castra"}, {"steel"}),
	technology("steel-user", {}, nil, {"steel"}),
	technology("chem-research", {}, {"chem-pack"}, {"space-science-pack"}),
	technology("late-research", {"chem-research"}, nil, {"chem-pack", "safe-pack"})
}, {
	["calidus-tech-card"] = recipe("calidus-tech-card", {"chem-pack", "safe-pack", "space-science-pack"}),
	["chem-pack"] = recipe("chem-pack", {"steel"}, false),
	["steel"] = recipe("steel", {}, false)
})
check(#data.raw.recipe["calidus-tech-card"].ingredients == 2, "A pack whose every unlock waits for the card is dropped")

-- (i) A cycle that would take all but one ingredient from a card is not broken: the card keeps its recipe and the
-- log says so, instead of the card turning into its one-pack fallback.
build({
	technology("space-science-pack"),
	technology("planet-discovery-castra", {}, {"solaris-tech-card"}, {"calidus-tech-card"}),
	technology("loop-research", {"planet-discovery-castra"}, {"loop-pack"}, {"space-science-pack"}),
	technology("loop-two-research", {"planet-discovery-castra"}, {"loop-two"}, {"space-science-pack"}),
	technology("late-research", {"loop-research", "loop-two-research"}, nil, {"loop-pack", "loop-two"})
}, {
	["calidus-tech-card"] = recipe("calidus-tech-card", {"loop-pack", "loop-two"}),
	["loop-pack"] = recipe("loop-pack", {}, false),
	["loop-two"] = recipe("loop-two", {}, false)
})
check(#data.raw.recipe["calidus-tech-card"].ingredients == 2, "A card is not stripped below two ingredients")
local reported_error = false
for _, message in ipairs(logged) do
	reported_error = reported_error or (string.find(message, "ERROR: calidus-tech-card needs loop-pack", 1, true) ~= nil
		and string.find(message, "loop-research", 1, true) ~= nil)
end
check(reported_error, "The cycle that is left is logged as an error with its chain")

-- (j) Late planet discoveries cost the cards of their system without changing their native prerequisites.
techs = build({
	technology("space-science-pack"),
	technology("planet-discovery-athos", {"athos-native"}, nil, {"space-science-pack"}),
	technology("planet-discovery-nulla", {"nulla-native"}, nil, {"space-science-pack"}),
	technology("planet-discovery-arcanyx", {"arcanyx-native"}, nil, {"space-science-pack"}),
	technology("planet-discovery-obsidiax", {"obsidiax-native"}, nil, {"space-science-pack"}),
	technology("planet-discovery-carna", {"carna-native"}, nil, {"space-science-pack"}),
})
local late_discoveries = {
	["planet-discovery-athos"] = {"calidus-tech-card", "solaris-tech-card", "nyxaris-tech-card"},
	["planet-discovery-nulla"] = {
		"calidus-tech-card", "solaris-tech-card", "nyxaris-tech-card", "cryogenic-science-pack"
	},
	["planet-discovery-arcanyx"] = {"vibrant-tech-card", "vespera-tech-card"},
	["planet-discovery-obsidiax"] = {"vibrant-tech-card", "vespera-tech-card"},
	["planet-discovery-carna"] = {
		"vibrant-tech-card", "vespera-tech-card", "agricultural-science-pack"
	},
}
for name, expected_packs in pairs(late_discoveries) do
	local discovery = assert(techs[name], name .. " exists in the fixture")
	local unit = assert(discovery.unit, name .. " has a research unit")
	check(unit.count == 1100, name .. " costs 1100 research units")
	check(unit.time == 60, name .. " uses the standard research time")
	check(#unit.ingredients == #expected_packs, name .. " has exactly its system packs")
	for _, pack in ipairs(expected_packs) do
		check(has_pack(unit.ingredients, pack), name .. " costs " .. pack)
	end
	check(#discovery.prerequisites == 1 and contains(discovery.prerequisites, name:gsub("planet%-discovery%-", "") .. "-native"),
		name .. " keeps its original prerequisite")
end

-- Multiple visible recipes for a pack are recorded alongside the unchanged alphabetical choice.
local hidden_source = technology("hidden-pack-source", {}, {"calidus-tech-card"})
hidden_source.hidden = true
build({
	technology("a-pack-source", {}, {"calidus-tech-card"}),
	technology("b-pack-source", {}, {"calidus-tech-card"}),
	hidden_source,
	technology("gate-user", {}, nil, {"calidus-tech-card"})
})
local gate_logs = {}
for _, message in ipairs(logged) do
	if message:find("razi-protocol: gate ", 1, true) == 1 then
		gate_logs[#gate_logs + 1] = message
	end
end
check(#gate_logs == 1
	and gate_logs[1] == "razi-protocol: gate gate-user pack calidus-tech-card unlockers a-pack-source,b-pack-source; chose a-pack-source",
	"Multiple visible unlockers are logged for a pack-priced technology")

build({
	technology("only-pack-source", {}, {"calidus-tech-card"}),
	technology("single-gate-user", {}, nil, {"calidus-tech-card"})
})
gate_logs = {}
for _, message in ipairs(logged) do
	if message:find("razi-protocol: gate ", 1, true) == 1 then
		gate_logs[#gate_logs + 1] = message
	end
end
check(#gate_logs == 0, "A single visible unlocker produces no selection log")

build({
	technology("a-science-source", {}, {"production-science-pack"}),
	technology("b-science-source", {}, {"production-science-pack"}),
	technology("card-user", {}, nil, {"calidus-tech-card"})
}, {
	["calidus-tech-card"] = recipe("calidus-tech-card", {"production-science-pack"}, false)
}, {"production-science-pack"})
gate_logs = {}
for _, message in ipairs(logged) do
	if message:find("razi-protocol: gate ", 1, true) == 1 then
		gate_logs[#gate_logs + 1] = message
	end
end
check(#gate_logs == 1
	and gate_logs[1] == "razi-protocol: gate card-user pack production-science-pack unlockers a-science-source,b-science-source; chose a-science-source",
	"Multiple visible unlockers are logged for a pack in a system-card recipe")

local hidden_card_source = technology("a-hidden-source", {}, {"calidus-tech-card"})
hidden_card_source.hidden = true
local disabled_card_source = technology("b-disabled-source", {}, {"calidus-tech-card"})
disabled_card_source.enabled = false
techs = build({
	hidden_card_source,
	disabled_card_source,
	technology("c-visible-source", {}, {"calidus-tech-card"}),
	technology("d-visible-source", {}, {"calidus-tech-card"}),
	technology("gate-user", {}, nil, {"calidus-tech-card"})
})
check(contains(techs["gate-user"].prerequisites, "c-visible-source")
	and not contains(techs["gate-user"].prerequisites, "a-hidden-source")
	and not contains(techs["gate-user"].prerequisites, "b-disabled-source")
	and not contains(techs["gate-user"].prerequisites, "d-visible-source"),
	"the first visible unlocker by name is chosen, skipping hidden and disabled unlockers")
gate_logs = {}
for _, message in ipairs(logged) do
	if message:find("razi-protocol: gate ", 1, true) == 1 then
		gate_logs[#gate_logs + 1] = message
	end
end
check(#gate_logs == 1
	and gate_logs[1] == "razi-protocol: gate gate-user pack calidus-tech-card unlockers c-visible-source,d-visible-source; chose c-visible-source",
	"the sorted visible unlockers are logged once with their first entry")

print("test_seven_system_gates: ok")
