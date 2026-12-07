-- Tiering of system cards across existing laboratories (compat/system_card_laboratories.lua) on a mocked data.raw.
-- Run from the mod root with the library bootstrap:
--   LUA_INIT=@tests/lua/razi_lib_bootstrap.lua RAZI_LIB_PATH=<RaziLib> lua5.2 tests/lua/test_system_card_laboratories.lua
package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(ok, message)
	if not ok then
		error(message, 2)
	end
end

local card_names = {
	"calidus-tech-card", "solaris-tech-card", "nyxaris-tech-card", "vibrant-tech-card",
	"vespera-tech-card", "beetlejuice-tech-card", "umbra-tech-card", "deep-space-tech-card"
}

local function contains(lab, input)
	for _, name in ipairs(lab.inputs) do
		if name == input then return true end
	end
	return false
end

local function count(lab, input)
	local n = 0
	for _, name in ipairs(lab.inputs) do
		if name == input then n = n + 1 end
	end
	return n
end

local function has_prerequisite(technology, name)
	for _, prerequisite in ipairs(technology.prerequisites or {}) do
		if prerequisite == name then return true end
	end
	return false
end

---@return table<string, table>
local function build(with_thermodynamics, with_circular_collider)
	local tools = {}
	for _, name in ipairs(card_names) do tools[name] = {type = "tool", name = name} end
	for _, name in ipairs({"automation-science-pack", "chemical-science-pack", "utility-science-pack"}) do
		tools[name] = {type = "tool", name = name}
	end
	---@type table<string, table>
	local labs = {
		lab = {type = "lab", name = "lab", inputs = {"automation-science-pack", "solaris-tech-card"}},
		biolab = {type = "lab", name = "biolab", inputs = {"automation-science-pack"}},
		["foliax-burner-biolab"] = {type = "lab", name = "foliax-burner-biolab", inputs = {"automation-science-pack"}},
		["foliax-burner-biolab-mk2"] = {type = "lab", name = "foliax-burner-biolab-mk2", inputs = {"automation-science-pack"}},
		["kr-advanced-lab"] = {type = "lab", name = "kr-advanced-lab",
			inputs = {"automation-science-pack", "chemical-science-pack", "deep-space-tech-card"}},
		["kr-singularity-lab"] = {type = "lab", name = "kr-singularity-lab",
			inputs = {"automation-science-pack", "chemical-science-pack", "beetlejuice-tech-card",
				"beetlejuice-tech-card"}},
		["omega-lab"] = {type = "lab", name = "omega-lab",
			inputs = {"automation-science-pack", "chemical-science-pack", "utility-science-pack"}},
		-- A lab of an unrelated mod is never touched.
		["foreign-lab"] = {type = "lab", name = "foreign-lab", inputs = {"automation-science-pack", "deep-space-tech-card"}}
	}
	if with_circular_collider then
		labs["circular-collider-lab"] = {type = "lab", name = "circular-collider-lab",
			inputs = {"automation-science-pack", "chemical-science-pack"}}
	end
	if with_thermodynamics then
		labs["thermodynamics-lab"] = {type = "lab", name = "thermodynamics-lab",
			inputs = {"automation-science-pack", "chemical-science-pack", "vibrant-tech-card"}}
	end
	rawset(_G, "log", function(_) end)
	rawset(_G, "data", {raw = {lab = labs, tool = tools, technology = {
		-- Every pack of this technology is accepted by omega-lab only after the pass.
		["mixed-vibrant-research"] = {type = "technology", name = "mixed-vibrant-research",
			unit = {ingredients = {{"vibrant-tech-card", 1}, {"chemical-science-pack", 1}}}},
		["utility-deep-research"] = {type = "technology", name = "utility-deep-research",
			unit = {ingredients = {{"deep-space-tech-card", 1}, {"utility-science-pack", 1}}}}
	}, recipe = {}}})
	return labs
end

---@type table<string, table>
local labs = build(true, true)
local module = require("prototypes.industry.cards.system_card_laboratories")
module.data_final_fixes()

check(not contains(labs.lab, "solaris-tech-card"), "Basic laboratory must stop at Calidus")
check(contains(labs.lab, "calidus-tech-card"), "Basic laboratory takes the Calidus card")
check(contains(labs.biolab, "solaris-tech-card") and contains(labs.biolab, "nyxaris-tech-card"),
	"Biolab handles the second tier")
