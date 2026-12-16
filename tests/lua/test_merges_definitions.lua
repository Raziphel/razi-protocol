---@diagnostic disable: need-check-nil, undefined-field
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

local function check_runtime_owner(mod, from)
	local owner = indirect_dependencies[mod]
	check(declared[mod] or owner and declared[owner], from .. " runtime target references undeclared mod " .. mod)
end

for _, kind in ipairs({"items", "fluids"}) do
	for _, pair in ipairs(definitions[kind]) do
		check(type(pair.from) == "string", kind .. " pair has no from")
		check(pair.runtime == nil and pair.targets == nil, pair.from .. " pair cannot define runtime chain fields")
		check(type(pair.to) == "string", pair.from .. " pair has no to")
		check(type(pair.target_mod) == "string" and pair.target_mod ~= "", pair.from .. " has no target_mod")
		if kind == "fluids" then
			check(pair.barrels == "retire" or pair.barrels == "drain", pair.from .. " has no barrel policy")
		end
		local owner = indirect_dependencies[pair.target_mod]
		check(required[pair.target_mod] or owner and required[owner],
			pair.from .. " targets non-required mod " .. pair.target_mod)
		check(type(pair.migration) == "string" and pair.migration ~= "", pair.from .. " has no migration")
		local migration = read("migrations/" .. pair.migration)
		local entry = '["' .. pair.from .. '", "' .. pair.to .. '"]'
		check(migration:find(entry, 1, true), pair.migration .. " does not rename " .. pair.from .. " to " .. pair.to)
	end
end

