local M = {}
local rules = require("prototypes.ui.distinct_icons.rules")

local cube_icon = "__core__/graphics/icons/technology/constants/constant-recipe-productivity.png"
local old_scale = 0.5
local new_scale = 0.72

---@param layer table
---@return boolean
local function is_productivity_cube(layer)
	return layer.icon == cube_icon and type(layer.scale) == "number" and math.abs(layer.scale - old_scale) < 0.000001
end

---@param technology table
---@return boolean
local function only_unlocks_recipe(technology)
	local effects = technology.effects or {}
	if #effects == 0 then
		return false
	end
	for _, effect in ipairs(effects) do
		if effect.type ~= "unlock-recipe" then return false end
	end
	return true
end

---@param layer table
---@return table
local function enlarged_layer(layer)
	local copy = rules.copy_layer(layer)
	local size = copy.icon_size or 64
	local shift = copy.shift or {0, 0}
	local x = shift[1] or shift.x or 0
	local y = shift[2] or shift.y or 0
	local adjustment = (new_scale - old_scale) * size / 2
	copy.scale = new_scale
	copy.shift = {x - adjustment, y - adjustment}
	return copy
end

---@return integer
function M.data_final_fixes()
	local changed = 0
	for name, technology in pairs(data.raw.technology or {}) do
		if technology.icons then
			local remove_cube = name == "ferrum-robotics-science-pack" and only_unlocks_recipe(technology)
			local next_icons, modified = {}, false
			for _, layer in ipairs(technology.icons) do
				if is_productivity_cube(layer) then
					modified = true
					if not remove_cube then
						next_icons[#next_icons + 1] = enlarged_layer(layer)
					end
				else
					next_icons[#next_icons + 1] = rules.copy_layer(layer)
				end
			end
			if modified then
				technology.icons = next_icons
				changed = changed + 1
				if remove_cube then
					log("razi-protocol: productivity cube removed from " .. name)
				else
					log("razi-protocol: productivity cube enlarged for " .. name)
				end
			end
		end
	end
	return changed
end

return M
