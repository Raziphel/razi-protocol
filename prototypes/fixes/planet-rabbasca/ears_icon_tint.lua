-- planet-rabbasca 0.24.4 builds E.A.R.S. copies with Rabbasca.icons (api.lua:381). In the proto.icons
-- branch every layer takes entry.tint (api.lua:402), so the tint of the source layer is lost; the
-- harene-infused-macerator shows the untinted crusher of harene-infused-crusher. Remove this repair
-- when Rabbasca releases the fix.
local ears_icon_tint = {}
local distinct_icon_rules = require("prototypes.ui.distinct_icons.rules")

local PREFIX = "harene-infused-"

local function copy_tint(tint)
	local copy = {}
	for key, value in pairs(tint) do
		copy[key] = value
	end
	return copy
end

local function tint_recycling_recipe(raw, item_name, source_layer)
	local recipe_name = item_name .. "-recycling"
	local recipe = raw.recipe and raw.recipe[recipe_name]
	if not recipe or not recipe.icons then
		return
	end

	local changed = false
	for index, layer in ipairs(recipe.icons) do
		if layer.icon == source_layer.icon and layer.tint == nil then
			local layer_copy = distinct_icon_rules.copy_layer(layer)
			layer_copy.tint = copy_tint(source_layer.tint)
			recipe.icons[index] = layer_copy
			changed = true
		end
	end
	if changed then
		log("razi-protocol: planet-rabbasca: E.A.R.S. icon tint for recipe " .. recipe_name)
	end
end

function ears_icon_tint.data_final_fixes()
	if not mods or not mods["planet-rabbasca"] then
		return
	end

	local raw = data and data.raw or {}
	local types = {}
	for prototype_type in pairs(raw) do
		types[#types + 1] = prototype_type
	end
	table.sort(types)

	for _, prototype_type in ipairs(types) do
		local prototypes = raw[prototype_type] or {}
		local names = {}
		for name in pairs(prototypes) do
			names[#names + 1] = name
		end
		table.sort(names)

		for _, name in ipairs(names) do
			if name:sub(1, #PREFIX) == PREFIX then
				local copy = prototypes[name]
				local source = prototypes[name:sub(#PREFIX + 1)]
				if copy and source and copy.factoriopedia_alternative == source.name and source.icons and copy.icons then
					local changed = false
					for index = 1, #source.icons do
						local source_layer = source.icons[index]
						local copy_layer = copy.icons[index]
						if copy_layer and copy_layer.icon == source_layer.icon and copy_layer.tint == nil
							and source_layer.tint ~= nil then
							copy_layer.tint = copy_tint(source_layer.tint)
							changed = true
							if prototype_type == "item" then
								tint_recycling_recipe(raw, name, source_layer)
							end
						end
					end
					if changed then
						log("razi-protocol: planet-rabbasca: E.A.R.S. icon tint for " .. prototype_type .. " " .. copy.name)
					end
				end
			end
		end
	end
end

return ears_icon_tint
