-- Distinct icons separate items that share artwork by their authors' choice for this modpack's crafting lists.
-- This runs in data-updates because USNR and Rabbasca's E.A.R.S. copies read item icons before razi's data-final-fixes.
-- The final-fixes pass updates recycling and macerating recipes built from the old item icons.
local M = {}

local terrapalus = require("prototypes.ui.distinct_icons.terrapalus")
local exotic_space_industries = require("prototypes.ui.distinct_icons.exotic_space_industries")
local thrusters = require("prototypes.ui.distinct_icons.thrusters")
local skewer_shattered_planet = require("prototypes.ui.distinct_icons.skewer_shattered_planet")
local void_processing = require("prototypes.ui.distinct_icons.void_processing")
local derived = require("prototypes.ui.distinct_icons.derived")

function M.data_updates()
	terrapalus.data_updates()
	exotic_space_industries.data_updates()
	thrusters.data_updates()
	skewer_shattered_planet.data_updates()
	void_processing.data_updates()
end

function M.data_final_fixes()
	derived.data_final_fixes()
end

return M
