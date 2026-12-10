local M = {}
local badge = require("prototypes.ui.distinct_icons.badge")
local rules = require("prototypes.ui.distinct_icons.rules")

local function icon_builder(base_icon)
	return function()
		local icons = {{icon = base_icon, icon_size = 64}}
		for _, layer in ipairs(badge.layers("isotope", "item")) do
			icons[#icons + 1] = layer
		end
		return icons
	end
end

local plutonium_239_icon = "__skewer_shattered_planet_assets__/graphics/icons/plutonium_239.png"
local uranium_233_icon = "__skewer_shattered_planet_assets__/graphics/icons/uranium_233.png"

M.rules = {
	{
		type = "item",
		name = "ske_plutonium_239",
		mod = "skewer_shattered_planet",
		source = {icon = plutonium_239_icon},
		icons = icon_builder(plutonium_239_icon),
	},
	{
		type = "item",
		name = "ske_uranium_233",
		mod = "skewer_shattered_planet",
		source = {icon = uranium_233_icon},
		icons = icon_builder(uranium_233_icon),
	},
}

function M.data_updates()
	rules.apply(M.rules)
end

return M
