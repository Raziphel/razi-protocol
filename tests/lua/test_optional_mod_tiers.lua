-- Keep every optional dependency classified and marked in the guide.
-- Run from the mod root with Lua 5.2.
local function check(ok, message)
	if not ok then
		error(message, 2)
	end
end

local function read_file(path)
	local file = io.open(path, "r")
	if not file then return nil end
	local content = file:read("*a")
	file:close()
	return content
end

local tiers = {
	["248k-Redux"] = { tier = "in the chapters", file = "prototypes/compatibility/248k-Redux/chapter_gates.lua" },
	["exotic-space-industries-razi"] = { tier = "in the chapters", file = "prototypes/compatibility/exotic-space-industries-razi/chapter_gates.lua" },
	["lignumis"] = { tier = "in the chapters", file = "prototypes/industry/cards/lab_cards.lua" },
	["terrapalus-updated"] = { tier = "in the chapters", file = "prototypes/world/systems/world_roster.lua" },
	["shchierbin"] = { tier = "in the chapters", file = "prototypes/world/systems/world_roster.lua" },

	["bzlead"] = { tier = "patched", file = "prototypes/compatibility/bzlead/asteroid_iron.lua" },
	["bztitanium"] = { tier = "patched", file = "prototypes/compatibility/common/pinned_foreign_settings.lua" },
	["bztin"] = { tier = "patched", file = "prototypes/compatibility/bztin/fulgora_scrap_tin.lua" },
	["bzzirconium"] = { tier = "patched", file = "prototypes/compatibility/bzzirconium/zircon_from_sand.lua" },
	["bzcarbon"] = { tier = "patched", file = "prototypes/compatibility/bzcarbon/vulcanus_diamond.lua" },
	["bzsilicon"] = { tier = "patched", file = "prototypes/compatibility/common/bz_vanilla_recipes.lua" },
	["aai-industry"] = { tier = "patched", file = "prototypes/fixes/aai-industry/burner_only_science_packs.lua" },
	["moon-eneas"] = { tier = "patched", file = "prototypes/fixes/moon-eneas/eneas_gantry.lua" },
	["Solar-Halo"] = { tier = "patched", file = "prototypes/compatibility/Solar-Halo/solar_halo.lua" },
	["nuclear-steps"] = { tier = "patched", file = "prototypes/compatibility/nuclear-steps/impossible_discoveries.lua" },
	["omni"] = { tier = "patched", file = "prototypes/compatibility/omni/omni.lua" },
	["Abacayba_Moon_of_Nauvis"] = { tier = "patched", file = "prototypes/world/systems/abacayba_integration.lua" },
	["Fulgora_Replicators"] = { tier = "patched", file = "prototypes/compatibility/Fulgora_Replicators/fulgora_replicators.lua" },
	["upgraded-rocket-turrets"] = { tier = "patched", file = "prototypes/fixes/upgraded-rocket-turrets/mk4_upgrade.lua" },
	["Rocket-Silo-Construction"] = { tier = "patched", file = "prototypes/compatibility/Rocket-Silo-Construction/stage_ingredients.lua" },
	["aai-signal-transmission"] = { tier = "patched", file = "prototypes/compatibility/aai-signal-transmission/aai_signal_partnerships.lua" },
	["Quality-Asteroids-Expanded"] = { tier = "patched", file = "prototypes/world/asteroids/quality_asteroids.lua" },
	["frozeta-nuclear-winter"] = { tier = "patched", file = "prototypes/fixes/common/hidden_prerequisites.lua" },
	["LithiumBattery"] = { tier = "patched", file = "prototypes/fixes/LithiumBattery/lithium_battery.lua" },
	["CircularColliderLab"] = { tier = "patched", file = "prototypes/industry/cards/system_card_laboratories.lua" },
	["long_stack_inserter"] = { tier = "patched", file = "prototypes/balance/common/prototype_identity.lua" },
	["VehicleWagon2"] = { tier = "patched", file = "prototypes/compatibility/VehicleWagon2/winch.lua" },
	["Aircraft-space-age"] = { tier = "patched", file = "prototypes/fixes/Aircraft-space-age/vehicle_fuel.lua" },
	["heavy-trucks"] = { tier = "patched", file = "prototypes/compatibility/heavy-trucks-autopilot/swim_water.lua" },
	["Noxys_Swimming-Updated"] = { tier = "patched", file = "prototypes/compatibility/heavy-trucks-autopilot/swim_water.lua" },
	["yi_railway"] = { tier = "patched", file = "prototypes/compatibility/yi_railway/surface_conditions.lua" },
	["z_yira_yuokirails"] = { tier = "patched", file = "prototypes/compatibility/yi_railway/surface_conditions.lua" },
	["z_yira_american"] = { tier = "patched", file = "prototypes/compatibility/yi_railway/surface_conditions.lua" },
	["z_yira_UP"] = { tier = "patched", file = "prototypes/compatibility/yi_railway/surface_conditions.lua" },
	["real-smoke"] = { tier = "patched", file = "prototypes/compatibility/common/pinned_foreign_settings.lua" },
	["space-route-overlay"] = { tier = "patched", file = "prototypes/compatibility/space-route-overlay/danger_definitions.lua" },

	["informatron"] = { tier = "unchanged" },
	["razi-protocol-ru"] = { tier = "unchanged" },
	["razi-protocol-uk"] = { tier = "unchanged" },
	["Construction_Drones_Forked"] = { tier = "unchanged" },
	["RPGsystem"] = { tier = "unchanged" },
	["rubia-minus-memes"] = { tier = "unchanged" },
	["StatsGui"] = { tier = "unchanged" },
	["EvoFilter"] = { tier = "unchanged" },
	["shield-projector"] = { tier = "unchanged" },
	["LogisticTrainNetwork"] = { tier = "unchanged" },
	["LTN_Combinator_Modernized"] = { tier = "unchanged" },
	["LtnManager"] = { tier = "unchanged" },
	["NapalmArtillery"] = { tier = "unchanged" },
	["squeak-through-2"] = { tier = "unchanged" },
	["robot_attrition"] = { tier = "unchanged" },
	["better-victory-screen"] = { tier = "unchanged" },
	["assembler-group"] = { tier = "unchanged" },
	["AutoDeconstruct"] = { tier = "unchanged" },
	["chemistry-tab"] = { tier = "unchanged" },
	["factoryplanner"] = { tier = "unchanged" },
	["FNEI"] = { tier = "unchanged" },
	["snouz-big-solar-panel"] = { tier = "unchanged" },
	["snouz_better_substation"] = { tier = "unchanged" },
	["se-space-trains"] = { tier = "unchanged" },
	["snouz_better_asteroid_collector"] = { tier = "unchanged" },
	["snouz_long_electric_gun_turret"] = { tier = "unchanged" },
	["biological-machines-warp-drive"] = { tier = "unchanged" },
	["LargerLamps-2_0"] = { tier = "unchanged" },
	["pollution-detector"] = { tier = "unchanged" },
	["TwoMoreTurrets"] = { tier = "unchanged" },
	["elevated-pipes"] = { tier = "unchanged" },
	["maglev-straightaways"] = { tier = "unchanged" },
	["Tenebris_plants_retexture-Updated"] = { tier = "unchanged" },
	["factory-palette"] = { tier = "unchanged" },
	["belt-draw"] = { tier = "unchanged" },
	["real-steam"] = { tier = "unchanged" },
	["real-rain"] = { tier = "unchanged" },
	["real-wind"] = { tier = "unchanged" },
}

