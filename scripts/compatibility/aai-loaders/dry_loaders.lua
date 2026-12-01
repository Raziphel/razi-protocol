-- In lubricated mode (the default before razi 3.4.0), aai-loaders disables dry loaders
-- through disabled_by_script (aai-loaders/scripts/loader.lua:241,366). The migration to
-- Krastorio 2 loaders keeps that flag. While aai-loaders is installed, it clears the flag
-- when the mode changes; after removal, no mod remains to do so.
local loader_names = {
	"kr-loader",
	"kr-fast-loader",
	"kr-express-loader",
	"kr-advanced-loader",
	"kr-hyper-loader",
	"kr-superior-loader",
}

local M = {}

function M.on_configuration_changed(event)
	local change = event.mod_changes and event.mod_changes["aai-loaders"]
	if not change or change.new_version ~= nil then
		return
	end

	local available_names = {}
	for _, name in ipairs(loader_names) do
		if prototypes.entity[name] ~= nil then
			available_names[#available_names + 1] = name
		end
	end
	if #available_names == 0 then
		return
	end

	local enabled_count = 0
	for _, surface in pairs(game.surfaces) do
		for _, entity in pairs(surface.find_entities_filtered { name = available_names }) do
			if entity.disabled_by_script == true then
				entity.disabled_by_script = false
				enabled_count = enabled_count + 1
			end
		end
	end

	if enabled_count > 0 then
		log(("razi-protocol: %d Krastorio 2 loaders switched back on after aai-loaders was removed"):format(enabled_count))
	end
end

return M
