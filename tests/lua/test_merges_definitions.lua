-- The merge table pins target ownership, save migrations, and the reviewed decisions for every shipped pair.
package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(ok, message)
	if not ok then
		error(message, 2)
	end
end

local function read(path)
	local file = assert(io.open(path, "r"), "Cannot read " .. path)
	local content = file:read("*a")
	file:close()
	return content
end

local definitions = require("prototypes.compatibility.common.merges.definitions")
local info = read("info.json")
local dependency_block = assert(info:match('"dependencies"%s*:%s*(%b[])'), "info.json has no dependencies")
check(info:find('"? exotic-space-industries-razi >= 1.1.4"', 1, true),
	"info.json should require the ESI fork release with evaporation support")
local required, declared = {}, {}
for dependency in dependency_block:gmatch('"([^"]+)"') do
	local prefix = dependency:sub(1, 1)
	local name = dependency
	if prefix == "~" or prefix == "?" or prefix == "+" then
		name = dependency:sub(2)
	end
	local mod_name = name:match("^%s*([^%s]+)")
	if mod_name then
		declared[mod_name] = true
	end
	if prefix ~= "?" and prefix ~= "+" then
		if mod_name then
			required[mod_name] = true
		end
	end
end

-- Crushing Industry depends on PlanetAthos, and Krastorio2-spaced-out depends on Krastorio2.
local indirect_dependencies = {
	["crushing-industry"] = "PlanetAthos",
	["Crystalline-Library"] = "Muria",
	Krastorio2 = "Krastorio2-spaced-out",
}

local runtime_migrations = {}
local migration_files = io.popen("find migrations -maxdepth 1 -type f -name '*.json'")
check(migration_files, "Cannot list migration JSON files")
for path in migration_files:lines() do
	runtime_migrations[path] = read(path)
end
migration_files:close()

local function check_runtime_owner(mod, from)
	local owner = indirect_dependencies[mod]
	check(declared[mod] or owner and declared[owner], from .. " runtime target references undeclared mod " .. mod)
end

for _, kind in ipairs({"items", "fluids"}) do
	for _, pair in ipairs(definitions[kind]) do
		check(type(pair.from) == "string", kind .. " pair has no from")
		check(pair.runtime == nil or pair.runtime == true, pair.from .. " has an invalid runtime value")
		check(not (pair.runtime and pair.migration), pair.from .. " cannot have both runtime and migration")
		check(not (pair.targets and not pair.runtime), pair.from .. " can only declare targets for a runtime pair")
		if pair.targets then
			check(type(pair.targets) == "table" and #pair.targets > 0 and pair.to == nil and pair.target_mod == nil,
				pair.from .. " targets cannot be combined with to or target_mod")
			for _, target in ipairs(pair.targets) do
				check(type(target.to) == "string" and type(target.mod) == "string" and target.mod ~= "",
					pair.from .. " has an invalid runtime target")
				check_runtime_owner(target.mod, pair.from)
				for path, migration in pairs(runtime_migrations) do
					check(not migration:find('"' .. pair.from .. '"', 1, true),
						path .. " must not migrate runtime pair " .. pair.from)
				end
			end
		else
			check(type(pair.to) == "string", pair.from .. " pair has no to")
			check(type(pair.target_mod) == "string" and pair.target_mod ~= "", pair.from .. " has no target_mod")
			if pair.runtime then
				check_runtime_owner(pair.target_mod, pair.from)
				for path, migration in pairs(runtime_migrations) do
					check(not migration:find('"' .. pair.from .. '"', 1, true),
						path .. " must not migrate runtime pair " .. pair.from)
				end
			else
				check(type(pair.migration) == "string" and pair.migration ~= "", pair.from .. " has no migration")
			end
		end
		if kind == "fluids" then
			check(pair.barrels == "retire" or pair.barrels == "drain", pair.from .. " has no barrel policy")
		end
		local owner = indirect_dependencies[pair.target_mod]
		if not pair.runtime then
			check(required[pair.target_mod] or owner and required[owner],
				pair.from .. " targets non-required mod " .. pair.target_mod)
			local migration = read("migrations/" .. pair.migration)
			local entry = '["' .. pair.from .. '", "' .. pair.to .. '"]'
			check(migration:find(entry, 1, true), pair.migration .. " does not rename " .. pair.from .. " to " .. pair.to)
		end
	end
end

