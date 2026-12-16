-- planet-ferrum_0.1.6/control.lua:207-210 resets technology effects on every configuration change.
-- Igrys_1.5.41/Scripts/Control/EnrichedRecipeEnable.lua:1-18 restores enriched recipes; remove when Ferrum stops resetting effects on configuration changes.
local igrys_enriched = {}

local technology_name = "igrys-science-enriching"
local enriched_category = "igrys-enriched-science-pack"

function igrys_enriched.on_configuration_changed()
	if not (script.active_mods["planet-ferrum"] and script.active_mods["Igrys"]) then
		return
	end

	local changed_count = 0
	for _, force in pairs(game.forces) do
		local technology = force.technologies[technology_name]
		if technology and technology.researched then
			for recipe_name, recipe in pairs(force.recipes) do
				if recipe.prototype.has_category(enriched_category) then
					local base_name = string.sub(recipe_name, 7, #recipe_name - 9)
					local base_recipe = force.recipes[base_name]
					if base_recipe and (recipe.enabled ~= base_recipe.enabled
						or recipe.productivity_bonus ~= base_recipe.productivity_bonus) then
						recipe.enabled = base_recipe.enabled
						recipe.productivity_bonus = base_recipe.productivity_bonus
						changed_count = changed_count + 1
					end
				end
			end
		end
	end

	if changed_count > 0 then
		log(("razi-protocol: %d Igrys enriched recipes restored after Ferrum reset technology effects"):format(changed_count))
	end
end

return igrys_enriched
