local upgrade_loops = {}

-- An upgrade chain that comes back to its start: the upgrade planner then replaces the best machine of the chain with its
-- worst one. The link from a machine to a slower one is cut, the rest of the chain stays.
-- * kr-superior-lane-splitter -> wood-lane-splitter: lane-balancers 1.3.0 links every new lane splitter to the one it made
--   last (data.lua:115-121), and Lignumis 2.13.4 adds its wooden one after all others
--   (prototypes/compatibility/lane-balancers.lua:6-11), then links it to the yellow one. Without Krastorio 2 the turbo one
--   gets the link.
-- * fu_miner_4 -> fu_miner_2: 248k-Redux 2.1.55 copies the first miner with its next_upgrade and does not clear it
--   (prototypes/fusion/fu_miner.lua:163-176).
local SPEEDS = {
	["lane-splitter"] = "speed",
	["assembling-machine"] = "crafting_speed",
}

local function returns_to(prototypes, name)
	local seen = {}
	local current = prototypes[name].next_upgrade
	while current and prototypes[current] and not seen[current] do
		if current == name then
			return true
		end
		seen[current] = true
		current = prototypes[current].next_upgrade
	end
	return false
end

function upgrade_loops.data_final_fixes()
	for type_name, field in pairs(SPEEDS) do
		local prototypes = data.raw[type_name] or {}
		local cut = {}
		for name, prototype in pairs(prototypes) do
			local target = prototype.next_upgrade and prototypes[prototype.next_upgrade]
			if target and prototype[field] and target[field] and target[field] < prototype[field]
				and returns_to(prototypes, name) then
				cut[#cut + 1] = name
			end
		end
		table.sort(cut)
		for _, name in ipairs(cut) do
			log("razi-protocol: " .. name .. " no longer upgrades to the slower " .. prototypes[name].next_upgrade)
			prototypes[name].next_upgrade = nil
		end
	end
end

return upgrade_loops
