local M = {}
local badge = require("prototypes.ui.distinct_icons.badge")
local rules = require("prototypes.ui.distinct_icons.rules")

local function icon_builder(base_icon, badge_key)
	return function()
		local icons = {{icon = base_icon, icon_size = 64}}
		for _, layer in ipairs(badge.layers(badge_key, "item")) do
			icons[#icons + 1] = layer
		end
		return icons
	end
end

M.rules = {
	{
		type = "item",
		name = "photon-stream-thruster",
		mod = "Nexus",
		source = {icon = "__Nexus-Graphics__/graphics/items/photon-stream-thruster.png"},
		icons = icon_builder("__Nexus-Graphics__/graphics/items/photon-stream-thruster.png", "omega"),
	},
	{
		type = "recipe",
		name = "photon-stream-thruster",
		mod = "Nexus",
		source = {icon = "__space-age__/graphics/icons/thruster.png"},
		icons = icon_builder("__space-age__/graphics/icons/thruster.png", "omega"),
	},
	{
		type = "recipe",
		name = "foliax-thruster",
		mod = "foliax",
		source = {icon = "__space-age__/graphics/icons/thruster.png", icon_size = 64},
		icons = icon_builder("__space-age__/graphics/icons/thruster.png", "motor"),
	},
}

function M.data_updates()
	rules.apply(M.rules)
end

return M
