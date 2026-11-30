package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(ok, message)
	if not ok then
		error(message, 2)
	end
end

local function has_prerequisite(technology, name)
	for _, prerequisite in ipairs(technology.prerequisites or {}) do
		if prerequisite == name then
			return true
		end
	end
	return false
end

local function make_world(options)
	options = options or {}
	local technology = {
		["promethium-882-research"] = { prerequisites = { "nexus-root", "cycle-tech" } },
		["nexus-root"] = { prerequisites = {} },
		["direct-tech"] = {
			prerequisites = { "unrelated-tech" },
			unit = { ingredients = { { "deep-space-tech-card", 1 } } },
		},
		["object-tech"] = {
			prerequisites = {},
			unit = { ingredients = { { name = "deep-space-tech-card", amount = 2 } } },
		},
		["unrelated-tech"] = { prerequisites = {} },
		["gated-parent"] = { prerequisites = { "promethium-882-research" } },
		["already-gated"] = {
			prerequisites = { "gated-parent" },
			unit = { ingredients = { { "deep-space-tech-card", 1 } } },
		},
		["cycle-tech"] = {
			prerequisites = {},
			unit = { ingredients = { { "deep-space-tech-card", 1 } } },
		},
		["hidden-tech"] = {
			hidden = true,
			prerequisites = {},
			unit = { ingredients = { { "deep-space-tech-card", 1 } } },
		},
		["other-card-tech"] = {
			prerequisites = {},
			unit = { ingredients = { { "automation-science-pack", 1 } } },
		},
		["trigger-tech"] = { prerequisites = {}, research_trigger = { type = "craft-item" } },
	}
	if options.no_gate then
		technology["promethium-882-research"] = nil
	end

	local logs = {}
	rawset(_G, "data", { raw = { technology = technology } })
	rawset(_G, "log", function(message)
		logs[#logs + 1] = message
	end)
	package.loaded["prototypes.industry.cards.deep_space_nexus_gate"] = nil
	return { technology = technology, logs = logs }
end

local gate = require("prototypes.industry.cards.deep_space_nexus_gate")
local world = make_world()
gate.data_final_fixes()

check(has_prerequisite(world.technology["direct-tech"], "promethium-882-research"),
	"a technology that uses the deep-space card gets the Nexus prerequisite")
check(has_prerequisite(world.technology["object-tech"], "promethium-882-research"),
	"named ingredient fields are recognized")
check(#world.technology["already-gated"].prerequisites == 1,
	"a technology with the Nexus prerequisite among its ancestors is unchanged")
check(#world.technology["cycle-tech"].prerequisites == 0,
	"a prerequisite that would create a cycle is skipped")
check(#world.technology["hidden-tech"].prerequisites == 0, "a hidden technology is unchanged")
check(#world.technology["other-card-tech"].prerequisites == 0
	and #world.technology["trigger-tech"].prerequisites == 0,
	"a different card and a research trigger are unchanged")
check(#world.logs == 2, "each added prerequisite is logged")

gate.data_final_fixes()
check(#world.technology["direct-tech"].prerequisites == 2 and #world.logs == 2,
	"a second pass does not duplicate the prerequisite or log")

world = make_world({ no_gate = true })
gate.data_final_fixes()
check(#world.technology["direct-tech"].prerequisites == 1 and #world.logs == 0,
	"without the Nexus research, technologies stay unchanged")

print("test_deep_space_card_nexus_gate: ok")
