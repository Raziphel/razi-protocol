-- Planetaris technologies that wait for a craft are triggered by the crafted item.
local helpers = require("prototypes.fixes.common.sanity_helpers")
local set_craft_trigger = helpers.set_craft_trigger

local glass_craft_triggers = {}

local function recipe_produces(item_name)
	for _, recipe in pairs(data.raw.recipe or {}) do
		if recipe.result == item_name then
			return true
		end
		for _, result in pairs(recipe.results or {}) do
			local result_name = result.name or result[1]
			if result_name == item_name and result.type ~= "fluid" then
				return true
			end
		end
	end

	return false
end

function glass_craft_triggers.data_final_fixes()
	-- Planetaris Arig/Tellus still exposes a few trigger-techs whose recipe names
	-- read like "glass panel" steps even though the crafts themselves produce the
	-- generic `glass` item. Trigger on the crafted item result directly so the
	-- Arig chain advances no matter which source recipe provided the glass.
	local compression = data.raw.technology and data.raw.technology["planetaris-compression"]
	local trigger = compression and compression.research_trigger
	if trigger and trigger.type == "craft-item" and trigger.item == "planetaris-glass-panel"
		and trigger.count and trigger.count > 0 and not recipe_produces("planetaris-glass-panel")
		and data.raw.item and data.raw.item["kr-glass"] then
		compression.unit = nil
		compression.research_trigger = {type = "craft-item", item = "kr-glass", count = trigger.count}
		log("razi-protocol: planetaris-compression crafts kr-glass " .. trigger.count
			.. " times because no recipe produces planetaris-glass-panel")
	end

	set_craft_trigger("planetaris-raw-diamond-production", "kr-quartz", 50)
	set_craft_trigger("condensing-agricultural-tower", "kr-glass", 25)
end

return glass_craft_triggers
