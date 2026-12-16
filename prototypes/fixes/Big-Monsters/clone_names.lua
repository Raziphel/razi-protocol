local clone_names = {}

-- mferrari_lib 0.7.8 gives its enemy clones the base enemies' names
-- (prototypes/gleba_enemy_variants.lua:23,37; prototypes/vulcanus_enemy_variant.lua:189-190).
-- Give the clones their distinct names from the approved locale table.
local clones = {
	["segmented-unit"] = {
		["mf_big-demolisher"] = "big-demolisher",
		["mf_medium-demolisher"] = "medium-demolisher",
		["mf_small-demolisher"] = "small-demolisher",
	},
	["unit-spawner"] = {
		["mf-gleba-spawner"] = "gleba-spawner",
		["mf-gleba-spawner-small"] = "gleba-spawner-small",
	},
	["unit"] = {
		["bm-big-wriggler-pentapod"] = "big-wriggler-pentapod",
		["bm-medium-wriggler-pentapod"] = "medium-wriggler-pentapod",
		["bm-small-wriggler-pentapod"] = "small-wriggler-pentapod",
	},
	["spider-unit"] = {
		["bm-big-stomper-pentapod"] = "big-stomper-pentapod",
		["bm-big-strafer-pentapod"] = "big-strafer-pentapod",
		["bm-medium-stomper-pentapod"] = "medium-stomper-pentapod",
		["bm-medium-strafer-pentapod"] = "medium-strafer-pentapod",
		["bm-small-stomper-pentapod"] = "small-stomper-pentapod",
		["bm-small-strafer-pentapod"] = "small-strafer-pentapod",
	},
}

function clone_names.data_final_fixes()
	for prototype_type, names in pairs(clones) do
		for clone_name, base_name in pairs(names) do
			local prototype = data.raw[prototype_type] and data.raw[prototype_type][clone_name]
			local expected = {"entity-name." .. base_name}
			if prototype and type(prototype.localised_name) == "table"
				and prototype.localised_name[1] == expected[1]
				and prototype.localised_name[2] == nil then
				prototype.localised_name = {"entity-name." .. clone_name}
				log("razi-protocol: " .. clone_name .. " uses its own entity name")
			end
		end
	end
end

return clone_names
