local M = {}

local MOD_NAME = "exotic-space-industries-graphics-1"
local SOURCE_DIR = "__exotic-space-industries-graphics-1__/graphics/entities/"
local TARGET_DIR = "__razi-protocol__/graphics/entity/distinct/"

local function replace_filename(sprite, field_name, source, target)
	if not sprite or sprite.filename ~= source then return end
	sprite.filename = target
	log("razi-protocol: ESI resonance synthesizer " .. field_name .. " recolored")
end

function M.data_final_fixes()
	if not mods[MOD_NAME] then return end
	local machine = data.raw["assembling-machine"] and data.raw["assembling-machine"]["ei-resonance-synthesizer"]
	if not machine then return end

	local graphics = machine.graphics_set
	replace_filename(graphics and graphics.animation, "body",
		SOURCE_DIR .. "small-simulator.png", TARGET_DIR .. "small-simulator.png")

	local visual = graphics and graphics.working_visualisations and graphics.working_visualisations[1]
	replace_filename(visual and visual.animation, "screen animation",
		SOURCE_DIR .. "small-simulator_animation.png", TARGET_DIR .. "small-simulator_animation.png")
end

return M
