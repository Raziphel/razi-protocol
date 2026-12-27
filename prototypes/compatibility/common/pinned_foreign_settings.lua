local pinned_foreign_settings = {}

-- Startup settings of the Arcanyx family (Arcanyx, IridescentIndustry, Voidcraft), Balack, Nulla and Crushing Industry
-- (which PlanetAthos requires) whose default or opt-in value rewrites vanilla, Krastorio 2 or Space Age progression, or
-- removes what Razi Protocol relies on, of Science Tab, whose recipe scan fails on items without a subgroup, of Space
-- Route Overlay, whose hidden library setting lets Razi draw the final
-- route definitions last, of Rigor Module (which Planet Crucible requires) whose default would push the
-- recipe count past the engine limit, of Renai Transportation, whose parts Ribbonia needs, of Yuoki Industries Railway,
-- whose default weakens the vanilla locomotive, of omni, whose signals are named after its authors, and of UMR, whose
-- second crafting machine gets +200 % productivity across every recipe category by default and whose bulk recipes copy
-- recipes past the resource loop fixes, and of Khemia, whose update steps disagree between normal loads and mod updates.
-- Each is pinned and hidden; a missing mod or setting is skipped.
-- Settings where only the default changes and the player keeps the choice are in default_only_bool_settings.
local pinned_bool_settings = {
	-- Default true: IridescentIndustry makes nuclear-power require s6x-mythril, which sits behind
	-- planet-discovery-arcanyx and umbra-discovery. Nuclear power, Cerys, K2 fusion and spidertron would move to the
	-- last system, and nuclear-reactor / uranium-fuel-cell would need mythril plates.
	["s6x-arcanyx-mythril-nuclear"] = false,
	-- Opt-in: strips surface_conditions from every recipe of the pack and from the crusher and captive biter spawner.
	["s6x-location-unlock"] = false,
	-- Opt-in: puts prismite on Nauvis and adds mythril or prismite to low-density-structure, space-platform-foundation
	-- and the starter pack, so early Space Age recipes would need Arcanyx ore.
	["s6x-prismite-on-nauvis"] = false,
	-- Default true: redefines the ten Planetaris refined concrete tiles (new layer, mined into vanilla-named colored
	-- concrete instead of the planetaris-* items) and adds a second set of colored concrete recipes and dyes.
	["s6x-colored-concrete"] = false,
	-- Default true: Balack removes the armoured biters' own nest from the map generator and hides the armoured biters
	-- (or, with the nest setting off, takes them out of the vanilla nests). Razi Protocol places that nest on Hyarion
	-- and, on the wider steps of the enemy homes, Panglia and Crucible
	-- (prototypes/compatibility/ArmouredBiters/armoured_biters.lua), which
	-- would then have no enemies at all. With false the nest stays; switching
	-- it off by name keeps it off Nauvis.
	["bm-armored-biters-override"] = false,
	-- Default true: Nulla adds robotic-science-pack to the price and prerequisites of follower-robot-count-5, which is
	-- first-system research; it would wait for Nulla's discovery in Vespera. The other two Nulla science settings only
	-- touch research that is already behind Vespera (promethium-science-pack, research-productivity) and stay on.
	["nulla-vanila-science"] = false,
	-- Default true: with Krastorio 2 present, Crushing Industry replaces the K2 sand and glass recipes: kr-glass is
	-- hidden in favour of its own glass recipe, and the kr-sand recipe loses its unlock in kr-stone-processing to the
	-- Crushing Industry sand recipe. Off, the K2 recipes stay (this needs the glass setting below off as well).
	["crushing-industry-k2"] = false,
	-- Default true: Crushing Industry adds glass to lab, chemical-plant, solar-panel, laser-turret, the rail signals,
	-- small-lamp and others. With the K2 replacement off the added glass becomes kr-glass beside the kr-glass that K2
	-- already has in small-lamp, and the game refuses to load (duplicate ingredient); with it on, the K2 glass recipe
	-- is replaced.
	["crushing-industry-glass"] = false,
	-- Default true: optical-fiber is made from the Crushing Industry glass and added to advanced-circuit. PlanetAthos
	-- and Muluna read this setting and expect the item, which does not exist without glass.
	["crushing-industry-optical-fiber"] = false,
	-- Default true: Crushing Industry adds the crushed ores. Off, with nulls-k2so-crushing-industry-ratios on, Null's
	-- K2SO Tweaks 2.3.2 still builds recipes and icons from them
	-- (k2so-tweaks/patches/mods/crushing-industry-ratios.lua:43-58) and the load stops at an assert
	-- (k2so-tweaks/util/graphics.lua:30).
	["crushing-industry-ore"] = true,
	-- Default true: swaps the concrete item for a concrete-mix fluid in 36 recipes (K2 kr-fusion-reactor and
	-- kr-crush-concrete, nuclear-reactor, rocket-silo, centrifuge, cargo-landing-pad, rail ramps, the Planetaris
	-- concretes and others), moves them to fluid crafting and takes them out of hand crafting.
	["crushing-industry-concrete-mix"] = false,
	-- Default true: the vanilla crusher gets a base effect of +12.5 % quality and +25 % productivity and four
	-- quality-module-2 in its recipe (crushing-industry base-data-updates.lua:17-20). Asteroid chunks and their
	-- crushed products then come out with quality on every platform, and quality items block ordinary belts,
	-- filters and recipes. The productivity and the faster crusher of the same mod stay.
	["crushing-industry-space-crusher-quality"] = false,
	-- Default true: with BZ Tin, Crushing Industry adds tin ore to carbonic asteroid crushing (5) and advanced carbonic
	-- crushing (3) and hides BZ Tin's own metallic-asteroid-crushing-tin (crushing-industry prototypes/compat/
	-- bz-ores-updates.lua:32-59). Platforms built before BZ have no outlet for the new product and stall. Off, the
	-- vanilla recipes keep their products and tin comes from BZ Tin's separate recipe.
	["crushing-industry-bztin-space"] = false,
	-- Default true: the same with BZ Carbon: flake graphite in carbonic crushing, rough diamond in advanced carbonic
	-- crushing, and BZ Carbon's alternative-carbonic-asteroid-crushing hidden (bz-ores-updates.lua:63-78).
	["crushing-industry-bzcarbon-space"] = false,
	-- Default false: Rigor Module copies every recipe with a chance among its products into hidden
	-- <recipe>__rigor_module_mod__<N> variants, one per rigor step (25 776 copies of 395 recipes in the full pack), and
	-- the game stops at 65 535 recipes ("Reached id limit for recipe"). In compatibility mode only the vanilla recipes
	-- (next setting) and the recipes that Planet Crucible and Muluna whitelist get copies, so rigor modules keep
	-- working on those and the other recipes are left alone.
	["rigor-module-compatibility-mode"] = true,
	-- Default true: keeps the vanilla and Space Age recipes (uranium processing, scrap recycling, yumako and jellynut
	-- processing, bacteria, asteroid crushing and reprocessing) among those that get rigor copies in compatibility mode.
	["rigor-module-compatibility-mode-include-vanilla"] = true,
	-- Default false: Voidcraft machines and recipes can be built and run anywhere, including on space platforms, where
	-- they make fuel, asteroid chunks, foundation and ores of every planet from nothing, and void-fuel returns 12 MJ for
	-- 2.5 MJ of electricity. With true the machines and all voidcrafting recipes need magic = 100, which only Arcanyx has.
	["s6x-arcanyx-voidcraft"] = true,
	-- Default true: Ribbonia (renai-updates.lua) rewrites the recipes and technologies of the Renai Transportation
	-- throwers, bounce plates, primer plates and train ramps without checking that they exist. With any of these three
	-- off the game does not start ("attempt to index field 'PrimerBouncePlate' (a nil value)").
	["RTThrowersSetting"] = true,
	["RTBounceSetting"] = true,
	["RTTrainRampSetting"] = true,
	-- Smart_Inserters 2.1.0: range, diagonal and offset technologies stay off so vectors work from the start on
	-- Lignumis; long inserters and their power use stay enabled. Belt chasing stays on; false disables it for every inserter.
	["si-disable-inserters-consumption"] = false,
	["si-disable-long-inserters"] = false,
	["si-range-technologies"] = false,
	["si-diagonal-technologies"] = false,
	["si-offset-technologies"] = false,
	["si-inserters-chase-belt-items"] = true,
	-- Default true: zircon is used in the stone furnace and other early recipes. False moves its use until after logistic
	-- science (bzzirconium/zirconium-recipe-updates.lua:32-34).
	["bzzirconium-early"] = false,
	-- Default true: Exotic Space Industries stops every assembler, furnace, lab, silo and drill of the pack that more than
	-- four beacons reach (exotic-space-industries-razi/scripts/control/beacon_overload.lua:4-23, 95-104).
	["ei-beacon-overload"] = false,
	-- Default true: Gaia freezes as its author designed (exotic-space-industries-razi/prototypes/alien_structures/gaia-planet.lua:16-18).
	["ei-gaia-freezing"] = true,
	-- RSC makes every stage non-minable immediately after placement when enabled, so the site cannot be dismantled for
	-- its stage materials (Rocket-Silo-Construction/control.lua:217, 377).
	["rsc-st-not-removable-site"] = true,
	-- Default true: Vehicle Wagon 2 only checks its maximum vehicle weight when this is on (script/makeGlobalMaps.lua:21-22).
	-- The spider weight workaround in prototypes/fixes/VehicleWagon2/no_item_spiders.lua would
	-- stop excluding vehicles without an item if that check were disabled; loading one of those
	-- vehicles crashes in VehicleWagon2/script/getVehicleItem.lua:19.
	["vehicle-wagon-use-custom-weights"] = true,
	-- Default true: Yuoki Industries Railway cuts the vanilla locomotive to 900 kW and speed 0.9 so that its own
	-- engines look stronger (yi_railway settings.lua:3-8, data-updates.lua:3-19). Razi Protocol balances the vanilla and
	-- Krastorio 2 locomotive itself, so the cut is pinned off.
	["yir_vanilla_loco_nerf"] = false,
	-- Default true: omni adds four virtual signals named after its authors and their channel, with joke descriptions
	-- (omni/settings.lua:11-17, data.lua:1). Pinned off.
	["omni-signals"] = false,
	-- SRO 0.3.13's hidden setting suppresses its own draw, so Razi renders its final route definitions last. Earlier
	-- versions lack the setting and are skipped by this module.
	["SRO-use-as-library-deep"] = true,
	-- Default true: UMR gives umr_crafting_entity_2 every recipe category (412 with the recommended mods) with +200 %
	-- base productivity. That also affects recipes that forbid productivity (K2 matter conversion, recycling) and recipes
	-- meant to have no machine (cerys-no-machine), so forward and reverse recipes can make items from nothing. Off, the
	-- machine keeps its six categories, and Tenebris copies inherit the categories of their base machine.
	["umr_crafting_all_categories"] = false,
	-- Default true: Science Tab 1.14.2 reads the result item's subgroup in data-final-fixes.lua:32-55 and fails to load
	-- when a recipe result has no subgroup. Razi places science packs itself (prototypes/compatibility/science-tab/science_tab.lua).
	["science-tab-move-by-name"] = false,
	-- Opt-in: Arig hides its hyper belts (compat/disable-hyper-belts.lua) and does not make kr-hyper-loader
	-- (compat/krastorio2-so.lua:115). xy-k2so-enhancements-nulls-fork still makes the Krastorio 2 superior belts from
	-- them (updates/planetaris.lua:18-23), and the hyper belt keeps the next_upgrade set in
	-- prototypes/fixes/xy-k2so-enhancements-nulls-fork/upgrade_chain.lua, which the game refuses on a hidden item.
	["disable-hyper-belts"] = false,
}