local expected_keep = {
	"el_ALK", "el_ceramic", "el_ceramic_1", "fi_ceramic", "fi_rich_powder",
	"ske_graphite", "ske_high_density_structure", "ske_prometheum_plate",
	"graphit", "diamond", "advanced-filter", "photon-processor", "element-882-separate", "raw-matter-6",
	"high-energy-crystal", "platin-plate", "photonen-energy-fluid-mk1", "photonen-energy-fluid-mk2", "omega-alloy",
	"platin-mesh", "promethium-882-science-pack",
	"acidthrower-ammo", "acidworking-science-pack-activation", "aqua-regia", "artificial-lichen-colony",
	"artificial-muriatic-soil", "casting-lead", "casting-lead-pellets", "casting-pickled-copper",
	"casting-pickled-copper-cable", "casting-pickled-iron", "casting-pickled-iron-gear-wheel",
	"casting-pickled-iron-stick", "casting-pickled-steel", "holmium-chloride", "hydrogen-chloride",
	"hydrogen-chloride-explosives", "hydrogen-chloride-from-biter-egg", "hydrogen-chloride-from-spoilage",
	"hydrogen-chloride-lead-battery", "hydrogen-chloride-oxidation", "igrys-acidworking-science-pack-activation-enhanced",
	"inert-acidworking-science-pack", "sulfur-chloride-salt-redox", "toxic-rounds-magazine",
	"heavy-gun-turret", "diesel-engine-unit",
	"ei-sand", "ei-energy-crystal-washing", "ei-sand-faulty-semiconductor", "ei-uranium-hexafluorite", "ei-water",
	"ei-ceramic", "ei-ceramic-steam-assembler", "ei-ceramic-water", "ei-cryodust", "ei-molten-glass",
	"ei-oxygen-difluoride", "ei-semiconductor", "ei-bio-chamber", "ei-cavity", "ei-emtpy-cryo-container",
	"ei-module-base", "ei-battery-lithium", "ei-charged-grenade", "ei-induction-matrix-basic-coil",
	"ei-induction-matrix-basic-solenoid", "ei-insulated-pipe", "ei-module-part", "ei-plutonium-239-fuel",
	"ei-pre-circuit-board", "ei-thorium-232-fuel", "ei-uranium-233-fuel", "ei-uranium-235-fuel",
	"ei-uranium-test-fuel", "ei-bio-matter", "ei-carbon", "ei-cast-neodym-ingot", "ei-condensed-cryodust",
	"fi_refinery_coal", "fi_refinery_kerosene_coal", "fu_carbon_fiber",
}

local expected_esi_chemistry_keep = {
	"ei-hydrogen", "ei-ammonia", "ei-advanced-computer-age-tech", "ei-petroleum-reforming", "ei-protium", "ei-silicon",
	"ei-oxygen-gas", "ei-oxygen-gas-vent", "ei-alien-seed-growing", "ei-bio-nitric-acid", "ei-bio-sludge",
	"ei-dinitrogen-tetroxide", "ei-eu-magnet", "ei-liquid-oxygen", "ei-molten-steel-oxygen", "ei-monosilicon",
	"ei-nitric-acid", "ei-nitrogen-gas", "ei-nitrogen-gas-vent", "ei-bio-carbon-structure", "ei-carbon-structure",
	"ei-gluon-cavity", "ei-liquid-nitrogen", "ei-photon-cavity", "ei-z-boson-cavity", "ei-bio-rocket-fuel",
	"ei-evolved-alien-seed", "ei-carbon-nanotube", "ei-cold-coolant", "ei-nitric-acid-plutonium-239",
	"ei-nitric-acid-thorium-232", "ei-nitric-acid-uranium-233", "ei-nitric-acid-uranium-235",
}

local function decision(name)
	local record = definitions.recipes[name]
	if type(record) == "table" and record.when_mod then
		return record.decision
	end
	return record
end

for _, name in ipairs(expected_keep) do
	check(decision(name) == "keep", name .. " should have a keep decision")
end
for _, name in ipairs({
	"graphit", "diamond", "advanced-filter", "photon-processor", "element-882-separate", "raw-matter-6",
	"high-energy-crystal", "platin-plate", "photonen-energy-fluid-mk1", "photonen-energy-fluid-mk2", "omega-alloy",
	"platin-mesh", "promethium-882-science-pack",
}) do
	if type(definitions.recipes[name]) == "table" then
		local record = definitions.recipes[name]
		check(record.when_mod == "Nexus" and record.decision == "keep",
			name .. " should stay available only with Nexus")
	else
		check(false, name .. " should stay available only with Nexus")
	end
