local M = {}

local USNR_MOD = "usnr"
local ESI_MOD = "exotic-space-industries-razi"
local ENEAS_MOD = "moon-eneas"
local ARTIFACT_CLEAN_ICON = "__assets-eneas__/graphics/icons/artifact-clean.png"

local USNR_TINT = {0.62, 0.78, 1.0}
local WARP_BEACON_TINT = {0.5, 0.85, 1.0}

---@class EntityLookTintLayer
---@field path table
---@field filename string
---@class EntityLookTintTarget
---@field mod string
---@field type string
---@field name string
---@field layers EntityLookTintLayer[]
local USNR_TARGETS = {
	{
		mod = USNR_MOD,
		type = "storage-tank",
		name = "usnr_duct_cross",
		layers = {
			{
				path = {"pictures", "picture", "north", "layers", 1},
				filename = "__ultimateCore__/graphics/ufp_entity/ufp_duct-cross/ufp_duct-cross.png",
			},
			{
				path = {"pictures", "picture", "east", "layers", 1},
				filename = "__ultimateCore__/graphics/ufp_entity/ufp_duct-cross/ufp_duct-cross.png",
			},
			{
				path = {"pictures", "picture", "south", "layers", 1},
				filename = "__ultimateCore__/graphics/ufp_entity/ufp_duct-cross/ufp_duct-cross.png",
			},
			{
				path = {"pictures", "picture", "west", "layers", 1},
				filename = "__ultimateCore__/graphics/ufp_entity/ufp_duct-cross/ufp_duct-cross.png",
			},
		},
	},
	{
		mod = USNR_MOD,
		type = "storage-tank",
		name = "usnr_duct_curve",
		layers = {
			{
				path = {"pictures", "picture", "north", "layers", 1},
				filename = "__ultimateCore__/graphics/ufp_entity/ufp_duct-corner/ufp_duct-corner-up-left.png",
			},
			{
				path = {"pictures", "picture", "east", "layers", 1},
				filename = "__ultimateCore__/graphics/ufp_entity/ufp_duct-corner/ufp_duct-corner-up-right.png",
			},
			{
				path = {"pictures", "picture", "south", "layers", 1},
				filename = "__ultimateCore__/graphics/ufp_entity/ufp_duct-corner/ufp_duct-corner-down-right.png",
			},
			{
				path = {"pictures", "picture", "west", "layers", 1},
				filename = "__ultimateCore__/graphics/ufp_entity/ufp_duct-corner/ufp_duct-corner-down-left.png",
			},
		},
	},
	{
		mod = USNR_MOD,
		type = "storage-tank",
		name = "usnr_duct_small",
		layers = {
			{
				path = {"pictures", "picture", "north", "layers", 1},
				filename = "__ultimateCore__/graphics/ufp_entity/ufp_duct-small/ufp_duct-small-straight-vertical.png",
			},
			{
				path = {"pictures", "picture", "east", "layers", 1},
				filename = "__ultimateCore__/graphics/ufp_entity/ufp_duct-small/ufp_duct-small-straight-horizontal.png",
			},
			{
				path = {"pictures", "picture", "south", "layers", 1},
				filename = "__ultimateCore__/graphics/ufp_entity/ufp_duct-small/ufp_duct-small-straight-vertical.png",
			},
			{
				path = {"pictures", "picture", "west", "layers", 1},
				filename = "__ultimateCore__/graphics/ufp_entity/ufp_duct-small/ufp_duct-small-straight-horizontal.png",
			},
		},
	},
	{
		mod = USNR_MOD,
		type = "storage-tank",
		name = "usnr_duct_t_junction",
		layers = {
			{
				path = {"pictures", "picture", "north", "layers", 1},
				filename = "__ultimateCore__/graphics/ufp_entity/ufp_duct-t-junction/ufp_duct-t-junction-up.png",
			},
			{
				path = {"pictures", "picture", "east", "layers", 1},
				filename = "__ultimateCore__/graphics/ufp_entity/ufp_duct-t-junction/ufp_duct-t-junction-right.png",
			},
			{
				path = {"pictures", "picture", "south", "layers", 1},
				filename = "__ultimateCore__/graphics/ufp_entity/ufp_duct-t-junction/ufp_duct-t-junction-down.png",
			},
			{
				path = {"pictures", "picture", "west", "layers", 1},
				filename = "__ultimateCore__/graphics/ufp_entity/ufp_duct-t-junction/ufp_duct-t-junction-left.png",
			},
		},
	},
	{
		mod = USNR_MOD,
		type = "pipe-to-ground",
		name = "usnr_duct_underground",
		layers = {
			{
				path = {"pictures", "north", "layers", 1},
				filename = "__ultimateCore__/graphics/ufp_entity/ufp_duct-ground/ufp_duct-ground-up.png",
			},
			{
				path = {"pictures", "east", "layers", 1},
				filename = "__ultimateCore__/graphics/ufp_entity/ufp_duct-ground/ufp_duct-ground-right.png",
			},
			{
				path = {"pictures", "south", "layers", 1},
				filename = "__ultimateCore__/graphics/ufp_entity/ufp_duct-ground/ufp_duct-ground-down.png",
			},
			{
				path = {"pictures", "west", "layers", 1},
				filename = "__ultimateCore__/graphics/ufp_entity/ufp_duct-ground/ufp_duct-ground-left.png",
			},
		},
	},
}