check(not contains(labs.biolab, "vibrant-tech-card"), "Biolab must not take the mid-tier")
for _, name in ipairs({"foliax-burner-biolab", "foliax-burner-biolab-mk2"}) do
	for _, card in ipairs(card_names) do
		check(contains(labs[name], card) == contains(labs.biolab, card),
			name .. " takes the same system cards as biolab")
	end
end
check(not contains(labs["kr-advanced-lab"], "vibrant-tech-card"), "Advanced lab must not swallow the mid-tier")
check(not contains(labs["kr-advanced-lab"], "deep-space-tech-card"), "Advanced lab must not take Deep Space")
check(contains(labs["thermodynamics-lab"], "vibrant-tech-card")
	and contains(labs["thermodynamics-lab"], "vespera-tech-card"),
	"Moshine's native lab handles the middle system cards")
check(not contains(labs["thermodynamics-lab"], "beetlejuice-tech-card"), "Thermodynamics lab stops at the middle tier")
check(contains(labs["kr-singularity-lab"], "beetlejuice-tech-card")
	and contains(labs["kr-singularity-lab"], "umbra-tech-card"),
	"Native singularity lab handles the outer frontier")
check(count(labs["kr-singularity-lab"], "beetlejuice-tech-card") == 1, "No duplicate lab inputs")
check(not contains(labs["kr-singularity-lab"], "deep-space-tech-card"), "Singularity lab stops before Deep Space")
check(contains(labs["omega-lab"], "deep-space-tech-card"), "Existing omega lab handles Deep Space")
check(contains(labs["omega-lab"], "utility-science-pack"), "Native packs of a lab are kept")
check(contains(labs["circular-collider-lab"], "beetlejuice-tech-card")
	and contains(labs["circular-collider-lab"], "umbra-tech-card"),
	"CircularColliderLab takes its tier-four system cards")
check(not contains(labs["circular-collider-lab"], "deep-space-tech-card"),
	"CircularColliderLab does not take the tier-five card")
check(contains(labs["foreign-lab"], "deep-space-tech-card"), "Labs of other mods are not touched")
check(not data.raw.lab["razi-astral-lab"] and not data.raw.item, "No fabricated labs or items")
check(next(data.raw.recipe) == nil, "Lab recipes are not touched")

-- A technology whose packs no lab accepts is rescued in the nearest lab that takes its native packs.
check(contains(labs["omega-lab"], "deep-space-tech-card") and contains(labs["omega-lab"], "utility-science-pack"),
	"Deep Space + utility research has a lab")
check(contains(labs["thermodynamics-lab"], "vibrant-tech-card") and contains(labs["thermodynamics-lab"], "chemical-science-pack"),
	"Vibrant + chemical research has a lab")

-- Second run changes nothing.
local snapshot = table.concat(labs["omega-lab"].inputs, ",")
module.data_final_fixes()
check(table.concat(labs["omega-lab"].inputs, ",") == snapshot, "Second pass must be a no-op")

-- Without the thermodynamics lab the advanced K2SO lab takes the middle tier.
labs = build(false)
module.data_final_fixes()
check(not labs["circular-collider-lab"], "No CircularColliderLab prototype is created when the mod is absent")
check(contains(labs["kr-advanced-lab"], "vibrant-tech-card") and contains(labs["kr-advanced-lab"], "vespera-tech-card"),
	"Advanced lab takes the middle tier when the thermodynamics lab is missing")
check(not contains(labs["kr-advanced-lab"], "beetlejuice-tech-card"), "Advanced lab stops at the middle tier")

-- Rescue: no lab holds both Deep Space and utility packs, so the nearest lab that takes the
-- utility pack (tier 5 first, then below) receives the card instead of leaving the research stuck.
labs = build(true)
labs["omega-lab"].inputs = {"automation-science-pack", "chemical-science-pack"}
labs["kr-singularity-lab"].inputs = {"automation-science-pack", "chemical-science-pack", "utility-science-pack"}
module.data_final_fixes()
check(contains(labs["kr-singularity-lab"], "deep-space-tech-card"),
	"Rescue gives the card to a lab that accepts the other packs of the technology")
