local M = {}
local rules = require("prototypes.ui.distinct_icons.rules")
local final_icons = require("prototypes.ui.distinct_icons.final_icons")
local queue_icons = require("prototypes.ui.distinct_icons.queue_icons.init")

local legacy_modules = {
	"prototypes.ui.distinct_icons.terrapalus",
	"prototypes.ui.distinct_icons.exotic_space_industries",
	"prototypes.ui.distinct_icons.thrusters",
	"prototypes.ui.distinct_icons.skewer_shattered_planet",
}

local function shifts(value)
	if not value then return 0, 0 end
	return value[1] or value.x or 0, value[2] or value.y or 0
end

local function record_layers(record)
	if record.to then return record.to end
	if record.icons then return record.icons() end
	return nil
end

local function from_layers(record)
	local from = record.from or record.source
	if not from then return nil end
	if from.icons then return from.icons end
	if from.icon then return {{icon = from.icon, icon_size = from.icon_size}} end
	return nil
end

local function source_layer_indices(layers, from, expected_size)
	local indices, used = {}, {}
	for _, old in ipairs(from or {}) do
		for i, layer in ipairs(layers or {}) do
			if not used[i] and rules.same_icon_layer(layer, old, expected_size, true) then
				indices[#indices + 1] = i
				used[i] = true
				break
			end
		end
	end
	if #indices == 0 then return nil end
	table.sort(indices)
	return indices
end

local function scaled_layers(source_layers, old_layer)
	local old_size = old_layer.icon_size or 64
	local old_scale = old_layer.scale or 32 / old_size
	local ox, oy = shifts(old_layer.shift)
	local ratio = old_scale / (32 / old_size)
	local result = {}
	for i, source in ipairs(source_layers) do
		local layer = rules.copy_layer(source)
		local size = source.icon_size or 64
		local scale = source.scale or 32 / size
		local sx, sy = shifts(source.shift)
		layer.scale = scale * ratio
		layer.shift = {sx * ratio + ox, sy * ratio + oy}
		if i == 1 and old_layer.draw_background ~= nil then
			layer.draw_background = old_layer.draw_background
		end
		result[#result + 1] = layer
	end
	return result
end

local function already_has_to(layers, to, expected_size)
	if #to == 0 then return false end
	for start, base in ipairs(layers) do
		if rules.same_icon_layer(base, to[1], expected_size, true) then
			local expected_layers = scaled_layers(to, base)
			if start + #expected_layers - 1 <= #layers then
				local matches = true
				for offset, expected in ipairs(expected_layers) do
					if not rules.same_icon_layer(layers[start + offset - 1], expected, expected_size) then
						matches = false
						break
					end
				end
				if matches then return true end
			end
		end
	end
	return false
end

local function replace_source(derived, from_options, to, expected_size)
	local input_icons = derived.icons
	if not input_icons then
		if derived.icon then input_icons = {{icon = derived.icon, icon_size = derived.icon_size}}
		else return false, "no icon or icons array" end
	end
	if already_has_to(input_icons, to, expected_size) then return "already" end
	local indices, old_layer
	for _, from in ipairs(from_options) do
		indices = source_layer_indices(input_icons, from, expected_size)
		if indices then
			old_layer = input_icons[indices[1]]
			break
		end
	end
	if not indices then return false, "source layer from/from-alt not found" end
	local replacement = scaled_layers(to, old_layer)
	local removed = {}
	for _, index in ipairs(indices) do removed[index] = true end
	local replacement_icons, inserted = {}, false
	for i, layer in ipairs(input_icons) do
		if i == indices[1] then
			for _, new_layer in ipairs(replacement) do replacement_icons[#replacement_icons + 1] = new_layer end
			inserted = true
		end
		if not removed[i] then replacement_icons[#replacement_icons + 1] = layer end
	end
	if not inserted then return false, "source layer from/from-alt not found" end
	derived.icons = replacement_icons
	derived.icon, derived.icon_size = nil, nil
	return true
end

local function derived_names(name, proto_type)
	local names = {name .. "-recycling", name .. "-macerating", "fu_burn_" .. name .. "_recipe",
		"kr-crush-" .. name, "item-" .. name .. "-panglia_crushing", "yeet-item-" .. name,
		"usnr_aperture_control_" .. name, name .. "-arcane-infusion-normal"}
	if proto_type == "fluid" then
		-- Fluid-derived families follow their source icon across ESI, 248k and other fluid recipes.
		for _, suffix in ipairs({
			"-barrel", "-barrel-recycling", "-barrel-macerating", "-barrel-fluid-recovery", "-flaring",
		}) do
			names[#names + 1] = name .. suffix
		end
		names[#names + 1] = "empty-" .. name .. "-barrel"
		names[#names + 1] = "kr-burn-" .. name
		names[#names + 1] = "maraxsis-fluid-void-" .. name
		names[#names + 1] = "fu_burn_" .. name .. "-barrel_recipe"
		names[#names + 1] = "item-" .. name .. "-barrel-panglia_crushing"
		names[#names + 1] = "yeet-item-" .. name .. "-barrel"
	end
	return names
end

local additional_derived_names = {
	["item-with-entity-data/gr_magnet_tanker"] = {
		"yeet-item-with-entity-data-gr_magnet_tanker",
		"yeet-item-with-entity-data-bioluminescent-gr_magnet_tanker",
		"bioluminescent-gr_magnet_tanker-recycling", "bioluminescent-gr_magnet_tanker-macerating",
	},
	["item-with-entity-data/gr_magnet_tanker_pre"] = {
		"yeet-item-with-entity-data-gr_magnet_tanker_pre",
		"yeet-item-with-entity-data-bioluminescent-gr_magnet_tanker_pre",
		"bioluminescent-gr_magnet_tanker_pre-recycling", "bioluminescent-gr_magnet_tanker_pre-macerating",
	},
	["item/ei-burner-quarry"] = {
		"bioluminescent-ei-burner-quarry-recycling", "bioluminescent-ei-burner-quarry-macerating",
		"fu_burn_bioluminescent-ei-burner-quarry_recipe", "yeet-item-bioluminescent-ei-burner-quarry",
		"item-bioluminescent-ei-burner-quarry-panglia_crushing",
	},
	["item/ei-heat-steel-furnace"] = {
		"bioluminescent-ei-heat-steel-furnace-recycling", "bioluminescent-ei-heat-steel-furnace-macerating",
		"fu_burn_bioluminescent-ei-heat-steel-furnace_recipe", "yeet-item-bioluminescent-ei-heat-steel-furnace",
		"item-bioluminescent-ei-heat-steel-furnace-panglia_crushing",
	},
	["item/ei-resonance-synthesizer"] = {
		"bioluminescent-ei-resonance-synthesizer-recycling", "bioluminescent-ei-resonance-synthesizer-macerating",
		"fu_burn_bioluminescent-ei-resonance-synthesizer_recipe", "yeet-item-bioluminescent-ei-resonance-synthesizer",
		"harene-infused-ei-resonance-synthesizer-recycling",
		"item-bioluminescent-ei-resonance-synthesizer-panglia_crushing",
	},
}

local function add_source(sources, seen, proto_type, name, froms, to)
	local key = proto_type .. "\0" .. name
	if not seen[key] and #froms > 0 and to and #to > 0 then
		seen[key] = true
		sources[#sources + 1] = {type = proto_type, name = name, froms = froms, to = to}
	end
end

local function get_sources()
	local sources, seen = {}, {}
	local alternatives = require("prototypes.ui.distinct_icons.final_icons_alt")
	for _, record in ipairs(final_icons.records) do
		local froms = {}
		local from = from_layers(record)
		if from then froms[#froms + 1] = from end
		local alternate = alternatives[record.type .. "/" .. record.name]
		if alternate then froms[#froms + 1] = from_layers({from = alternate}) end
		add_source(sources, seen, record.type, record.name, froms, record_layers(record))
	end
	for _, record in ipairs(queue_icons) do
		local from = from_layers(record)
		add_source(sources, seen, record.type, record.name, from and {from} or {}, record_layers(record))
	end
	for _, module_name in ipairs(legacy_modules) do
		local module = require(module_name)
		for _, rule in ipairs(module.rules) do
			local from = from_layers(rule)
			add_source(sources, seen, rule.type, rule.name, from and {from} or {}, record_layers(rule))
		end
	end
	return sources
end

local function candidate_names(source)
	local names = derived_names(source.name, source.type)
	for _, name in ipairs(additional_derived_names[source.type .. "/" .. source.name] or {}) do
		names[#names + 1] = name
	end
	if source.type == "fluid" then
		-- Factorio barrel recipes are named after the fluid item plus the barrel suffix.
		names[#names + 1] = "fill-" .. source.name .. "-barrel"
		names[#names + 1] = "empty-" .. source.name .. "-barrel"
	end
	return names
end

function M.data_final_fixes()
	local applied, already, skipped, seen = 0, 0, 0, {}
	local sources = get_sources()
	for _, source in ipairs(sources) do
		local prototypes = data.raw[source.type]
		local prototype = prototypes and prototypes[source.name]
		if prototype and prototype.icons and rules.same_icons(prototype.icons, source.to, source.type == "technology" and 256 or 64) and #source.to > 0 then
			local source_layers = {}
			for _, layer in ipairs(source.to) do source_layers[#source_layers + 1] = rules.copy_layer(layer) end
			for _, name in ipairs(candidate_names(source)) do
				local recipe = data.raw.recipe and data.raw.recipe[name]
				if recipe and not seen[recipe] then
					seen[recipe] = true
					local result, reason = replace_source(recipe, source.froms, source_layers, source.type == "technology" and 256 or 64)
					if result == true then
						applied = applied + 1
						log("razi: derived icon recipe " .. name .. " changed")
					elseif result == "already" then already = already + 1
					else skipped = skipped + 1; log("razi-protocol: derived icons skipped " .. name .. ": " .. reason) end
				end
			end
			if source.type == "fluid" then
				local barrel = data.raw.item and data.raw.item[source.name .. "-barrel"]
				if barrel then
					local result, reason = replace_source(barrel, source.froms, source_layers, 64)
					if result == true then
						applied = applied + 1
						log("razi: derived icon item " .. source.name .. "-barrel changed")
					elseif result == "already" then already = already + 1
					else skipped = skipped + 1; log("razi-protocol: derived icons skipped " .. (source.name .. "-barrel") .. ": " .. reason) end
				end
			end
		end
	end
	log("razi: derived icons rebuilt " .. applied .. ", already " .. already .. ", skipped " .. skipped)
end

return M