-- These recipes are left untouched by BZ. bypass() is global in each mod's data-util.lua, so the last loaded mod
-- provides the function and its recipe list applies to all six (bzlead/data-util.lua:110; bztitanium/data-util.lua:110;
-- bztin/data-util.lua:110; bzzirconium/data-util.lua:110; bzcarbon/data-util.lua:110; bzsilicon/data-util.lua:110).
-- For scrap-recycling, BZ sets independent_probability on existing shared_probability
-- (bzcarbon/data-util.lua:1181; bzlead/lead-recipe-updates.lua:8-12; bztin/tin-recipe-updates.lua:13-15;
-- bzcarbon/carbon-recipe-updates.lua:53-55).
-- The casting recipes follow the iron pipes they make: bzlead would cast both from molten lead (lead-recipe-updates.lua:21-22).
local bz_recipe_bypass = "pipe,pipe-to-ground,casting-pipe,casting-pipe-to-ground,electronic-circuit,advanced-circuit,processing-unit,steel-plate,space-platform-foundation,sulfuric-acid,plastic-bar,scrap-recycling"

-- Default "ii": IridescentIndustry deletes the Krastorio 2 air purifier, pollution filter and air cleaning recipes
-- and hides the kr-air-purification technology. "kr" keeps Krastorio 2 and adds no second purifier ("both" would).
local pinned_string_settings = {
	["s6x-ii-krastorio-overlap-tech"] = "kr",
	-- Default "equal" gives every inserter a reach of 3; "inserter" caps each at its own reach
	-- (Smart_Inserters/scripts/inserter_functions.lua:433-459).
	["si-range-adder"] = "inserter",
	-- Default "lubricated" gives every AAI loader a hidden tank and an on_tick lubricant check
	-- (aai-loaders/prototypes/phase-1/combined/loaders.lua:468-470, scripts/loader.lua:456-458). "expensive" drops both;
	-- the loaders that stay take electricity like the Krastorio 2 loaders (prototypes/compatibility/aai-loaders/planet_tiers.lua).
	["aai-loaders-mode"] = "expensive",
	["bzlead-recipe-bypass"] = bz_recipe_bypass,
	["bztitanium-recipe-bypass"] = bz_recipe_bypass,
	["bztin-recipe-bypass"] = bz_recipe_bypass,
	["bzzirconium-recipe-bypass"] = bz_recipe_bypass,
	["bzcarbon-recipe-bypass"] = bz_recipe_bypass,
	["bzsilicon-recipe-bypass"] = bz_recipe_bypass,
	-- Default "Disabled": 10, 100 or 1000 copy almost every visible recipe into umr_crafting_entity_2_<N>x__<recipe>
	-- for the second UMR plant (umrFixed/data-final-fixes.lua:741-837). A copy is the recipe as it was when UMR ran,
	-- with allow_productivity = true (:811), so the resource loop fixes, which find recipes by name, miss its 10 000 to
	-- 13 000 copies. With the full set, 10 and 100 do not load: copies of recipes that other mods change later keep a
	-- main product they no longer make or a duplicate ingredient.
	["umr_modded_crafting_recipes"] = "Disabled",
}

