local M = {}
local badge = require("prototypes.ui.distinct_icons.badge")
local rules = require("prototypes.ui.distinct_icons.rules")

local UV = {icon = badge.path("uv-turret.png"), icon_size = 128}
local LAMP = {icon = "__terrapalus-updated__/graphics/icons/inhibitor-lamp.png", icon_size = 64}
local LAMP_DAMAGE = {
	icon = "__terrapalus-updated__/graphics/icons/inhibitor-lamp.png",
	icon_size = 64,
	tint = {1, 0.8, 0.8, 1},
}
local LAMP_TECH = {
	icon = "__terrapalus-updated__/graphics/technology/inhibitor-lamp.png",
	icon_size = 256,
}
local LAMP_TECH_DAMAGE = {
	icon = "__terrapalus-updated__/graphics/technology/inhibitor-lamp.png",
	icon_size = 256,
	tint = {1, 0.8, 0.8, 1},
}

local function icon_builder(base_layers, badge_key, kind)
	return function()
		local icons = {}
		for _, layer in ipairs(base_layers) do
			icons[#icons + 1] = rules.copy_layer(layer)
		end
		if badge_key then
			for _, layer in ipairs(badge.layers(badge_key, kind)) do
				icons[#icons + 1] = layer
			end
		end
		return icons
	end
end

local function add_rule(proto_type, name, source_icon, source_size, build_icons)
	M.rules[#M.rules + 1] = {
		type = proto_type,
		name = name,
		mod = "terrapalus-updated",
		source = {icon = source_icon, icon_size = source_size},
		icons = function()
			return build_icons()
		end,
	}
end

M.rules = {}

local laser_item = "__base__/graphics/icons/laser-turret.png"
local uv_turrets = {
	{"uv-turret"},
	{"uv-turret-mk2", "2"},
	{"uv-turret-mk3", "3"},
	{"uv-turret-aoe", "explosion"},
	{"uv-turret-chain", "lightning"},
	{"uv-spotlight", "snowflake"},
}

for _, entry in ipairs(uv_turrets) do
	add_rule("item", entry[1], laser_item, nil, icon_builder({UV}, entry[2], "item"))
end
for _, entry in ipairs(uv_turrets) do
	add_rule("electric-turret", entry[1], laser_item, nil, icon_builder({UV}, entry[2], "item"))
end

local laser_technology = "__base__/graphics/technology/laser-turret.png"
for _, entry in ipairs(uv_turrets) do
	add_rule("technology", entry[1], laser_technology, 256, icon_builder({UV}, entry[2], "technology"))
end

local lamp_item = "__terrapalus-updated__/graphics/icons/inhibitor-lamp.png"
for _, entry in ipairs({
	{"inhibitor-lamp-mk2", LAMP, "2"},
	{"inhibitor-lamp-mk3", LAMP, "3"},
	{"inhibitor-lamp-damage", LAMP_DAMAGE, "damage"},
}) do
	add_rule("item", entry[1], lamp_item, 64, icon_builder({entry[2]}, entry[3], "item"))
end

add_rule("lamp", "inhibitor-lamp", "__base__/graphics/icons/small-lamp.png", nil, icon_builder({LAMP}))
for _, entry in ipairs({
	{"inhibitor-lamp-mk2", LAMP, "2"},
	{"inhibitor-lamp-mk3", LAMP, "3"},
	{"inhibitor-lamp-damage", LAMP_DAMAGE, "damage"},
}) do
	add_rule("lamp", entry[1], "__base__/graphics/icons/small-lamp.png", nil,
		icon_builder({entry[2]}, entry[3], "item"))
end

local lamp_technology = "__terrapalus-updated__/graphics/technology/inhibitor-lamp.png"
for _, entry in ipairs({
	{"inhibitor-lamp-mk2", LAMP_TECH, "2"},
	{"inhibitor-lamp-mk3", LAMP_TECH, "3"},
	{"inhibitor-lamp-damage", LAMP_TECH_DAMAGE, "damage"},
}) do
	add_rule("technology", entry[1], lamp_technology, 256,
		icon_builder({entry[2]}, entry[3], "technology"))
end

function M.data_updates()
	rules.apply(M.rules)
end

return M