for _, chain in ipairs(definitions.chains) do
	check(chain.kind == "items" or chain.kind == "fluids", "a chain has an invalid kind")
	check(type(chain.members) == "table" and #chain.members > 1, "a chain needs at least two ordered members")
	local seen = {}
	for _, member in ipairs(chain.members) do
		check(type(member.name) == "string" and member.name ~= "", "a chain member has no name")
		check(type(member.mod) == "string" and member.mod ~= "", member.name .. " has no owner")
		check_runtime_owner(member.mod, member.name)
		check(not seen[member.name], member.name .. " appears twice in one chain")
		seen[member.name] = true
	end
end

local expected_keep = {
	"el_ALK", "el_ceramic", "el_ceramic_1", "fi_ceramic", "fi_rich_powder",
	"fi_plutonium239", "fi_uranium233", "fi_thorium232",
	"fu_gold_ingot", "fu_gold_plate", "fu_lead_ingot", "fu_lead_plate", "fu_neodym_ingot", "fu_neodym_plate",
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
	"ei-sand", "ei-energy-crystal-washing", "ei-sand-faulty-semiconductor", "ei-uranium-hexafluorite", "ei-water",
	"ei-ceramic", "ei-ceramic-steam-assembler", "ei-ceramic-water", "ei-cryodust", "ei-molten-glass",
	"ei-oxygen-difluoride", "ei-semiconductor", "ei-bio-chamber", "ei-cavity", "ei-emtpy-cryo-container",
	"ei-module-base", "ei-battery-lithium", "ei-charged-grenade", "ei-induction-matrix-basic-coil",
	"ei-induction-matrix-basic-solenoid", "ei-insulated-pipe", "ei-module-part", "ei-plutonium-239-fuel",
	"ei-pre-circuit-board", "ei-thorium-232-fuel", "ei-uranium-233-fuel", "ei-uranium-235-fuel",
	"ei-uranium-test-fuel", "ei-bio-matter", "ei-carbon", "ei-cast-neodym-ingot", "ei-condensed-cryodust",
	"fi_flourite", "fi_strong_acid", "fi_refinery_coal", "fi_refinery_kerosene_coal", "fu_carbon_fiber",
	"fi_purify_copper", "fi_purify_iron", "fi_purify_stone", "fi_purify_uranium", "fi_solution",
	"fu_extract_stone", "fu_space_probe_ore", "gr_circuit",
	"fu_energy_crystal", "fu_exchanger_1", "fu_exchanger_2", "fu_exchanger_3", "fu_exchanger_4",
	"fu_heat_lead", "fu_laser_card", "fu_lead_molten", "fu_materials_magnet", "fu_materials_magnet_card",
	"fu_plasma_card", "fu_stelerator_1", "fu_stelerator_2", "fu_stelerator_2_neutron", "fu_stelerator_3",
	"fu_stelerator_3_neutron", "fu_tokamak_1", "fu_tokamak_2", "gr_magnet", "gr_plasma_cube",
	"fu_activator_2", "fu_activator_4_recipe", "fu_fusion_card_4", "fu_hydrogen",
}

local expected_esi_chemistry_keep = {
	"ei-hydrogen", "ei-advanced-computer-age-tech", "ei-petroleum-reforming", "ei-protium", "ei-silicon",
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
local fluid_recipe_groups = {
	{from = "fi_strong_acid", kind = "fluids", names = {
		"fi_purify_copper", "fi_purify_iron", "fi_purify_stone", "fi_purify_uranium", "fi_solution",
		"fu_extract_stone", "fu_space_probe_ore", "gr_circuit",
	}},
	{from = "fu_lead_fluid_cold", kind = "fluids", names = {
		"fu_energy_crystal", "fu_exchanger_1", "fu_exchanger_2", "fu_exchanger_3", "fu_exchanger_4",
		"fu_heat_lead", "fu_laser_card", "fu_lead_molten", "fu_materials_magnet", "fu_materials_magnet_card",
		"fu_plasma_card", "fu_stelerator_1", "fu_stelerator_2", "fu_stelerator_2_neutron", "fu_stelerator_3",
		"fu_stelerator_3_neutron", "fu_tokamak_1", "fu_tokamak_2", "gr_magnet", "gr_plasma_cube",
	}},
	{from = "fu_tritium", kind = "fluids", names = {
		"fu_activator_2", "fu_activator_4_recipe", "fu_fusion_card_4", "fu_hydrogen",
	}},
}
for _, group in ipairs(fluid_recipe_groups) do
	for _, name in ipairs(group.names) do
		local record = definitions.recipes[name]
		check(record.when_mod == "248k-Redux" and record.when_from == group.from and record.when_kind == group.kind
			and record.decision == "keep", name .. " should be kept only for its active fluid chain")
	end
end
local strong_acid_recipe = definitions.recipes.fi_strong_acid
check(strong_acid_recipe.when_mod == "248k-Redux" and strong_acid_recipe.when_from == "fi_flourite"
	and strong_acid_recipe.when_kind == "items" and strong_acid_recipe.decision == "keep",
	"fi_strong_acid should stay when its fluorite input is merged")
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
local ei_ammonia = decision("ei-ammonia")
check(type(ei_ammonia) == "table" and ei_ammonia.replace == "kr-ammonia",
	"ei-ammonia should be replaced by K2's ammonia recipe")
local ei_ammonia_pair
for _, pair in ipairs(definitions.fluids) do
	if pair.from == "ei-ammonia-gas" then
		ei_ammonia_pair = pair
	end
end
check(ei_ammonia_pair and ei_ammonia_pair.unlocks and ei_ammonia_pair.unlocks["ei-ammonia"]
	and ei_ammonia_pair.unlocks["ei-ammonia"][1] == "kr-ammonia",
	"ESI ammonia research should unlock the merged K2 recipe")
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

local coal_chain
for _, chain in ipairs(definitions.chains) do
	if chain.kind == "items" and chain.members[1].name == "crushed-coal" then
		coal_chain = chain
	end
end
check(coal_chain and #coal_chain.members == 3
	and coal_chain.members[1].name == "crushed-coal" and coal_chain.members[1].mod == "crushing-industry"
	and coal_chain.members[2].name == "ei-crushed-coal"
	and coal_chain.members[2].mod == "exotic-space-industries-razi"
	and coal_chain.members[3].name == "fi_crushed_coal" and coal_chain.members[3].mod == "248k-Redux",
	"crushed coal should use the ordered CI, ESI, 248k owner chain")
local ci_holder = coal_chain.members[1].holder
local esi_holder = coal_chain.members[2].holder
local fi_holder = coal_chain.members[3].holder
check(ci_holder.stack_size == 200 and ci_holder.fuel_categories[1] == "chemical"
	and ci_holder.fuel_value == "3.2MJ" and ci_holder.weight == 2000,
	"Crushing Industry holder data should preserve the final stack, fuel and weight values")
check(esi_holder.stack_size == 100 and esi_holder.fuel_categories[1] == "chemical"
	and esi_holder.fuel_value == "2MJ" and esi_holder.weight == nil,
	"ESI holder data should preserve its fuel properties without adding weight")
check(fi_holder.stack_size == 100 and fi_holder.weight == 2000
	and fi_holder.fuel_categories == nil and fi_holder.fuel_value == nil,
	"248k holder data should preserve its weight and remain non-fuel")
for _, pair in ipairs(definitions.items) do
	check(pair.from ~= "ei-crushed-coal" and pair.from ~= "fi_crushed_coal",
		"crushed coal should be defined as one chain instead of runtime pairs")
end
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

local fluorite_chain
for _, chain in ipairs(definitions.chains) do
	if chain.kind == "items" and chain.members[1].name == "ei-fluorite" then
		fluorite_chain = chain
	end
end
check(fluorite_chain and #fluorite_chain.members == 2
	and fluorite_chain.members[1].name == "ei-fluorite"
	and fluorite_chain.members[1].mod == "exotic-space-industries-razi"
	and fluorite_chain.members[2].name == "fi_flourite"
	and fluorite_chain.members[2].mod == "248k-Redux",
	"fluorite sediment should use the ordered ESI, 248k owner chain")
local ei_fluorite_holder = fluorite_chain.members[1].holder
local fi_fluorite_holder = fluorite_chain.members[2].holder
check(ei_fluorite_holder.stack_size == 100 and ei_fluorite_holder.weight == nil,
	"ESI fluorite holder data should preserve its stack size without adding weight")
check(fi_fluorite_holder.stack_size == 50 and fi_fluorite_holder.weight == 2000,
	"248k fluorite holder data should preserve its stack size and weight")
for _, pair in ipairs(definitions.items) do
	check(pair.from ~= "ei-fluorite" and pair.from ~= "fi_flourite",
		"fluorite sediment should be defined as one chain instead of runtime pairs")
end
local plutonium_238_chain
for _, chain in ipairs(definitions.chains) do
	if chain.kind == "items" and chain.members[1].name == "plutonium-238" then
		plutonium_238_chain = chain
	end
end
check(plutonium_238_chain and #plutonium_238_chain.members == 2
	and plutonium_238_chain.members[1].name == "plutonium-238"
	and plutonium_238_chain.members[1].mod == "Cerys-Moon-of-Fulgora"
	and plutonium_238_chain.members[2].name == "ske_plutonium_238"
	and plutonium_238_chain.members[2].mod == "skewer_shattered_planet",
	"plutonium-238 should use the ordered Cerys, Skewer item chain")
local cerys_plutonium_238_holder = plutonium_238_chain.members[1].holder
local skewer_plutonium_238_holder = plutonium_238_chain.members[2].holder
check(cerys_plutonium_238_holder.stack_size == 200 and cerys_plutonium_238_holder.weight == 10000,
	"Cerys plutonium-238 holder data should match its stack in the pack and source weight")
check(skewer_plutonium_238_holder.stack_size == 100 and skewer_plutonium_238_holder.weight == 50000,
	"Skewer plutonium-238 holder data should match its source stack and weight")
for _, pair in ipairs(definitions.items) do
	check(pair.from ~= "plutonium-238" and pair.from ~= "ske_plutonium_238",
		"plutonium-238 should be defined as one chain instead of runtime pairs")
end
for _, name in ipairs({"ske_plutonium_238", "ske_plutonium_238_fluid", "ske_plutonium_238_reform"}) do
	local record = definitions.recipes[name]
	check(record and record.when_mod == "skewer_shattered_planet" and record.when_from == "ske_plutonium_238"
		and record.when_kind == "items" and record.decision == "keep",
		name .. " should stay when the plutonium-238 item chain is active")
end

local expected_isotope_chains = {
	{
		first = "plutonium-239",
		members = {
			{"plutonium-239", "Cerys-Moon-of-Fulgora", 200, 10000},
			{"ei-plutonium-239", "exotic-space-industries-razi", 100, nil},
			{"fi_plutonium239", "248k-Redux", 20, 50000},
		},
	},
	{
		first = "ei-uranium-233",
		members = {
			{"ei-uranium-233", "exotic-space-industries-razi", 100, nil},
			{"fi_uranium233", "248k-Redux", 20, 50000},
		},
	},
	{
		first = "ei-thorium-232",
		members = {
			{"ei-thorium-232", "exotic-space-industries-razi", 100, nil},
			{"fi_thorium232", "248k-Redux", 20, 50000},
		},
	},
}
for _, expected in ipairs(expected_isotope_chains) do
	local chain
	for _, candidate in ipairs(definitions.chains) do
		if candidate.kind == "items" and candidate.members[1].name == expected.first then
			chain = candidate
		end
	end
	check(chain and #chain.members == #expected.members, expected.first .. " should have its ordered isotope chain")
	for index, member in ipairs(expected.members) do
		local actual = chain.members[index]
		check(actual.name == member[1] and actual.mod == member[2], expected.first .. " has the wrong owner at " .. index)
		check(actual.holder and actual.holder.stack_size == member[3] and actual.holder.weight == member[4],
			actual.name .. " should preserve its pack holder properties")
		check(actual.mod ~= "skewer_shattered_planet", actual.name .. " should not make Skewer part of the chain")
	end
end

local expected_isotope_keeps = {
	{"fi_plutonium239", "248k-Redux", "fi_plutonium239"},
	{"fi_uranium233", "248k-Redux", "fi_uranium233"},
	{"fi_thorium232", "248k-Redux", "fi_thorium232"},
	{"ei-charged-neutron-container-pt239", "exotic-space-industries-razi", "ei-plutonium-239"},
	{"ei-fission-tech-pt239", "exotic-space-industries-razi", "ei-plutonium-239"},
	{"ei-nitric-acid-plutonium-239-centrifuging", "exotic-space-industries-razi", "ei-plutonium-239"},
	{"ei-nitric-acid-uranium-235-centrifuging", "exotic-space-industries-razi", "ei-plutonium-239"},
	{"fi_advanced_fuel", "248k-Redux", "fi_plutonium239"},
	{"fi_atomic_bomb", "248k-Redux", "fi_plutonium239"},
	{"fi_pure_fuel", "248k-Redux", "fi_plutonium239"},
	{"fi_basic_thorium_fuel", "248k-Redux", "fi_thorium232"},
	{"fi_advanced_thorium_fuel", "248k-Redux", "fi_uranium233"},
}
for _, expected in ipairs(expected_isotope_keeps) do
	local record = definitions.recipes[expected[1]]
	check(record and record.when_mod == expected[2] and record.when_from == expected[3]
		and record.when_kind == "items" and record.decision == "keep",
		expected[1] .. " should stay when its isotope is merged")
end
local iron_purification = definitions.recipes.fi_purify_iron
check(iron_purification and iron_purification.when_mod == "248k-Redux"
	and iron_purification.when_from == "fi_strong_acid" and iron_purification.when_kind == "fluids"
	and iron_purification.decision == "keep",
	"fi_purify_iron should stay under its fluid-chain decision while it also makes 248k thorium-232")

local function parse_cfg_sections(text)
	local sections = {}
	local current
	for line in text:gmatch("([^\r\n]+)") do
		local section = line:match("^%[([^%]]+)%]%s*$")
		if section then
			current = {}
			sections[section] = current
		elseif current and not line:match("^%s*;") then
			local key, value = line:match("^([^=]+)=(.*)$")
			if key then
				current[key] = value
			end
		end
	end
	return sections
end

local en_sections = parse_cfg_sections(read("locale/en/distinct-names.cfg"))
local ru_sections = parse_cfg_sections(read("locale/ru/distinct-names.cfg"))
check(en_sections["item-name"]
	and en_sections["item-name"].ske_plutonium_239 == "Plutonium-239 clump"
	and en_sections["item-name"].ske_uranium_233 == "Uranium-233 clump"
	and not (en_sections["entity-name"] and (en_sections["entity-name"].ske_plutonium_239
		or en_sections["entity-name"].ske_uranium_233)),
	"Skewer plutonium-239 and uranium-233 should have distinct English names in [item-name]")
check(ru_sections["item-name"]
	and ru_sections["item-name"].ske_plutonium_239 == "Кусок плутония-239"
	and ru_sections["item-name"].ske_uranium_233 == "Кусок урана-233"
	and not (ru_sections["entity-name"] and (ru_sections["entity-name"].ske_plutonium_239
		or ru_sections["entity-name"].ske_uranium_233)),
	"Skewer isotope names in [item-name] should use the Russian word used for its tiny pieces")

local collisions = read("tests/load/name-collisions.txt")
check(not collisions:find("item:fi_plutonium239", 1, true)
	and not collisions:find("item:fi_uranium233", 1, true)
	and not collisions:find("item:ei-thorium-232", 1, true)
	and not collisions:find("The same isotope names across mods", 1, true)
	and not collisions:find("The same substance in Exotic Space Industries", 1, true),
	"resolved isotope names should no longer be accepted collisions")

local ei_glass = decision("ei-glass")
check(type(ei_glass) == "table" and ei_glass.replace == "kr-glass", "ei-glass should be replaced by K2's recipe")
for _, name in ipairs({"empty-fu_hydrogen-barrel", "fu_hydrogen-barrel", "fu_hydrogen-flaring", "fu_hydrogen-outlet",
	"kr-burn-fu_hydrogen", "maraxsis-fluid-void-fu_hydrogen", "usnr_aperture_control_ske_graphite",
	"umr_interface_ei-crushed-coal_recipe"}) do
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
check(steel_gear_pair == nil, "steel-gear-wheel should not be merged")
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
    ["ei-sand", "kr-sand"],
    ["ei-glass", "kr-glass"],
    ["ei-ceramic", "ceramic"]
  ],
  "recipe": [
    ["ei-glass", "kr-glass"]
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
