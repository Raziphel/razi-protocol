-- Save lifecycle: what runs when a game starts and when mods or their versions change.
local entities = require("scripts.events.entities")
local difficulty_save_settings = require("scripts.difficulty.save_settings")
local aai_dry_loaders = require("scripts.compatibility.aai-loaders.dry_loaders")
local runtime_merges = require("scripts.migration.runtime_merges")
local razi_prepared_2x = require("scripts.migration.prepared_2x")
local removed_mods = require("scripts.migration.removed_mods")
local returned_technologies = require("scripts.migration.returned_technologies")
local moshine_raw_data = require("scripts.migration.moshine_raw_data")
local bztin_separation = require("scripts.compatibility.bztin.separation_recipes")
local igrys_enriched = require("scripts.compatibility.planet-ferrum.igrys_enriched")
local enemy_surfaces = require("scripts.enemies.surfaces")
local start_area = require("scripts.world.start_area")
local nauvis_resources = require("scripts.world.nauvis_resources")
local razi_journal = require("scripts.journal.journal")
local search_names = require("scripts.journal.search_names")
local platform_projects = require("scripts.projects.platform_projects")
local deep_expedition = require("scripts.convergence.deep_space_expedition")
local spoiler_fog = require("scripts.journal.spoiler_fog")
local convergence = require("scripts.convergence.convergence")
local victory_guard = require("scripts.convergence.victory_guard")
local nexus_technology_visibility = require("scripts.compatibility.Nexus.technology_visibility")
local eneas_starting_shelter = require("scripts.compatibility.moon-eneas.starting_shelter")

local lifecycle = {}

-- The Journal reads research and the state of the force; its own tables in
-- storage are created here and in the handlers that need them, never in on_load.
local function prepare_journal_state()
	victory_guard.prepare()
	spoiler_fog.sync_all()
	spoiler_fog.defer_all()
	convergence.restore_pending()
	-- Other mods may restore their win triggers during a save migration.
	victory_guard.enforce()
end

local function start_journal()
	for _, force in pairs(game.forces) do
		platform_projects.snapshot(force)
	end
	deep_expedition.observe_connected()
	razi_journal.initialize_chapter_completions()
	razi_journal.sync_all()
end

function lifecycle.register(events)
	events:on_init(difficulty_save_settings.on_init)
	events:on_init(runtime_merges.on_init)
	events:on_init(prepare_journal_state)
	events:on_init(entities.check_existing_transceivers)
	-- Surfaces that exist already get the switched-off nests of their planet for their new chunks.
	events:on_init(enemy_surfaces.apply)
	events:on_init(start_area.on_init)
	events:on_init(nauvis_resources.apply)
	events:on_init(start_journal)
	-- Eneas sets the starting items on init and at every configuration change; the Krastorio 2 shelter is put back after it.
	events:on_init(eneas_starting_shelter.restore)
	events:on_event(defines.events.on_surface_created, start_area.on_surface_created)
	events:on_configuration_changed(function(event)
		difficulty_save_settings.on_configuration_changed(event)
		aai_dry_loaders.on_configuration_changed(event)
		runtime_merges.on_configuration_changed(event)
		prepare_journal_state()
		entities.check_existing_transceivers()
		enemy_surfaces.apply()
		-- Zero-frequency entries stop BZ's ore_fix from restoring moved resources in new Nauvis chunks (bztitanium/control-util.lua:193-215).
		local nauvis_changed = false
		for _, name in ipairs(nauvis_resources.apply()) do
			if name == "nauvis" then nauvis_changed = true end
		end
		removed_mods.on_configuration_changed(event, nauvis_changed)
		returned_technologies.on_configuration_changed()
		moshine_raw_data.on_configuration_changed()
		-- Ferrum resets unlock effects after earlier mods restore their scripted recipe state.
		igrys_enriched.on_configuration_changed()
		bztin_separation.restore_all()
		for _, force in pairs(game.forces) do
			platform_projects.snapshot(force)
		end
		deep_expedition.observe_connected()
		nexus_technology_visibility.repair(event)
		eneas_starting_shelter.restore()
		razi_prepared_2x.on_configuration_changed(event)
		-- Names may have changed with the mods; the journal asks again when drawn.
		search_names.reset()
		razi_journal.initialize_chapter_completions()
		razi_journal.sync_all()
	end)
end

return lifecycle
