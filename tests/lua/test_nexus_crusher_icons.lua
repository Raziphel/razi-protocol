---@diagnostic disable: missing-fields, undefined-field, inject-field
-- Nexus's silica crusher gets separate item art and body sheets; Tenebris/Harene overlays remain above it.
package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(ok, message)
	if not ok then error(message, 2) end
end

local function read(path)
	local file = assert(io.open(path, "rb"))
	local value = file:read("*a")
	file:close()
	return value
end

data = {raw = {
	item = {
		["silica-rich-sand"] = {icon = "sand.png", icon_size = 64},
		["advanced-crusher"] = {icon = "__Nexus-Graphics__/graphics/items/advanced-crusher.png", icon_size = 64},
		["bioluminescent-advanced-crusher"] = {icons = {
			{icon = "bio-glow.png", icon_size = 64},
			{icon = "__Nexus-Graphics__/graphics/items/advanced-crusher.png", icon_size = 64},
		}},
		["harene-infused-advanced-crusher"] = {icons = {
			{icon = "__Nexus-Graphics__/graphics/items/advanced-crusher.png", icon_size = 64},
			{icon = "harene-mark.png", icon_size = 64},
		}},
	},
	recipe = {
		["advanced-crusher"] = {icon = "__Nexus-Graphics__/graphics/items/advanced-crusher.png", icon_size = 64},
		["bioluminescent-advanced-crusher"] = {icons = {{icon = "bio-glow.png", icon_size = 64},
			{icon = "__Nexus-Graphics__/graphics/items/advanced-crusher.png", icon_size = 64}}},
		["harene-infused-advanced-crusher"] = {icons = {{icon = "__Nexus-Graphics__/graphics/items/advanced-crusher.png", icon_size = 64},
			{icon = "harene-mark.png", icon_size = 64}}},
	},
	["assembling-machine"] = {
		["advanced-crusher"] = {icon = "__Nexus-Graphics__/graphics/items/advanced-crusher.png", icon_size = 64,
			crafting_categories = {"advanced-crusher"}, energy_usage = "80MW",
			graphics_set = {animation = {filename = "__Nexus-Graphics__/graphics/entity/advanced-crusher.png", shift = {0, -0.2}},
				working_visualisations = {{animation = {filename = "__Nexus-Graphics__/graphics/entity/advanced-crusher-animation.png", scale = 0.22}}}}},
		["bioluminescent-advanced-crusher"] = {icons = {{icon = "bio-glow.png", icon_size = 64},
			{icon = "__Nexus-Graphics__/graphics/items/advanced-crusher.png", icon_size = 64}},
			graphics_set = {animation = {filename = "__Nexus-Graphics__/graphics/entity/advanced-crusher.png"}}},
		["harene-infused-advanced-crusher"] = {icons = {{icon = "__Nexus-Graphics__/graphics/items/advanced-crusher.png", icon_size = 64},
			{icon = "harene-mark.png", icon_size = 64}},
			graphics_set = {animation = {filename = "__Nexus-Graphics__/graphics/entity/advanced-crusher.png"}}},
	},
}}

require("prototypes.ui.distinct_icons.nexus_crusher").data_final_fixes()
local expected_base = "__razi-protocol__/graphics/icons/distinct/silica-crusher-icon.png"
for _, prototypes in ipairs({data.raw.item, data.raw.recipe, data.raw["assembling-machine"]}) do
	for _, name in ipairs({"advanced-crusher", "bioluminescent-advanced-crusher", "harene-infused-advanced-crusher"}) do
		local prototype = prototypes[name]
		if prototype then
			local icons = prototype.icons
			local base_layer = icons and icons[1]
			local sand_layer = icons and icons[2]
			local sand_shift = sand_layer and sand_layer.shift
			check(prototype.icon == nil and prototype.icon_size == nil and base_layer ~= nil
				and base_layer.icon == expected_base and sand_layer ~= nil
				and sand_layer.icon == "sand.png" and sand_layer.scale == 0.28125
				and sand_shift ~= nil and sand_shift[1] == 9 and sand_shift[2] == -9,
				name .. " receives the silica icon and sand badge")
		end
	end
end
local bio_item = data.raw.item["bioluminescent-advanced-crusher"]
local harene_item = data.raw.item["harene-infused-advanced-crusher"]
local bio_icons = bio_item and bio_item.icons
local harene_icons = harene_item and harene_item.icons
local bio_overlay = bio_icons and bio_icons[3]
local harene_overlay = harene_icons and harene_icons[3]
check(bio_overlay ~= nil and bio_overlay.icon == "bio-glow.png"
	and harene_overlay ~= nil and harene_overlay.icon == "harene-mark.png",
	"Tenebris and Harene item overlays stay above the new silica art")
local base_entity = data.raw["assembling-machine"]["advanced-crusher"]
local bio_entity = data.raw["assembling-machine"]["bioluminescent-advanced-crusher"]
local harene_entity = data.raw["assembling-machine"]["harene-infused-advanced-crusher"]
local base = base_entity and base_entity.graphics_set
local bio = bio_entity and bio_entity.graphics_set
local harene = harene_entity and harene_entity.graphics_set
local base_animation = base and base.animation
local bio_animation = bio and bio.animation
local harene_animation = harene and harene.animation
local working_visualisations = base and base.working_visualisations
local working_visualisation = working_visualisations and working_visualisations[1]
local working_animation = working_visualisation and working_visualisation.animation
check(base_animation ~= nil and working_animation ~= nil and bio_animation ~= nil and harene_animation ~= nil
	and base_animation.filename == "__razi-protocol__/graphics/entity/distinct/silica-crusher.png"
	and working_animation.filename == "__razi-protocol__/graphics/entity/distinct/silica-crusher-animation.png"
	and bio_animation.filename == base_animation.filename and harene_animation.filename == base_animation.filename,
	"the body and animation sheets are replaced on Nexus and both copies")
local crusher_entity = data.raw["assembling-machine"]["advanced-crusher"]
check(crusher_entity.crafting_categories[1] == "advanced-crusher" and crusher_entity.energy_usage == "80MW",
	"the crusher's category and power remain unchanged")

local expected_names = {
	{"locale/ru/distinct-names.cfg", "Дробилка для кремнезёмного песка"},
	{"locale/en/distinct-names.cfg", "Silica sand crusher"},
}
for _, record in ipairs(expected_names) do
	local text = read(record[1])
	check(text:find("advanced-crusher=" .. record[2], 1, true) ~= nil,
		"the crusher name is missing from " .. record[1])
end

local icon_file = read("graphics/icons/distinct/silica-crusher-icon.png")
local body_file = read("graphics/entity/distinct/silica-crusher.png")
local animation_file = read("graphics/entity/distinct/silica-crusher-animation.png")
local function dimensions(bytes)
	local function u32(offset)
		local a, b, c, d = bytes:byte(offset, offset + 3)
		return ((a * 256 + b) * 256 + c) * 256 + d
	end
	return u32(17), u32(21)
end
local iw, ih = dimensions(icon_file)
local bw, bh = dimensions(body_file)
local aw, ah = dimensions(animation_file)
check(iw == 64 and ih == 64 and bw == 512 and bh == 512 and aw == 2048 and ah == 2048,
	"the three copied PNG assets retain their approved sizes")

print("test_nexus_crusher_icons: ok")
