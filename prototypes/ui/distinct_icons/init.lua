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
local final_icons = require("prototypes.ui.distinct_icons.final_icons")
local final_icons_alt = require("prototypes.ui.distinct_icons.final_icons_alt")
local queue_icons = require("prototypes.ui.distinct_icons.queue_icons.init")
local grenade_technologies = require("prototypes.ui.distinct_icons.grenade_technologies")
local nexus_crusher = require("prototypes.ui.distinct_icons.nexus_crusher")
local productivity_cube = require("prototypes.ui.distinct_icons.productivity_cube")
local author_marks = require("prototypes.ui.distinct_icons.author_marks")
local igrys_enhanced = require("prototypes.ui.distinct_icons.igrys_enhanced")
local entity_looks = require("prototypes.ui.distinct_icons.entity_looks")

-- The approved table owns these prototypes; discard older per-mod rules for them.
local owned = {}
for _, record in ipairs(final_icons.records) do
	owned[record.type .. "\0" .. record.name] = true
end
for _, record in ipairs(queue_icons) do
	owned[record.type .. "\0" .. record.name] = true
end
for _, module in ipairs({terrapalus, exotic_space_industries, thrusters, skewer_shattered_planet, void_processing}) do
	local kept = {}
	for _, rule in ipairs(module.rules) do
		if not owned[rule.type .. "\0" .. rule.name] then
			kept[#kept + 1] = rule
		end
	end
	module.rules = kept
end

function M.data_updates()
	terrapalus.data_updates()
	exotic_space_industries.data_updates()
	thrusters.data_updates()
	skewer_shattered_planet.data_updates()
	void_processing.data_updates()
	grenade_technologies.data_updates()
end

---@param records DistinctIconRecord[]
---@param wanted_type boolean
---@return DistinctIconRecord[]
local function records_of_type(records, wanted_type)
	local selected = {}
	for _, record in ipairs(records) do
		if (record.type == "technology") == wanted_type then
			selected[#selected + 1] = record
		end
	end
	return selected
end

function M.data_final_fixes_technologies()
	final_icons.apply(records_of_type(final_icons.records, true), final_icons_alt)
	final_icons.apply(records_of_type(queue_icons, true))
	productivity_cube.data_final_fixes()
end

function M.data_final_fixes()
	final_icons.apply(records_of_type(final_icons.records, false), final_icons_alt)
	final_icons.apply(records_of_type(queue_icons, false))
	entity_looks.data_final_fixes()
	author_marks.data_final_fixes()
	igrys_enhanced.data_final_fixes()
	nexus_crusher.data_final_fixes()
	derived.data_final_fixes()
end

return M