-- Default 90: Bradythehuman's Promethium Belts move 90 items/s, the speed of the Krastorio 2 superior belt that comes
-- long before promethium (biological-machines-promethium-belts/settings.lua:17-21). The last tier is pinned to the
-- fastest allowed value, 120.
local pinned_int_settings = {
	["promethium-belt-speed"] = 120,
	-- Khemia 0.3.9 stores these steps in locals and reads settings only in on_init and on_configuration_changed
	-- (alchemy-khemia/control.lua:6-24,111-136). After a normal load it uses its code values, so a server after a mod
	-- update can disagree with a joining client. These values match its code. Remove this pin when Khemia reads settings
	-- on every load.
	["glyph-step"] = 100,
	["blimp-step"] = 5,
	["brine-visual-step"] = 15,
	["zone-step"] = 10,
	["hanger-step"] = 5,
	["telepad-step"] = 10,
	["brine-step"] = 60,
	["crane-step"] = 5,
}

-- The stage power draw is 150 MW times this multiplier (Rocket-Silo-Construction/prototypes/entities.lua:7).
-- The cost multiplier applies to ingredients of stages 2, 4, 5 and 6
-- (Rocket-Silo-Construction/prototypes/recipe.lua:93-123, 269-276).
local pinned_double_settings = {
	["rsc-st-power-mp"] = 0.5,
	["rsc-st-cost-mp"] = 1,
}

