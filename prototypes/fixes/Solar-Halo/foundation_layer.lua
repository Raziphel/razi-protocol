-- Solar-Halo_1.2.4/space/data.lua:267-275 defines halo-foundation with an empty collision mask.
-- Maraxsis tile rules reject that mask even without required_tiles, so the station foundation needs its own layer.
local foundation_layer = {}

local LAYER = "razi-halo-foundation"

function foundation_layer.data_final_fixes()
	if not (data and data.raw and data.raw.tile) then
		return
	end

	local tile = data.raw.tile["halo-foundation"]
	local layers = tile and tile.collision_mask and tile.collision_mask.layers
	if type(layers) ~= "table" or next(layers) ~= nil then
		return
	end

	if not (data.raw["collision-layer"] and data.raw["collision-layer"][LAYER]) then
		data:extend({{type = "collision-layer", name = LAYER}})
	end
	layers[LAYER] = true
	log("razi-protocol: halo-foundation got its own collision layer")
end

return foundation_layer
