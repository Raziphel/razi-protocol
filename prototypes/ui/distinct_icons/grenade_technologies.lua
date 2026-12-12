local M = {}

local function add_crystal_badge(technology_name, item_name)
	local technology = data.raw.technology and data.raw.technology[technology_name]
	local item = data.raw.item and data.raw.item[item_name]
	if not technology or not item then return end
	local icon, icon_size
	if item.icon then
		icon, icon_size = item.icon, item.icon_size
	elseif item.icons and item.icons[1] then
		icon, icon_size = item.icons[1].icon, item.icons[1].icon_size or item.icon_size
	end
	if not icon or not icon_size then return end
	local icons = technology.icons
	if not icons then icons = {{icon = technology.icon, icon_size = technology.icon_size}} end
	icons[#icons + 1] = {icon = icon, icon_size = icon_size, scale = 72 / icon_size, shift = {36, -36}}
	technology.icons = icons
	technology.icon = nil
	technology.icon_size = nil
end

function M.data_updates()
	if not (mods and mods["exotic-space-industries-razi"] and mods["248k-Redux"]) then return end
	add_crystal_badge("ei-charged-grenade", "ei-energy-crystal")
	add_crystal_badge("el_grenade_tech", "el_energy_crystal_charged")
end

return M
