-- Difficulty level: from here until Razi's data-final-fixes.lua puts them back, a few numeric settings of Muluna and Rubia have the
-- value of the level for the data-updates.lua and data-final-fixes.lua of those mods (the saved settings are not changed). Normal and
-- Custom write nothing.
require("prototypes.difficulty.foreign_difficulty_settings").apply()

require "prototypes.world.systems.calidus"
require("prototypes.world.systems.bellicos").data()
require "prototypes.world.systems.eneas"
require "prototypes.world.systems.solaris"
require "prototypes.world.systems.nyxaris"
require "prototypes.world.systems.vibrant"
require "prototypes.world.systems.beetlejuice"
require "prototypes.world.systems.linox"
require "prototypes.world.systems.deep_space"
require("prototypes.fixes.common.k2so_tweaks").data()
require "prototypes.world.systems.seven_systems"
require "prototypes.world.asteroids.asteroid_belts"
require "prototypes.technology.load"
require "prototypes.technology.systems.asteroid_belts"

require("prototypes.ui.dyson_stages")
require("prototypes.ui.journal")
require("prototypes.industry.great_projects").data()
require("prototypes.compatibility.orbital-cannon.orbital_catapult").data()

-- omni: its research is split in three and its science pack, synthesis and cloning recipes work only on OMNI. In the
-- data stage, before the mods that copy recipes in their later stages.
require("prototypes.compatibility.omni.omni").data()

-- With bz-tabula-rasa, asteroid crushing temporarily uses lead-ore for Crushing Industry.
-- data-updates restores the original results. The K2 kr-silicon recipe is also restored,
-- and recipes are marked for BZ's recycling rebuild.
require("prototypes.compatibility.common.bz_vanilla_recipes").data()
require("prototypes.compatibility.bzcarbon.graphite_recycling").data()

-- The last loaded mod owns molten-lead; restore Muria's recipe before later stages replace its hydrogen.
require("prototypes.compatibility.nuclear-steps.molten_lead_recipe").data()
-- Before quality makes the recycling recipes in data-updates.
require("prototypes.fixes.planetaris-arig.lead_expansion_bolt").data()

-- Factorio runs every data.lua before any data-updates.lua. Razi Protocol requires PlanetAthos, so Athos's
-- data-updates.lua runs before ours, and its recursive GetAllDescendants cannot walk a cyclic prerequisite graph.
-- Break the cycles Athos owns (or the two known bootstrap loops) now, after our technologies are registered.
require("prototypes.fixes.PlanetAthos.athos_cycle_guard").repair("before-athos-data-updates")
-- bzcarbon makes a loop through the Nexus diamond-processing in its data-updates, after the guard above has run.
require("prototypes.fixes.PlanetAthos.bzcarbon_diamond_cycle").data()

-- nexus-bosses loads before Nexus, which lists it as an optional dependency, and so before us. Its prototypes must see our
-- final enemies and the final technologies of Nexus: the last step of our data-final-fixes makes them, and this mod-data
-- tells its own data-final-fixes not to.
if mods["nexus-bosses"] then
  data:extend({{type = "mod-data", name = "nexus-bosses-late", data = {mod = "razi-protocol"}}})
end