local info = assert(read_file("info.json"), "could not read info.json")
local dependency_block = info:match('"dependencies"%s*:%s*(%b[])')
check(dependency_block, "info.json has no dependencies array")

local optional_mods = {}
for entry in dependency_block:gmatch('"([^"]+)"') do
	local name = entry:match("^%?%s+([^%s]+)")
	if name then optional_mods[name] = true end
end

local valid_tiers = {
	["in the chapters"] = true,
	patched = true,
	unchanged = true,
}

for id, tier in pairs(tiers) do
	check(optional_mods[id], id .. " is in the tier table but is not an optional dependency in info.json; update the test table")
	check(valid_tiers[tier.tier], id .. " has an unknown tier in the test table; fix the test table")
	local file_path = tier["file"]
	if tier.tier == "unchanged" then
		check(not file_path, id .. " is unchanged but has an evidence file in the test table; fix the test table")
	else
		check(file_path, id .. " needs an evidence file in the test table")
		if file_path then
			local evidence = io.open(file_path, "r")
			check(evidence, id .. " tier evidence is missing at " .. file_path .. "; fix the test table")
			if evidence then evidence:close() end
		end
	end
end

for id in pairs(optional_mods) do
	check(tiers[id], id .. " is an optional dependency missing from the tier table; add it to the test table")
