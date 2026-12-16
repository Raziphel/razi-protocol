local M = {}
local badge = require("prototypes.ui.distinct_icons.badge")
local rules = require("prototypes.ui.distinct_icons.rules")

M.rules = {
	{
		type = "item",
		name = "ei-resonance-data",
		mod = "exotic-space-industries-razi",
		source = {
			icon = "__exotic-space-industries-graphics-1__/graphics/items/simulation-data.png",
			icon_size = 128,
		},
		icons = function()
			return {{icon = badge.path("ei-resonance-data.png"), icon_size = 128}}
		end,
	},
}

function M.data_updates()
	rules.apply(M.rules)
end

return M