local WARP_BEACON_TARGET = {
	mod = ESI_MOD,
	type = "beacon",
	name = "ei-warp-beacon",
	layers = {
		{
			path = {"animation"},
			filename = "__exotic-space-industries-graphics-1__/graphics/entities/alien-beacon_animation.png",
		},
	},
}

local ARTIFACT_PICTURES = {
	"__assets-eneas__/graphics/icons/artifact-1.png",
	"__assets-eneas__/graphics/icons/artifact-2.png",
	"__assets-eneas__/graphics/icons/artifact-3.png",
	"__assets-eneas__/graphics/icons/artifact-4.png",
	"__assets-eneas__/graphics/icons/artifact-5.png",
	"__assets-eneas__/graphics/icons/artifact-6.png",
}

---@param message string
---@return nil
local function log_skip(message)
	log("razi-protocol: entity looks: skipped " .. message)
end

---@param actual table
---@param expected number[]
---@return boolean
local function same_tint(actual, expected)
	if type(actual) ~= "table" then return false end
	local red = actual.r or actual[1]
	local green = actual.g or actual[2]
	local blue = actual.b or actual[3]
	local alpha = actual.a or actual[4] or 1
	return red == expected[1] and green == expected[2] and blue == expected[3] and alpha == 1
end

---@param prototype table
---@param path table
---@return table?
local function layer_at_path(prototype, path)
	local layer = prototype
	for _, key in ipairs(path) do
		if type(layer) ~= "table" then return nil end
		layer = layer[key]
	end
	if type(layer) == "table" then return layer end
	return nil
end

