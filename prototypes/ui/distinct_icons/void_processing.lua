local M = {}
local badge = require("prototypes.ui.distinct_icons.badge")
local rules = require("prototypes.ui.distinct_icons.rules")

local DISK = {
	icon = "__VoidProcessing-Updated__/graphics/technology/void-data-disk_256.png",
	icon_size = 256,
}

local function icon_builder(badge_key)
	return function()
		local icons = {rules.copy_layer(DISK)}
		for _, layer in ipairs(badge.layers(badge_key, "technology")) do
			icons[#icons + 1] = layer
		end
		return icons
	end
end

M.rules = {
	{
		type = "technology",
		name = "void-data-learning",
		mod = "VoidProcessing-Updated",
		source = {icon = DISK.icon, icon_size = DISK.icon_size},
		icons = icon_builder("science"),
	},
	{
		type = "technology",
		name = "void-disk-refining",
		mod = "VoidProcessing-Updated",
		source = {icon = DISK.icon, icon_size = DISK.icon_size},
		icons = icon_builder("voidfluid"),
	},
}

function M.data_updates()
	rules.apply(M.rules)
end

return M
