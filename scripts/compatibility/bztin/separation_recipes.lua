-- Recipes that BZ Tin switches on and off by name although they are not its own.
--
-- BZ Tin replaces the self-recycling of its alloys by a separation recipe once "alloy-separation" is researched
-- (bztin 2.1.16, control.lua:23-44). It takes every recipe X of the game that has an X-separation: before the research
-- it enables X and disables X-separation, after it the other way round, on every reset of technology effects and when
-- the technology is researched. Krastorio 2 has such a pair of its own, kr-water and kr-water-separation, so a force
-- with kr-advanced-chemistry lost the electrolysis of water, or after alloy-separation the water from hydrogen and
-- oxygen. Planet Ferrum resets the effects at every configuration change (control.lua:207-209).
--
-- The separation recipes of BZ Tin have the subgroup "alloy-separation" (alloy-separation.lua:17). Any other pair goes
-- back to what the prototype and the researched technologies give. Razi loads after BZ Tin, so its handlers run after.
--
-- Remove this module when BZ Tin goes over its own recipes only.

local separation_recipes = {}

local MOD = "bztin"
local TECHNOLOGY = "alloy-separation"
local OWN_SUBGROUP = "alloy-separation"
local SUFFIX = "-separation"

-- Recipe -> technologies that unlock it, for the recipes of the foreign pairs. Built on first use: prototypes do not
-- change in a session, so nothing is kept in storage.
---@type table<string, string[]>?
local unlocks

---@return table<string, string[]>
local function foreign_recipes()
	if unlocks then
		return unlocks
	end
	---@type table<string, string[]>
	local found = {}
	for name, recipe in pairs(prototypes.recipe) do
		if name:sub(-#SUFFIX) == SUFFIX and recipe.subgroup.name ~= OWN_SUBGROUP then
			local base = name:sub(1, -#SUFFIX - 1)
			if prototypes.recipe[base] then
				found[name] = {}
				found[base] = {}
			end
		end
	end
	for technology_name, technology in pairs(prototypes.technology) do
		for _, effect in pairs(technology.effects or {}) do
			if effect.type == "unlock-recipe" and found[effect.recipe] then
				table.insert(found[effect.recipe], technology_name)
			end
		end
	end
	unlocks = found
	return found
end

---@param force LuaForce
function separation_recipes.restore(force)
	if not (script.active_mods[MOD] and force.technologies[TECHNOLOGY]) then
		return
	end
	for name, technologies in pairs(foreign_recipes()) do
		local recipe = force.recipes[name]
		-- A recipe that neither its prototype nor a technology enables belongs to the script of its mod.
		if recipe and (recipe.prototype.enabled or #technologies > 0) then
			local enabled = recipe.prototype.enabled
			for _, technology in ipairs(technologies) do
				enabled = enabled or force.technologies[technology].researched
			end
			if recipe.enabled ~= enabled then
				recipe.enabled = enabled
				log("razi-protocol: bztin: " .. name .. " of " .. force.name .. " is "
					.. (enabled and "enabled" or "disabled") .. " again")
			end
		end
	end
end

function separation_recipes.restore_all()
	for _, force in pairs(game.forces) do
		separation_recipes.restore(force)
	end
end

---@param event EventData.on_research_finished
function separation_recipes.on_research(event)
	if event.research.name == TECHNOLOGY then
		separation_recipes.restore(event.research.force)
	end
end

return separation_recipes