-- Crushing Industry's coal setting replaces coal in recipes at crushing-industry_0.6.9/base-data-updates.lua:83-94.
-- Keep it visible and change only its default so a saved player choice still wins.
-- Nexus 1.4.0: with nexus-limit-frame-in-hand-only (per player, off by default, Nexus/settings.lua:10-15) the limit
-- frame shows only while the player holds a zero-point energy engine core; otherwise it stays on screen all game.
local default_only_bool_settings = {
	["crushing-industry-coal"] = false,
	["nexus-limit-frame-in-hand-only"] = true,
	-- Default false: 248k Redux shares KI channels across surfaces; one KI core feeds modules to beacons on every planet
	-- and platform (248k-Redux/scripts/electronic/el_ki_script.lua:414-422). With true, a beacon takes modules only from a
	-- core on its own surface. The setting stays visible, so the map admin can switch it.
	["el_ki_same_surface"] = true,
	-- Default true: Real Smoke 1.0.22 puts smoke on every death near a player, and its skip list has no asteroid
	-- (real-smoke/control.lua:166-184), so every asteroid shot near a platform leaves black smoke in space. Off by
	-- default; the player can still turn it on.
	["real-smoke-events"] = false,
	-- Default false: without it a rifle loses 63 to 82% of its bullets, they fly past the target between two ticks, and
	-- hits nothing next to the player. With it every shot hits, the range is 25 instead of 30
	-- (Krastorio2/prototypes/updates/base/weapons-realistic.lua:610-621).
	["kr-realistic-weapons-auto-aim"] = true,
}

