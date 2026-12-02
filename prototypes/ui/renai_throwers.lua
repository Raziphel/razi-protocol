local renai_throwers = {}

-- RenaiTransportation puts its items in the Logistics and Combat tabs (prototypes/TabSortingStuff.lua of 2.3.5) and,
-- with its startup setting RTModdedThrowers on by default, makes a thrower of every inserter (data-final-fixes.lua:
-- 937-1005). With razi and its dependencies that is 39 throwers, more with the optional mods. This is a choice of razi,
-- not a mistake of Renai: the throwers keep the six base inserters Renai uses when RTModdedThrowers is off, and all of
-- Renai moves to a tab of its own.
--
-- The other throwers are hidden by prototypes/fixes/RenaiTransportation/thrower_hidden_base.lua, which reads `kept`
-- below; built ones keep working. RTModdedThrowers stays as the player set it: with it off, Renai would not make the
-- modded throwers at all and built ones would vanish from saves.

---Inserters whose throwers stay visible.
renai_throwers.kept = {
	["burner-inserter"] = true,
	["inserter"] = true,
	["fast-inserter"] = true,
	["long-handed-inserter"] = true,
	["bulk-inserter"] = true,
	["stack-inserter"] = true,
}

local GROUP = "razi-renai"

-- Renai subgroups and their order in the tab; RTZiplineStuff comes from Combat.
local SUBGROUPS = {
	{ name = "throwers", order = "a" },
	{ name = "RT", order = "b" },
	{ name = "RTCannonStuff", order = "c" },
	{ name = "RTTrainStuff", order = "d" },
	{ name = "RTZiplineStuff", order = "e" },
}

-- The group each subgroup has in Renai; a subgroup that another mod moved stays where it is.
local SOURCE_GROUPS = {
	throwers = "logistics",
	RT = "logistics",
	RTCannonStuff = "logistics",
	RTTrainStuff = "logistics",
	RTZiplineStuff = "combat",
}

function renai_throwers.data_final_fixes()
	if not mods["RenaiTransportation"] then
		return
	end
	local subgroups = data.raw["item-subgroup"] or {}

	local moved = {}
	for _, entry in ipairs(SUBGROUPS) do
		local subgroup = subgroups[entry.name]
		if subgroup and subgroup.group == SOURCE_GROUPS[entry.name] then
			moved[#moved + 1] = { subgroup = subgroup, order = entry.order }
		end
	end
	if #moved == 0 then
		return
	end

	if not (data.raw["item-group"] and data.raw["item-group"][GROUP]) then
		data:extend({
			{
				type = "item-group",
				name = GROUP,
				localised_name = { "item-group-name." .. GROUP },
				icon = "__RenaiTransportation__/graphics/technology/ThrowerTech.png",
				icon_size = 256,
				-- right after the razi infrastructure tab
				order = "c[logistics]-c[renai]",
			},
		})
	end
	for _, entry in ipairs(moved) do
		log("razi-protocol: Renai subgroup " .. entry.subgroup.name .. " moves from " .. entry.subgroup.group
			.. " to " .. GROUP)
		entry.subgroup.group = GROUP
		entry.subgroup.order = entry.order
	end
end

return renai_throwers
