local resources = require("__razi-protocol__.lib.nauvis_resources")
local nauvis_resources = require("__razi-protocol__.scripts.world.nauvis_resources")

local replacements = {
	{recipe = "razi-zircon-from-sand", technology = "zirconia-processing", trigger_item = "kr-sand"},
	{recipe = "razi-graphite-from-coke", technology = "graphite-processing", trigger_item = "kr-coke"},
	{recipe = "razi-mineral-water", technology = "kr-mineral-water-gathering"},
}

local function entity_settings(map_gen_settings)
	return map_gen_settings and map_gen_settings.autoplace_settings
		and map_gen_settings.autoplace_settings.entity and map_gen_settings.autoplace_settings.entity.settings or {}
end

local function is_on_any_planet(resource_name)
	for _, planet in pairs(prototypes.space_location or {}) do
		local settings = planet.map_gen_settings
		local controls = settings and settings.autoplace_controls
		if controls and controls[resource_name] ~= nil then
			return true
		end
		if entity_settings(settings)[resource_name] ~= nil then
			return true
		end
	end
	return false
end

local function unlocks(technology, recipe_name)
	for _, effect in pairs(technology.effects or {}) do
		if effect.type == "unlock-recipe" and effect.recipe == recipe_name then
			return true
		end
	end
	return false
end

local function is_moved(entry)
	return resources.is_moved(entry, script.active_mods, prototypes.entity, prototypes.recipe)
end

return function(runner)
	runner.test("Nauvis keeps only the allowed resources", function()
		local nauvis = prototypes.space_location and prototypes.space_location.nauvis
		runner.assert(nauvis, "no space location Nauvis")
		if not nauvis then return end

		local settings = nauvis.map_gen_settings
		runner.assert(settings, "Nauvis has no map generation settings")
		if not settings then return end

		local allowed = {}
		for _, name in ipairs(resources.kept) do
			allowed[name] = true
		end
		for _, entry in ipairs(resources.moved) do
			if not is_moved(entry) then
				allowed[entry.name] = true
			end
		end

		local unexpected = {}
		local checked = 0
		for name, setting in pairs(entity_settings(settings)) do
			local prototype = prototypes.entity[name]
			local frequency = type(setting) == "table" and setting.frequency or nil
			if prototype and prototype.type == "resource" and frequency ~= 0 then
				checked = checked + 1
				if not allowed[name] then
					unexpected[#unexpected + 1] = name
				end
			end
		end
		table.sort(unexpected)
		runner.assert(checked > 0, "Nauvis has no resource autoplace settings")
		runner.assert(#unexpected == 0, "Nauvis has unallowed resources: " .. table.concat(unexpected, ", "))
	end)

	runner.test("Moved resources are gone from Nauvis", function()
		local nauvis = prototypes.space_location and prototypes.space_location.nauvis
		runner.assert(nauvis, "no space location Nauvis")
		if not nauvis then return end

		local settings = nauvis.map_gen_settings
		runner.assert(settings, "Nauvis has no map generation settings")
		if not settings then return end

		local entities = entity_settings(settings)
		local controls = settings.autoplace_controls or {}
		local checked = 0
		for _, entry in ipairs(resources.moved) do
			if is_moved(entry) then
				checked = checked + 1
				runner.assert(entities[entry.name] == nil and controls[entry.name] == nil,
					entry.name .. " is still configured on Nauvis")
			end
		end
		runner.assert(checked > 0, "no moved Nauvis resources were found")
	end)

	runner.test("Moved resources on no planet are hidden in Factoriopedia", function()
		local checked = 0
		for _, entry in ipairs(resources.moved) do
			if is_moved(entry) then
				checked = checked + 1
				local resource = prototypes.entity and prototypes.entity[entry.name]
				if is_on_any_planet(entry.name) then
					runner.assert(resource and resource.hidden_in_factoriopedia == false,
						entry.name .. " is on a planet but hidden in Factoriopedia")
				else
					runner.assert(resource and (resource.hidden or resource.hidden_in_factoriopedia),
						entry.name .. " is on no planet but visible in Factoriopedia")
					for _, type_name in ipairs({"item", "recipe"}) do
						for _, name in ipairs((entry.leftovers or {})[type_name] or {}) do
							local prototypes_of_type = prototypes[type_name]
							local leftover = prototypes_of_type and prototypes_of_type[name]
							if leftover then
								runner.assert(leftover.hidden or leftover.hidden_in_factoriopedia,
									name .. " is a visible leftover of " .. entry.name)
							end
						end
					end
				end
			end
		end
		runner.assert(checked > 0, "no moved Nauvis resources were found")
	end)

	if script.active_mods["Imersite-Asteroids"] then
		runner.test("Imersite is on Fulgora", function()
			local fulgora = prototypes.space_location and prototypes.space_location.fulgora
			runner.assert(fulgora, "no space location Fulgora")
			if not fulgora then return end

			local settings = fulgora.map_gen_settings
			runner.assert(settings, "Fulgora has no map generation settings")
			if not settings then return end

			runner.assert(entity_settings(settings)["kr-imersite"] ~= nil,
				"kr-imersite is not in Fulgora entity settings")
			runner.assert(settings.autoplace_controls and settings.autoplace_controls["kr-imersite"] ~= nil,
				"kr-imersite is not in Fulgora autoplace controls")
		end)
	end

	runner.test("Replacement recipes unlock with their research", function()
		local checked = 0
		for _, entry in ipairs(replacements) do
			if prototypes.recipe[entry.recipe] then
				checked = checked + 1
				local technology = prototypes.technology[entry.technology]
				runner.assert(technology, "no technology " .. entry.technology .. " for " .. entry.recipe)
				if technology then
					runner.assert(unlocks(technology, entry.recipe),
						entry.technology .. " does not unlock " .. entry.recipe)
					if entry.trigger_item then
						local trigger = technology.research_trigger
						local item = trigger and trigger.item
						local item_name = type(item) == "table" and item.name or nil
						runner.assert(trigger and trigger.type == "craft-item" and item_name == entry.trigger_item,
							entry.technology .. " does not trigger on crafting " .. entry.trigger_item)
					end
				end
			end
		end
		runner.assert(checked > 0, "no replacement recipes were found")
	end)

	runner.test("The scenario surface gets the off entries", function()
		local surface = game.surfaces.nauvis
		runner.assert(surface, "no Nauvis surface")
		if not surface then return end

		nauvis_resources.apply()
		local settings = surface.map_gen_settings
		local entities = entity_settings(settings)
		local checked = 0
		for _, entry in ipairs(resources.moved) do
			if is_moved(entry) then
				checked = checked + 1
				local setting = entities[entry.name]
				runner.assert(setting and setting.frequency == 0,
					entry.name .. " is not switched off on the Nauvis surface")
			end
		end
		runner.assert(checked > 0, "no moved Nauvis resources were found")
	end)
end
