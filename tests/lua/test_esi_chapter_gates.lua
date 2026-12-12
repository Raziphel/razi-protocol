package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(ok, message)
	if not ok then
		error(message, 2)
	end
end

local function make_world(options)
	options = options or {}
	local tools = {
		["ei-dark-age-tech"] = {}, ["ei-steam-age-tech"] = {}, ["ei-electricity-age-tech"] = {},
		["ei-computer-age-tech"] = {}, ["ei-advanced-computer-age-tech"] = {},
		["ei-alien-computer-age-tech"] = {}, ["ei-quantum-age-tech"] = {},
		["ei-fusion-quantum-age-tech"] = {}, ["ei-imersite-quantum-age-tech"] = {},
		["ei-matter-quantum-age-tech"] = {}, ["ei-exotic-age-tech"] = {},
		["ei-black-hole-exotic-age-tech"] = {},
		["solaris-tech-card"] = {}, ["vibrant-tech-card"] = {},
		["beetlejuice-tech-card"] = {}, ["deep-space-tech-card"] = {},
	}
	if options.missing_card then
		tools[options.missing_card] = nil
	end

	local technologies = {
		electronics = { prerequisites = {} },
		["planet-discovery-nauvis"] = { prerequisites = {} },
		["planet-discovery-castra"] = { prerequisites = {} },
		["planet-discovery-ribbonia"] = { prerequisites = {} },
		["planet-discovery-fulgora"] = { prerequisites = {} },
		["planet-discovery-cubium"] = { prerequisites = {} },
		["razi-singularity-theory"] = { prerequisites = {} },
		["ei-dark-age"] = { prerequisites = {}, unit = { ingredients = { { "ei-dark-age-tech", 1 } } } },
		["ei-computer-age"] = { prerequisites = {}, unit = { ingredients = { { "ei-computer-age-tech", 1 } } } },
		["ei-advanced-computer-age-tech"] = {
			prerequisites = {}, unit = { ingredients = { { "ei-computer-age-tech", 1 } } },
		},
		["ei-alien-computer-age-tech"] = {
			prerequisites = {}, unit = { ingredients = { { "ei-computer-age-tech", 1 } } },
		},
		["ei-gaia"] = {
			prerequisites = {},
			unit = { ingredients = { { "ei-computer-age-tech", 1 }, { "space-science-pack", 1 } } },
		},
		["ei-quantum-age"] = {
			prerequisites = {},
			unit = { ingredients = { { "ei-computer-age-tech", 1 }, { "ei-quantum-age-tech", 1 } } },
		},
		["ei-exotic-age"] = {
			prerequisites = {}, unit = { ingredients = { { "ei-quantum-age-tech", 1 } } },
		},
		["ei-computer-cost"] = {
			prerequisites = {},
			unit = { ingredients = { { "ei-computer-age-tech", 1 }, { "ei-quantum-age-tech", 1 } } },
		},
		["ei-rocket-control-unit"] = {
			prerequisites = {"ei-computer-age"},
			effects = {},
			unit = {ingredients = {{"ei-computer-age-tech", 1}}},
		},
		["ribbonia-tech-rocket-part"] = {
			prerequisites = {"plasma-fluid-logistics", "ribbonia-tech-lds", "tiny-solar-panel"},
		},
		["speed-module"] = {prerequisites = {}},
		["ei-steam-only"] = { prerequisites = {}, unit = { ingredients = { { "ei-steam-age-tech", 1 } } } },
		["ei-x"] = { prerequisites = {}, unit = { ingredients = { { "ei-exotic-age-tech", 1 } } } },
		["ei-y"] = {
			prerequisites = { "ei-x" }, unit = { ingredients = { { "ei-exotic-age-tech", 1 } } },
		},
		["ei-z"] = {
			prerequisites = { "electronics" }, unit = { ingredients = { { "ei-exotic-age-tech", 1 } } },
		},
		["ei-trigger"] = { prerequisites = {}, research_trigger = { type = "craft-item" } },
		["ei-hidden"] = { hidden = true, prerequisites = {}, unit = { ingredients = {} } },
		["ei-disabled"] = { enabled = false, prerequisites = {}, unit = { ingredients = {} } },
	}
	if options.cycle then
		technologies["planet-discovery-castra"].prerequisites = { "ei-computer-age" }
	end
	if options.missing_ribbonia then
		technologies["planet-discovery-ribbonia"] = nil
	end
	if options.no_nauvis then
		technologies["planet-discovery-nauvis"] = nil
	end

	local logs = {}
	rawset(_G, "data", { raw = { tool = tools, technology = technologies } })
	rawset(_G, "mods", options.no_mod and {} or { ["exotic-space-industries-razi"] = "3.2.1" })
	rawset(_G, "log", function(message) logs[#logs + 1] = message end)
	return { tools = tools, technologies = technologies, logs = logs }
end

local function has_prerequisite(technology, name)
	for _, prerequisite in ipairs(technology.prerequisites or {}) do
		if prerequisite == name then return true end
	end
	return false
end

local function card_count(technology, name)
	local count = 0
	for _, ingredient in ipairs(technology.unit and technology.unit.ingredients or {}) do
		if (ingredient.name or ingredient[1]) == name then count = count + 1 end
	end
	return count
end

local chapter_gates = require("prototypes.compatibility.exotic-space-industries-razi.chapter_gates")
local world = make_world({ cycle = true })
local techs = world.technologies
chapter_gates.data_final_fixes()

check(card_count(techs["ei-computer-age"], "solaris-tech-card") == 1, "computer age receives Solaris science")
check(card_count(techs["ei-computer-cost"], "beetlejuice-tech-card") == 1,
	"the highest age pack selects Beetlejuice science")
check(card_count(techs["ei-computer-cost"], "solaris-tech-card") == 0,
	"a lower age pack does not add its chapter card")
check(card_count(techs["ei-steam-only"], "solaris-tech-card") == 0, "steam age has no chapter card")
check(card_count(techs["ei-gaia"], "vibrant-tech-card") == 1, "Gaia uses Vibrant science")
check(has_prerequisite(techs["ei-gaia"], "planet-discovery-ribbonia"), "Gaia follows Ribbonia")
check(has_prerequisite(techs["ei-gaia"], "planet-discovery-fulgora"), "Gaia follows Fulgora")
check(has_prerequisite(techs["ei-dark-age"], "electronics"), "dark age follows electronics")
check(has_prerequisite(techs["ei-dark-age"], "planet-discovery-nauvis"), "dark age follows Nauvis when it exists")
check(has_prerequisite(techs["ei-rocket-control-unit"], "speed-module"),
	"the ESI rocket control unit technology follows speed-module")
check(not has_prerequisite(techs["ribbonia-tech-rocket-part"], "speed-module"),
	"Ribbonia's rocket technology keeps its existing prerequisites")
check(not has_prerequisite(techs["ei-computer-age"], "planet-discovery-castra"), "a cyclic chapter gate is skipped")
check(has_prerequisite(techs["ei-x"], "ei-exotic-age"), "an ESI root receives its age gate")
check(not has_prerequisite(techs["ei-y"], "ei-exotic-age"), "an ESI child keeps its existing prerequisite")
check(has_prerequisite(techs["ei-z"], "ei-exotic-age"),
	"a technology with only non-ESI prerequisites still receives its age gate")
check(card_count(techs["ei-trigger"], "deep-space-tech-card") == 0, "research triggers are not changed")
check(card_count(techs["ei-hidden"], "deep-space-tech-card") == 0, "hidden technologies are not changed")
check(card_count(techs["ei-disabled"], "deep-space-tech-card") == 0, "disabled technologies are not changed")

chapter_gates.data_final_fixes()
check(card_count(techs["ei-computer-age"], "solaris-tech-card") == 1, "a second pass does not duplicate cards")
check(#techs["ei-dark-age"].prerequisites == 2, "a second pass does not duplicate gates")

local missing_card = make_world({ missing_card = "deep-space-tech-card" })
chapter_gates.data_final_fixes()
check(card_count(missing_card.technologies["ei-x"], "deep-space-tech-card") == 0,
	"missing Deep Space science leaves the age-7 cost without a card")

local missing_optional = make_world({ no_nauvis = true })
chapter_gates.data_final_fixes()
check(not has_prerequisite(missing_optional.technologies["ei-dark-age"], "planet-discovery-nauvis"),
	"Nauvis is optional when it is not installed")

local changed_rocket_prerequisite = make_world()
changed_rocket_prerequisite.technologies["ei-rocket-control-unit"].prerequisites = {"ei-computer-age", "rocket-silo"}
chapter_gates.data_final_fixes()
check(not has_prerequisite(changed_rocket_prerequisite.technologies["ei-rocket-control-unit"], "speed-module"),
	"a changed ESI prerequisite list is left untouched")
local skipped_rocket_change = false
for _, line in ipairs(changed_rocket_prerequisite.logs) do
	if line:find("ei-rocket-control-unit prerequisites changed", 1, true) then
		skipped_rocket_change = true
	end
end
check(skipped_rocket_change, "a changed ESI prerequisite list is reported")

local missing_prerequisite = make_world({ missing_ribbonia = true })
chapter_gates.data_final_fixes()
check(not has_prerequisite(missing_prerequisite.technologies["ei-gaia"], "planet-discovery-ribbonia"),
	"a missing chapter prerequisite is skipped")
check(#missing_prerequisite.logs > 0, "a missing required prerequisite is logged")

local vanilla = make_world({ no_mod = true })
chapter_gates.data_final_fixes()
check(card_count(vanilla.technologies["ei-computer-age"], "solaris-tech-card") == 0,
	"no ESI mod leaves research costs unchanged")
check(not has_prerequisite(vanilla.technologies["ei-dark-age"], "electronics"),
	"no ESI mod leaves prerequisites unchanged")

print("test_esi_chapter_gates: ok")