-- Big-Monsters 2.2.1: changing either per-player camera setting ends the game with a non-recoverable error. The handler
-- of on_runtime_mod_setting_changed reads ic_draggable_camera and ic_camera_size, names that do not exist (the settings
-- are bm_*: control.lua:49-56, settings.lua:365,373), so the settings never worked either. They are hidden: every
-- player keeps the defaults and the handler never runs.
local hidden_settings = {
	{ "bool-setting", "bm_draggable_camera" },
	{ "int-setting", "bm_camera_size" },
}

function pinned_foreign_settings.settings_final_fixes()
	local adjust_maraxsis = data.raw["bool-setting"] and data.raw["bool-setting"]["adjust-maraxsis"]

	if adjust_maraxsis then
		adjust_maraxsis.default_value = false
		adjust_maraxsis.forced_value = false
		adjust_maraxsis.hidden = true
	end

	for name, value in pairs(pinned_bool_settings) do
		local setting = data.raw["bool-setting"] and data.raw["bool-setting"][name]
		if setting then
			setting.default_value = value
			setting.forced_value = value
			setting.hidden = true
		end
	end

	-- Krastorio 2 2.1.4 enables kr-loaders by default (settings.lua:18). With AAI Loaders present, Razi keeps only the
	-- K2 loaders (prototypes/compatibility/aai-loaders/planet_tiers.lua), and migrations/aai-loaders-to-krastorio.json
	-- converts AAI loaders in every save to kr-*; without K2 loaders those saves would point to missing prototypes.
	if mods and mods["aai-loaders"] then
		local kr_loaders = data.raw["bool-setting"] and data.raw["bool-setting"]["kr-loaders"]
		if kr_loaders then
			kr_loaders.default_value = true
			kr_loaders.forced_value = true
			kr_loaders.hidden = true
		end
	end

	for name, value in pairs(pinned_string_settings) do
		local setting = data.raw["string-setting"] and data.raw["string-setting"][name]
		if setting then
			setting.default_value = value
			setting.allowed_values = { value }
			setting.hidden = true
		end
	end

	for name, value in pairs(pinned_int_settings) do
		local setting = data.raw["int-setting"] and data.raw["int-setting"][name]
		if setting then
			setting.default_value = value
			setting.allowed_values = { value }
			setting.hidden = true
		end
	end

	for name, value in pairs(pinned_double_settings) do
		local setting = data.raw["double-setting"] and data.raw["double-setting"][name]
		if setting then
			setting.default_value = value
			setting.allowed_values = { value }
			setting.hidden = true
		end
	end

	for name, value in pairs(default_only_bool_settings) do
		local setting = data.raw["bool-setting"] and data.raw["bool-setting"][name]
		if setting then
			setting.default_value = value
		end
	end

	for _, entry in ipairs(hidden_settings) do
		local setting = data.raw[entry[1]] and data.raw[entry[1]][entry[2]]
		if setting then
			setting.hidden = true
		end
	end
end

return pinned_foreign_settings
