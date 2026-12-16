local M = {}

local MOD_NAME = "248k-Redux"
local GRAPHICS_DIR = "__248k-Redux-train-graphics__/ressources/gr_magnet_train/"
local TINT = {0.5, 0.68, 1, 1}

local targets = {
	{
		name = "gr_magnet_tanker",
		rotated_prefix = GRAPHICS_DIR .. "gr_magnet_train_wagon_animation_",
		sloped_prefix = GRAPHICS_DIR .. "gr_magnet_train_wagon_sloped-",
	},
	{
		name = "gr_magnet_tanker_pre",
		rotated_prefix = GRAPHICS_DIR .. "gr_magnet_train_wagon_pre_animation_",
		sloped_prefix = GRAPHICS_DIR .. "gr_magnet_train_wagon_pre_sloped-",
	},
}

local function matches_filenames(layer, prefix, count)
	local filenames = layer and layer.filenames
	if type(filenames) ~= "table" or #filenames ~= count then return false end
	for index = 1, count do
		if filenames[index] ~= prefix .. index .. ".png" then return false end
	end
	return true
end

local function tint_body_layer(prototype, layer_kind, layer, prefix, count)
	if not layer or layer.tint ~= nil or not matches_filenames(layer, prefix, count) then return end
	layer.tint = {TINT[1], TINT[2], TINT[3], TINT[4]}
	log("razi-protocol: 248k-Redux " .. prototype.name .. " " .. layer_kind .. " tinted blue")
end

function M.data_final_fixes()
	if not mods[MOD_NAME] then return end
	for _, target in ipairs(targets) do
		local prototype = data.raw["fluid-wagon"] and data.raw["fluid-wagon"][target.name]
		local pictures = prototype and prototype.pictures
		local rotated = pictures and pictures.rotated and pictures.rotated.layers
		local sloped = pictures and pictures.sloped and pictures.sloped.layers
		if prototype then
			tint_body_layer(prototype, "rotated body", rotated and rotated[1], target.rotated_prefix, 8)
			tint_body_layer(prototype, "sloped body", sloped and sloped[1], target.sloped_prefix, 4)
		end
	end
end

return M