end
for _, name in ipairs(expected_esi_chemistry_keep) do
	check(decision(name) == "keep", name .. " should have a keep decision")
end
check(decision("ei-liquid-ammonia") == "remove", "ei-liquid-ammonia should be removed")
check(definitions.triggers.s1_ammonia_chilled_plate == "confirm", "the ammonia target trigger should be confirmed")

local expected_chemistry_pairs = {
	{"ei-hydrogen-gas", "kr-hydrogen", "Krastorio2"},
	{"ei-oxygen-gas", "kr-oxygen", "Krastorio2"},
	{"ei-nitrogen-gas", "nitrogen", "Paracelsin"},
	{"ei-ammonia-gas", "kr-ammonia", "Krastorio2"},
	{"ei-nitric-acid", "nitric-acid", "Paracelsin"},
	{"ei-uranium-hexafluorite", "uranium-hexafluoride", "Crystalline-Library"},
}
for _, expected in ipairs(expected_chemistry_pairs) do
	local found_to, found_target_mod, found_barrels, found_migration
	for _, pair in ipairs(definitions.fluids) do
		if pair.from == expected[1] then
			found_to = pair.to
			found_target_mod = pair.target_mod
			found_barrels = pair.barrels
			found_migration = pair.migration
		end
	end
	check(found_to == expected[2] and found_target_mod == expected[3], expected[1] .. " has the wrong merge target")
	check(found_barrels == "drain" and found_migration == "merged-esi-chemistry.json",
		expected[1] .. " should drain barrels into the chemistry migration")
end

for _, name in ipairs({"fi_crushed_stone", "ei-landfill-sand", "ei-cast-glass", "ei-crushed-coal"}) do
	local current = decision(name)
	check(type(current) == "table" and current.set, name .. " should have a set decision")
end

local uranium_decision = definitions.recipes["ei-seperate-uranium"]
check(uranium_decision and uranium_decision.when_mod == "exotic-space-industries-razi"
	and uranium_decision.decision and uranium_decision.decision.set,
	"ESI uranium separation should have a guarded set decision")
local uranium_set = uranium_decision.decision.set
check(uranium_set.from.ingredients[1].name == "ei-uranium-hexafluorite"
	and uranium_set.from.ingredients[1].amount == 100
	and uranium_set.from.results[1].name == "ei-uranium-hexafluorite"
	and uranium_set.from.results[1].amount == 99
	and uranium_set.from.results[1].ignored_by_productivity == nil
	and uranium_set.from.results[2].independent_probability == 0.0072
	and uranium_set.from.results[2].always_fresh == true
	and uranium_set.from.results[3].independent_probability == 0.9927,
	"ESI uranium separation should match its upstream form before catalyst fields are added")
check(uranium_set.to.ingredients[1].name == "uranium-hexafluoride"
	and uranium_set.to.ingredients[1].amount == 10
	and uranium_set.to.results[1].shared_probability.min == 0
	and uranium_set.to.results[1].shared_probability.max == 0.007
	and uranium_set.to.results[1].always_fresh == true
	and uranium_set.to.results[2].shared_probability.min == 0.007
	and uranium_set.to.results[2].shared_probability.max == 1
	and uranium_set.to.results[2].always_fresh == true,
	"ESI uranium separation should use Crystalline's ten-unit isotope recipe")

local coal_pairs = {}
for _, pair in ipairs(definitions.items) do
	if pair.from == "ei-crushed-coal" or pair.from == "fi_crushed_coal" then
		coal_pairs[pair.from] = pair
	end
end
local esi_coal_pair = coal_pairs["ei-crushed-coal"]
check(esi_coal_pair and esi_coal_pair.to == "crushed-coal" and esi_coal_pair.target_mod == "crushing-industry"
	and esi_coal_pair.runtime == true and esi_coal_pair.migration == nil,
	"ESI crushed coal should use a runtime pair targeting Crushing Industry coal")
local fi_coal_pair = assert(coal_pairs.fi_crushed_coal, "248k crushed coal pair is missing") --[[@as any]]
check(fi_coal_pair.runtime == true and fi_coal_pair.migration == nil
	and fi_coal_pair.to == nil and fi_coal_pair.target_mod == nil and #fi_coal_pair.targets == 2,
	"248k crushed coal should use an ordered runtime target list")