end

local guide = assert(read_file("docs/guide.md"), "could not read docs/guide.md")
local section_start = guide:find("## Optional mods", 1, true)
check(section_start, "docs/guide.md has no Optional mods section; restore it")
local after_section = guide:find("\n## ", section_start + 1, true)
local section = guide:sub(section_start, after_section and after_section - 1 or #guide)

local marker_tiers = {
	["(in the chapters)"] = "in the chapters",
	["(patched)"] = "patched",
	["(unchanged)"] = "unchanged",
	["(patched, heavy on graphics)"] = "patched",
	["(unchanged, heavy on graphics)"] = "unchanged",
}

local guide_occurrences = {}
for line in section:gmatch("[^\r\n]+") do
	if line:match("^%* %*%*") then
		local _, comment_count = line:gsub("<!%-%- mods:", "")
		local comment = line:match("<!%-%- mods:%s*(.-)%s*%-%->")
		local ids_for_message = {}
		if comment then
			for id in comment:gmatch("%S+") do
				ids_for_message[#ids_for_message + 1] = id
			end
		end
		local item_label = #ids_for_message > 0 and table.concat(ids_for_message, " ") or line:sub(1, 50)
		check(comment_count == 1, "guide item " .. item_label .. " must have exactly one mods comment; fix the guide")
		check(comment and comment ~= "", "guide item " .. line:sub(1, 50) .. " has an empty or malformed mods comment; fix the guide")
		local comment_start = line:find("<!-- mods:", 1, true)
		check(line:sub(comment_start):match("^<!%-%- mods:.-%-%->%s*$"), "mods comment for " .. item_label .. " must end the guide item; fix the guide")

		local title, after_title = line:match("^%* %*%*(.-)%*%*(.*)$")
		check(title and title ~= "", "guide item has no bold title; fix the guide")
		local marker = after_title and after_title:match("^%s*(%b())")
		local guide_tier = marker_tiers[marker]
		check(guide_tier, "guide item " .. item_label .. " needs exactly one supported tier marker after its first title; fix the guide")

		local marker_count = 0
		for candidate in line:gmatch("%b()") do
			if marker_tiers[candidate] then marker_count = marker_count + 1 end
		end
		check(marker_count == 1, "guide item " .. item_label .. " must have exactly one tier marker; fix the guide")

		local id_count = 0
		for id in comment:gmatch("%S+") do
			id_count = id_count + 1
			check(optional_mods[id], id .. " in the guide is not an optional dependency in info.json; fix the guide")
			local tier = tiers[id]
			check(tier, id .. " in the guide is missing from the tier table; add it to the test table")
			check(tier.tier == guide_tier, id .. " has a different tier in the guide and test table; fix the guide or test table")
			guide_occurrences[id] = (guide_occurrences[id] or 0) + 1
		end
		check(id_count > 0, "guide item " .. title .. " has no mod IDs; fix the guide")
	end
end

for id in pairs(optional_mods) do
	check(guide_occurrences[id] == 1, id .. " must appear in exactly one guide mods comment; fix the guide")
end

print("test_optional_mod_tiers: ok")