check(not contains(labs["omega-lab"], "utility-science-pack"), "Rescue never adds a native pack to a lab")

local function rank_four_case(lab_names, target_prerequisites, lab_prerequisites, enabled_recipe,
	target_unlocks_lab, omit_lab_technology, recycled_by)
	local test_labs, technologies, recipes, tools, logged, items = {}, {}, {}, {}, {}, {}
	for _, name in ipairs(card_names) do tools[name] = {type = "tool", name = name} end
	for _, name in ipairs(lab_names) do
		test_labs[name] = {type = "lab", name = name, inputs = {"test-science-pack"}}
		if not omit_lab_technology then
			technologies[name] = {
				type = "technology", name = name, prerequisites = lab_prerequisites or {},
				effects = {{type = "unlock-recipe", recipe = name}}
			}
		end
		recipes[name] = {type = "recipe", name = name, enabled = enabled_recipe == true}
	end
	if recycled_by then
		items[recycled_by] = {type = "item", name = recycled_by, place_result = recycled_by}
		-- Recycling hands the lab back; it does not make one (cryolab-recycling is unlocked by recycling).
		recipes[recycled_by .. "-recycling"] = {type = "recipe", name = recycled_by .. "-recycling", enabled = false,
			categories = {"recycling"}, results = {{type = "item", name = recycled_by}}}
		technologies.recycling = {type = "technology", name = "recycling", prerequisites = {},
			effects = {{type = "unlock-recipe", recipe = recycled_by .. "-recycling"}}}
	end
	technologies["rank-four-research"] = {
		type = "technology", name = "rank-four-research", prerequisites = target_prerequisites or {},
		unit = {ingredients = {{"beetlejuice-tech-card", 1}, {"umbra-tech-card", 1}, {"test-science-pack", 1}}}
	}
	if target_unlocks_lab then
		technologies["rank-four-research"].effects = {{type = "unlock-recipe", recipe = "pressure-lab"}}
	end
	rawset(_G, "log", function(message) logged[#logged + 1] = message end)
	rawset(_G, "data", {raw = {
		lab = test_labs, tool = tools, technology = technologies, recipe = recipes, item = items
	}})
	module.data_final_fixes()
	return technologies, logged
end

local techs = rank_four_case({"pressure-lab", "kr-singularity-lab"})
check(has_prerequisite(techs["rank-four-research"], "pressure-lab"),
	"Rank-four research requires the preferred Pressure laboratory unlock")
check(not has_prerequisite(techs["rank-four-research"], "kr-singularity-lab"),
	"Rank-four research chooses one lab unlock deterministically")

techs = rank_four_case({"kr-singularity-lab"})
check(has_prerequisite(techs["rank-four-research"], "kr-singularity-lab"),
	"Rank-four research uses the singularity lab when the Pressure laboratory is absent")

techs = rank_four_case({"pressure-lab", "kr-singularity-lab"}, {"pressure-lab"})
check(#techs["rank-four-research"].prerequisites == 1,
	"An existing ancestor lab unlock does not add another prerequisite")

local cycle_logs
techs, cycle_logs = rank_four_case({"pressure-lab"}, nil, {"rank-four-research"})
check(not has_prerequisite(techs["rank-four-research"], "pressure-lab"),
	"A lab prerequisite that would create a cycle is not added")
check(#cycle_logs == 2 and cycle_logs[1]:find("cycle", 1, true),
	"A skipped lab prerequisite caused by a cycle is logged")
check(cycle_logs[2]:find("rank-four-research: no lab that takes its packs can be unlocked before it", 1, true),
	"A research left without a lab it can reach is logged")

local self_cycle_logs
techs, self_cycle_logs = rank_four_case({"pressure-lab"}, nil, nil, false, true, true)
check(#techs["rank-four-research"].prerequisites == 0,
	"A research cannot unlock the lab it needs to run")
check(#self_cycle_logs == 2 and self_cycle_logs[1]:find("cycle", 1, true)
	and self_cycle_logs[2]:find("no lab that takes its packs", 1, true),
	"A self-unlocked lab is logged as a cycle, and the research as left without a lab")

techs = rank_four_case({"pressure-lab"}, nil, nil, true)
check(#techs["rank-four-research"].prerequisites == 0,
	"A lab with an enabled recipe is available from the start")
techs = rank_four_case({"pressure-lab"}, {"recycling"}, nil, nil, nil, nil, "pressure-lab")
check(has_prerequisite(techs["rank-four-research"], "pressure-lab"),
	"A recycling recipe that returns the lab does not make the lab available")

-- Hidden recipes that consume and return a lab cannot be sources of that lab.
local lab_technology = {
	["pressure-lab-build"] = {
		type = "technology", name = "pressure-lab-build", prerequisites = {},
		effects = {{type = "unlock-recipe", recipe = "pressure-lab-build"}}
	},
	["rank-four-research"] = {
		type = "technology", name = "rank-four-research", prerequisites = {},
		unit = {ingredients = {{"beetlejuice-tech-card", 1}, {"test-science-pack", 1}}}
	}
}
local lab_recipes = {
	["pressure-lab"] = {
		type = "recipe", name = "pressure-lab", enabled = true, hidden = true,
		ingredients = {{type = "item", name = "pressure-lab"}},
		results = {{type = "item", name = "pressure-lab", amount = 2}}
	},
	["pressure-lab-cycle"] = {
		type = "recipe", name = "pressure-lab-cycle", enabled = true, hidden = true,
		ingredients = {{type = "item", name = "pressure-lab"}},
		results = {{type = "item", name = "pressure-lab", amount = 2}}
	},
	["pressure-lab-build"] = {
		type = "recipe", name = "pressure-lab-build", enabled = false,
		results = {{type = "item", name = "pressure-lab", amount = 1}}
	}
}
rawset(_G, "data", {raw = {
	lab = { ["pressure-lab"] = {type = "lab", name = "pressure-lab",
		inputs = {"beetlejuice-tech-card", "test-science-pack"}} },
	tool = { ["beetlejuice-tech-card"] = {}, ["test-science-pack"] = {} },
	item = { ["pressure-lab"] = {type = "item", name = "pressure-lab", place_result = "pressure-lab"} },
	technology = lab_technology,
	recipe = lab_recipes
}})
module.data_final_fixes()
check(has_prerequisite(lab_technology["rank-four-research"], "pressure-lab-build"),
	"A lab still needs its real unlock when every enabled source consumes the lab")

-- A single call builds the product index once even when several labs need a recipe scan.
local recipe_pairs = 0
local indexed_recipes = {
	["pressure-lab"] = {type = "recipe", name = "pressure-lab", enabled = false},
	["kr-singularity-lab"] = {type = "recipe", name = "kr-singularity-lab", enabled = false}
}
setmetatable(indexed_recipes, {
	__pairs = function(recipes)
		recipe_pairs = recipe_pairs + 1
		return next, recipes, nil
	end
})
rawset(_G, "data", {raw = {
	lab = {
		["pressure-lab"] = {type = "lab", name = "pressure-lab",
			inputs = {"beetlejuice-tech-card", "test-science-pack"}},
		["kr-singularity-lab"] = {type = "lab", name = "kr-singularity-lab",
			inputs = {"beetlejuice-tech-card", "test-science-pack"}}
	},
	tool = { ["beetlejuice-tech-card"] = {}, ["test-science-pack"] = {} },
	technology = {
		["pressure-lab-research"] = {type = "technology", name = "pressure-lab-research", prerequisites = {},
			effects = {{type = "unlock-recipe", recipe = "pressure-lab"}}},
		["singularity-lab-research"] = {type = "technology", name = "singularity-lab-research", prerequisites = {},
			effects = {{type = "unlock-recipe", recipe = "kr-singularity-lab"}},
			unit = {ingredients = {{"beetlejuice-tech-card", 1}}}},
		["rank-four-research"] = {type = "technology", name = "rank-four-research", prerequisites = {},
			unit = {ingredients = {{"beetlejuice-tech-card", 1}, {"test-science-pack", 1}}}}
	},
	recipe = indexed_recipes
}})
module.data_final_fixes()
check(recipe_pairs == 1, "The lab recipe index walks data.raw.recipe once per call")

print("Native labs: tiered system-card inputs, no new entities and no recipe changes passed")