local fi_coal_targets = {}
for _, target in ipairs(fi_coal_pair.targets) do
	fi_coal_targets[#fi_coal_targets + 1] = {to = target.to, mod = target.mod}
end
check(fi_coal_targets[1].to == "crushed-coal" and fi_coal_targets[1].mod == "crushing-industry"
	and fi_coal_targets[2].to == "ei-crushed-coal"
	and fi_coal_targets[2].mod == "exotic-space-industries-razi",
	"248k crushed coal should fall back to ESI when Crushing Industry coal is unavailable")
local fi_coal_decision = definitions.recipes.fi_crushed_coal
check(fi_coal_decision.when_mod == "248k-Redux" and fi_coal_decision.when_from == "fi_crushed_coal"
	and fi_coal_decision.decision == nil and fi_coal_decision.by_to["ei-crushed-coal"] == "keep",
	"248k crushed coal decisions should depend on the selected target")
local fi_coal_cc_set = fi_coal_decision.by_to["crushed-coal"]
check(fi_coal_cc_set and fi_coal_cc_set.set
	and fi_coal_cc_set.set.from.ingredients[1].amount == 1
	and fi_coal_cc_set.set.from.results[1].amount == 2
	and fi_coal_cc_set.set.to.ingredients[1].amount == 2
	and fi_coal_cc_set.set.to.results[1].name == "crushed-coal"
	and fi_coal_cc_set.set.to.results[1].amount == 3,
	"248k crushed coal should use the reviewed 2-to-3 set only for Crushing Industry coal")
local steel_gear = decision("steel-gear-wheel")
check(type(steel_gear) == "table" and steel_gear.replace == "kr-steel-gear-wheel",
	"steel-gear-wheel should be replaced by K2's recipe")
local ei_glass = decision("ei-glass")
check(type(ei_glass) == "table" and ei_glass.replace == "kr-glass", "ei-glass should be replaced by K2's recipe")
for _, name in ipairs({"empty-fu_hydrogen-barrel", "fu_hydrogen-barrel", "fu_hydrogen-flaring", "fu_hydrogen-outlet",
	"kr-burn-fu_hydrogen", "maraxsis-fluid-void-fu_hydrogen", "usnr_aperture_control_ske_graphite",
	"umr_interface_ei-crushed-coal_recipe", "usnr_aperture_control_steel-gear-wheel"}) do
	check(definitions.recipes[name] == nil, name .. " is a generated recipe and should not need a decision")
end
check(definitions.triggers.ske_gas_giant_platform == "confirm", "ceramic's target trigger should be confirmed")
check(definitions.triggers["graphite-usage"] == "confirm", "graphite's target trigger should be confirmed")
check(definitions.triggers["catalytic-chemical-plant"] == "confirm",
	"Nexus platinum plates should confirm the catalytic chemical plant trigger")
check(definitions.triggers.promethium_plate == "rename", "graphite's source trigger should be renamed")
check(definitions.items[1].stack == "max", "el_ceramic should take the larger stack")
local ei_ceramic
local ei_glass_pair
local steel_gear_pair
for _, pair in ipairs(definitions.items) do
	if pair.from == "ei-ceramic" then ei_ceramic = pair end
	if pair.from == "ei-glass" then ei_glass_pair = pair end
	if pair.from == "steel-gear-wheel" then steel_gear_pair = pair end
end
check(steel_gear_pair and steel_gear_pair.to == "kr-steel-gear-wheel", "the steel gear pair should target K2")
check(ei_ceramic and ei_ceramic.stack == "max", "ESI ceramic should take the largest stack")
check(ei_glass_pair and ei_glass_pair.unlocks["ei-glass"][1] == "kr-glass",
	"ESI glass research should unlock K2 glass")
check(definitions.triggers.s1_sandceramicmesh == "confirm", "the sand target trigger should be confirmed")
check(definitions.triggers["condensing-agricultural-tower"] == "confirm"
	and definitions.triggers["planetaris-compression"] == "confirm", "glass target triggers should be confirmed")
local zirconia = definitions.triggers["zirconia-processing"]
check(zirconia and zirconia.when_mod == "bzzirconium" and zirconia.decision == "confirm",
	"zirconia-processing should be confirmed only with BZ Zirconium")

local expected_nexus_pairs = {
	{ "graphit", "graphite", "PlanetAthos" },
	{ "platin-ore", "platinum-ore", "corrundum" },
	{ "platin-plate", "platinum-plate", "corrundum" },
}
for _, expected in ipairs(expected_nexus_pairs) do
	local found
	for _, pair in ipairs(definitions.items) do
		if pair.from == expected[1] then found = pair end
	end
	check(found and found.to == expected[2] and found.target_mod == expected[3]
		and found.migration == "merged-nexus.json",
		expected[1] .. " should merge into " .. expected[2] .. " with the Nexus migration")
end

local molten_platin = definitions.recipes["molten-platin"]
check(molten_platin and molten_platin.when_mod == "Nexus" and molten_platin.decision
	and molten_platin.decision.set, "molten-platin should have a guarded set decision")
local molten_set = molten_platin.decision.set
check(#molten_set.from.ingredients == 2
	and molten_set.from.ingredients[1].type == "item" and molten_set.from.ingredients[1].name == "platin-ore"
	and molten_set.from.ingredients[1].amount == 5
	and molten_set.from.ingredients[2].type == "item" and molten_set.from.ingredients[2].name == "calcite"
	and molten_set.from.ingredients[2].amount == 1
	and #molten_set.from.results == 1 and molten_set.from.results[1].type == "fluid"
	and molten_set.from.results[1].name == "molten-platin" and molten_set.from.results[1].amount == 50,
	"molten-platin should match the Nexus source recipe before the merge")
check(#molten_set.to.ingredients == 2
	and molten_set.to.ingredients[1].type == "item" and molten_set.to.ingredients[1].name == "platinum-ore"
	and molten_set.to.ingredients[1].amount == 20
	and molten_set.to.ingredients[2].type == "item" and molten_set.to.ingredients[2].name == "calcite"
	and molten_set.to.ingredients[2].amount == 1
	and #molten_set.to.results == 1 and molten_set.to.results[1].type == "fluid"
	and molten_set.to.results[1].name == "molten-platin" and molten_set.to.results[1].amount == 50,
	"molten-platin should take 20 platinum ore per 50 molten platinum")

-- Exited migrations remain byte-for-byte frozen (including the titanium barrel pairs).
local expected_merged = [=[{
  "fluid": [
    ["fu_hydrogen", "kr-hydrogen"],
    ["fu_oxygen", "kr-oxygen"]
  ],
  "item": [
    ["fu_hydrogen-barrel", "kr-hydrogen-barrel"],
    ["fu_oxygen-barrel", "kr-oxygen-barrel"],
    ["fu_hydrogen-titanium-barrel", "kr-hydrogen-titanium-barrel"],
    ["fu_oxygen-titanium-barrel", "kr-oxygen-titanium-barrel"],
    ["el_ceramic", "ceramic"],
    ["fi_crushed_stone", "stone-crushed"],
    ["ske_graphite", "graphite"]
  ]
}
]=]
local expected_shared = [=[{
  "fluid": [
    ["hydrogen-chloride", "kr-hydrogen-chloride"]
  ],
  "item": [
    ["hydrogen-chloride-barrel", "kr-hydrogen-chloride-barrel"],
    ["hydrogen-chloride-titanium-barrel", "kr-hydrogen-chloride-titanium-barrel"]
  ]
}
]=]
check(read("migrations/merged-materials.json") == expected_merged, "merged-materials.json changed")
check(read("migrations/shared-fluids.json") == expected_shared, "shared-fluids.json changed")

local expected_esi = [=[{
  "item": [
    ["steel-gear-wheel", "kr-steel-gear-wheel"],
    ["ei-sand", "kr-sand"],
    ["ei-glass", "kr-glass"],
    ["ei-ceramic", "ceramic"]
  ],
  "recipe": [
    ["steel-gear-wheel", "kr-steel-gear-wheel"],
    ["ei-glass", "kr-glass"],
    ["usnr_aperture_control_steel-gear-wheel", "usnr_aperture_control_kr-steel-gear-wheel"]
  ]
}
]=]
check(read("migrations/merged-esi-materials.json") == expected_esi, "merged-esi-materials.json changed")

local expected_nexus = [=[{
  "item": [
    ["graphit", "graphite"],
    ["platin-ore", "platinum-ore"],
    ["platin-plate", "platinum-plate"]
  ]
}
]=]
check(read("migrations/merged-nexus.json") == expected_nexus, "merged-nexus.json changed")

local expected_chemistry = [=[{
  "fluid": [
    ["ei-hydrogen-gas", "kr-hydrogen"],
    ["ei-oxygen-gas", "kr-oxygen"],
    ["ei-nitrogen-gas", "nitrogen"],
    ["ei-ammonia-gas", "kr-ammonia"],
    ["ei-nitric-acid", "nitric-acid"],
    ["ei-uranium-hexafluorite", "uranium-hexafluoride"]
  ]
}
]=]
check(read("migrations/merged-esi-chemistry.json") == expected_chemistry,
	"merged-esi-chemistry.json should rename only the five fluids")

local merges = require("prototypes.compatibility.common.merges.init")
local logs = {}
rawset(_G, "log", function(line)
	logs[#logs + 1] = line
end)

local function separation_recipe(input_amount, without_fresh)
	local uranium_235 = {type = "item", name = "uranium-235", amount = 1, independent_probability = 0.0072,
		always_fresh = not without_fresh and true or nil}
	local uranium_238 = {type = "item", name = "uranium-238", amount = 1, independent_probability = 0.9927,
		always_fresh = not without_fresh and true or nil}
	return {
		type = "recipe",
		name = "ei-seperate-uranium",
		allow_productivity = true,
		energy_required = 8,
		ingredients = {{type = "fluid", name = "ei-uranium-hexafluorite", amount = input_amount or 100}},
		results = {
			{type = "fluid", name = "ei-uranium-hexafluorite", amount = 99},
			uranium_235,
			uranium_238,
		},
	}
end

local function apply_uranium_merge(input_amount, without_fresh)
	logs = {}
	rawset(_G, "mods", { ["exotic-space-industries-razi"] = "1.1.3" })
	local raw = {
		fluid = {
			["ei-uranium-hexafluorite"] = {name = "ei-uranium-hexafluorite"},
			["uranium-hexafluoride"] = {name = "uranium-hexafluoride"},
		},
		item = {},
		recipe = { ["ei-seperate-uranium"] = separation_recipe(input_amount, without_fresh) },
		technology = {},
	}
	rawset(_G, "data", {raw = raw, extend = function(_, prototypes)
		for _, prototype in ipairs(prototypes) do
			raw[prototype.type] = raw[prototype.type] or {}
			raw[prototype.type][prototype.name] = prototype
		end
	end})
	merges.data_final_fixes()
	return raw.recipe["ei-seperate-uranium"]
end

local converted_separation = apply_uranium_merge()
check(converted_separation.ingredients[1].name == "uranium-hexafluoride"
	and converted_separation.ingredients[1].amount == 10
	and #converted_separation.results == 2
	and converted_separation.results[1].shared_probability.max == 0.007
	and converted_separation.results[1].always_fresh == true
	and converted_separation.results[2].shared_probability.min == 0.007
	and converted_separation.results[2].always_fresh == true
	and converted_separation.energy_required == 8,
	"a matching ESI uranium separation recipe should be set to Crystalline's recipe")
local applied_set = false
for _, line in ipairs(logs) do
	if line:find("set recipe ei-seperate-uranium", 1, true) then applied_set = true end
	check(not line:find("set.to references active from", 1, true),
		"Crystalline's target recipe should not reference the active ESI fluid source")
end
check(applied_set, "the matching ESI uranium separation set should be logged")

converted_separation = apply_uranium_merge(101)
check(converted_separation.ingredients[1].name == "uranium-hexafluoride"
	and converted_separation.ingredients[1].amount == 101
	and converted_separation.results[1].name == "uranium-hexafluoride"
	and converted_separation.results[1].amount == 99,
	"a differently shaped ESI uranium separation recipe should only follow the fluid rename")
local skipped_set = false
for _, line in ipairs(logs) do
	if line:find("set.from does not match", 1, true) then skipped_set = true end
	check(not line:find("set recipe ei-seperate-uranium", 1, true),
		"a mismatched ESI uranium separation set should not be applied")
end
check(skipped_set, "a mismatched ESI uranium separation set should be reported")

converted_separation = apply_uranium_merge(nil, true)
check(converted_separation.ingredients[1].name == "uranium-hexafluoride"
	and converted_separation.ingredients[1].amount == 100
	and converted_separation.results[1].name == "uranium-hexafluoride"
	and converted_separation.results[1].amount == 99
	and converted_separation.results[2].always_fresh == nil
	and converted_separation.results[3].always_fresh == nil,
	"an ESI uranium separation recipe without always_fresh should only follow the fluid rename")
skipped_set = false
for _, line in ipairs(logs) do
	if line:find("set.from does not match", 1, true) then skipped_set = true end
	check(not line:find("set recipe ei-seperate-uranium", 1, true),
		"an ESI recipe without always_fresh should not get the Crystalline target form")
end
check(skipped_set, "missing always_fresh metadata should be reported as a set.from mismatch")

print("test_merges_definitions: ok")
