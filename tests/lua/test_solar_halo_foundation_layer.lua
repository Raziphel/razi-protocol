package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(value, message)
	if not value then error(message, 2) end
end

local logs = {}
rawset(_G, "log", function(message) logs[#logs + 1] = message end)

local function setup(tile)
	logs = {}
	local raw = {tile = {}, ["collision-layer"] = {}}
	if tile then raw.tile["halo-foundation"] = tile end
	rawset(_G, "data", {
		raw = raw,
		extend = function(_, prototypes)
			for _, prototype in ipairs(prototypes) do
				raw[prototype.type] = raw[prototype.type] or {}
				raw[prototype.type][prototype.name] = prototype
			end
		end,
	})
	return raw
end

local foundation_layer = require("prototypes.fixes.Solar-Halo.foundation_layer")

local raw = setup({collision_mask = {layers = {}}})
foundation_layer.data_final_fixes()
check(raw["collision-layer"]["razi-halo-foundation"], "the collision layer was not created")
check(raw.tile["halo-foundation"].collision_mask.layers["razi-halo-foundation"],
	"the collision layer was not added to the foundation")
check(#logs == 1 and logs[1] == "razi-protocol: halo-foundation got its own collision layer",
	"the new layer should be logged once")
foundation_layer.data_final_fixes()
check(#logs == 1, "a repeated pass should not log again")

raw = setup({collision_mask = {layers = {ground_tile = true}}})
foundation_layer.data_final_fixes()
check(raw.tile["halo-foundation"].collision_mask.layers.ground_tile
	and not raw.tile["halo-foundation"].collision_mask.layers["razi-halo-foundation"] and #logs == 0,
	"a foundation that already has a layer should stay unchanged")

raw = setup(nil)
foundation_layer.data_final_fixes()
check(raw["collision-layer"]["razi-halo-foundation"] == nil and #logs == 0,
	"the layer should not be created when the foundation is absent")

raw = setup({})
foundation_layer.data_final_fixes()
check(raw["collision-layer"]["razi-halo-foundation"] == nil and #logs == 0,
	"the layer should not be created when the foundation has no collision mask")

print("test_solar_halo_foundation_layer: ok")
