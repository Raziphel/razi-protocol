-- Planetaris technologies that wait for a craft are triggered by the crafted item.
local helpers = require("prototypes.fixes.common.sanity_helpers")
local set_craft_trigger = helpers.set_craft_trigger

local glass_craft_triggers = {}

local function recipe_produces(item_name)
	for _, recipe in pairs(data.raw.recipe or {}) do
		if rawget(recipe, "result") == item_name then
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
	-- Arig's compression trigger starts on its panel. Some integrations replace that item with kr-glass;
	-- only move the trigger when no recipe can still produce the source item, and retain Arig's count.
	local panel_item = "planetaris-glass-panel"
	local compression = data.raw.technology and data.raw.technology["planetaris-compression"]
	local trigger = compression and compression.research_trigger
	if trigger and trigger.type == "craft-item" and trigger.item == panel_item
		and type(trigger.count) == "number" and trigger.count > 0 and not recipe_produces(panel_item) then
		local count = trigger.count
		set_craft_trigger("planetaris-compression", "kr-glass", count)
		local updated_trigger = compression.research_trigger
		if updated_trigger and updated_trigger.item == "kr-glass" then
			log("razi-protocol: planetaris-compression crafts kr-glass " .. count
				.. " times because no recipe produces " .. panel_item)
		end
	end

	set_craft_trigger("planetaris-raw-diamond-production", "kr-quartz", 50)
	set_craft_trigger("condensing-agricultural-tower", "kr-glass", 25)
end

return glass_craft_triggers
