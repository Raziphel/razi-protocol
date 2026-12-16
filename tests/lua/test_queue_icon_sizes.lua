-- Generated icon records keep the real size of the pictures they reuse. A layer that declares a larger size than its
-- file makes the game refuse to load with graphics (AtlasBuilder: sprite rectangle outside the actual sprite size).
package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(condition, message)
	if not condition then error(message, 2) end
end

local queue_icons = require("prototypes.ui.distinct_icons.queue_icons.init")

local function from_sizes(record)
	local sizes = {}
	local from = record.from
	if not from then return sizes end
	if from.icon then sizes[from.icon] = from.icon_size or 64 end
	for _, layer in ipairs(from.icons or {}) do
		sizes[layer.icon] = layer.icon_size or 64
	end
	return sizes
end

local vanilla_icons = {"^__base__/graphics/icons/", "^__space%-age__/graphics/icons/", "^__quality__/graphics/icons/"}

local function vanilla_icon(path)
	for _, pattern in ipairs(vanilla_icons) do
		if path:find(pattern) then return true end
	end
	return false
end

local checked = 0
for _, record in ipairs(queue_icons) do
	local sizes = from_sizes(record)
	for _, layer in ipairs(record.to or {}) do
		local label = record.type .. "/" .. record.name .. ": " .. layer.icon
		local size = layer.icon_size or 64
		if sizes[layer.icon] then
			checked = checked + 1
			check(size == sizes[layer.icon], label .. " is " .. sizes[layer.icon] .. " px in the source icon, not " .. size)
		end
		if vanilla_icon(layer.icon) then
			checked = checked + 1
			check(size == 64, label .. " is a 64 px vanilla icon, not " .. size)
		end
	end
end
check(checked > 100, "the queue records reuse source and vanilla icons, checked only " .. checked)

print("queue icon sizes: ok")