---@param path table
---@return string
local function format_layer_path(path)
	local parts = {}
	for _, key in ipairs(path) do
		parts[#parts + 1] = tostring(key)
	end
	return table.concat(parts, ".")
end

---@param target EntityLookTintTarget
---@param layer_spec EntityLookTintLayer
---@param tint number[]
---@return nil
local function tint_target_layer(target, layer_spec, tint)
	local path = format_layer_path(layer_spec.path)
	local layer = layer_at_path(data.raw[target.type][target.name], layer_spec.path)
	if not layer then
		log_skip(target.type .. " " .. target.name .. " at " .. path .. ": expected layer is missing")
		return
	end
	if layer.filename ~= layer_spec.filename then
		log_skip(target.type .. " " .. target.name .. " at " .. path .. ": expected filename " .. layer_spec.filename
			.. " but found " .. tostring(layer.filename))
		return
	end
	if layer.draw_as_shadow == true then
		log_skip(target.type .. " " .. target.name .. " at " .. path .. ": layer is marked as a shadow")
		return
	end
	if layer.tint == nil then
		layer.tint = {tint[1], tint[2], tint[3]}
		log("razi-protocol: entity looks: tinted " .. target.type .. " " .. target.name
			.. " at " .. path .. " filename " .. layer_spec.filename)
	elseif same_tint(layer.tint, tint) then
		log_skip(target.type .. " " .. target.name .. " at " .. path .. ": tint already matches")
	else
		log_skip(target.type .. " " .. target.name .. " at " .. path .. ": existing tint differs")
	end
end

---@param target EntityLookTintTarget
---@param tint number[]
---@return nil
local function tint_target_layers(target, tint)
	for _, layer_spec in ipairs(target.layers) do
		tint_target_layer(target, layer_spec, tint)
	end
end

---@param target EntityLookTintTarget
---@param tint number[]
---@return nil
local function tint_target(target, tint)
	if not mods or not mods[target.mod] then
		log_skip(target.type .. " " .. target.name .. ": mod " .. target.mod .. " is not loaded")
		return
	end

	local raw = data and data.raw
	local prototypes = raw and raw[target.type]
	local prototype = prototypes and prototypes[target.name]
	if not prototype then
		log_skip(target.type .. " " .. target.name .. ": prototype is missing")
		return
	end
	if prototype.type ~= target.type or prototype.name ~= target.name then
		log_skip(target.type .. " " .. target.name .. ": prototype identity differs")
		return
	end

	tint_target_layers(target, tint)
end

---@param pictures any
---@return boolean
local function has_expected_artifact_pictures(pictures)
	if type(pictures) ~= "table" then return false end
	local count = 0
	for _ in pairs(pictures) do count = count + 1 end
	if count ~= #ARTIFACT_PICTURES then return false end
	for index, filename in ipairs(ARTIFACT_PICTURES) do
		local picture = pictures[index]
		if type(picture) ~= "table" or picture.filename ~= filename then return false end
	end
	return true
end

---@param prototype table
---@return boolean
local function has_clean_artifact_icon(prototype)
	local icons = prototype.icons
	if icons ~= nil then
		return prototype.icon == nil and type(icons) == "table" and #icons == 1 and type(icons[1]) == "table"
			and icons[1].icon == ARTIFACT_CLEAN_ICON
	end
	return prototype.icon == ARTIFACT_CLEAN_ICON
end

---@return nil
local function remove_artifact_pictures()
	local prototype_type = "item"
	local prototype_name = "eneas-artifact"
	if not mods or not mods[ENEAS_MOD] then
		log_skip(prototype_type .. " " .. prototype_name .. ": mod " .. ENEAS_MOD .. " is not loaded")
		return
	end

	local raw = data and data.raw
	local prototypes = raw and raw[prototype_type]
	local prototype = prototypes and prototypes[prototype_name]
	if not prototype then
		log_skip(prototype_type .. " " .. prototype_name .. ": prototype is missing")
		return
	end
	if prototype.type ~= prototype_type or prototype.name ~= prototype_name then
		log_skip(prototype_type .. " " .. prototype_name .. ": prototype identity differs")
		return
	end
	if not has_clean_artifact_icon(prototype) then
		log_skip(prototype_type .. " " .. prototype_name .. ": icon does not match artifact-clean.png")
		return
	end
	if not has_expected_artifact_pictures(prototype.pictures) then
		log_skip(prototype_type .. " " .. prototype_name .. ": pictures do not match the six expected files")
		return
	end

	prototype.pictures = nil
	log("razi-protocol: entity looks: removed pictures from item " .. prototype_name
		.. " after matching artifact-clean.png and six expected files")
end

---@return nil
function M.data_final_fixes()
	for _, target in ipairs(USNR_TARGETS) do
		tint_target(target, USNR_TINT)
	end
	tint_target(WARP_BEACON_TARGET, WARP_BEACON_TINT)
	remove_artifact_pictures()
end

return M
