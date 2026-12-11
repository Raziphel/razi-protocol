-- Steps 03 and 04 remove pending from their pairs; step 08 verifies that no pending entries remain.
package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(ok, message)
	if not ok then error(message, 2) end
end

local expected = {
	{from = "fu_gold_ingot", to = "ei-gold-ingot", method = "chain", pending = false},
	{from = "fu_lead_ingot", to = "ei-lead-ingot", method = "chain", pending = false},
	{from = "fu_neodym_ingot", to = "ei-neodym-ingot", method = "chain", pending = false},
	{from = "fu_lead_ore", to = "lead-ore", method = "chain", pending = false},
	{from = "holmium-powder", to = "foliax-holmium-powder", method = "chain", pending = false},
	{from = "foliax-alumina", to = "alumina", method = "json", pending = false},
	{from = "fu_carbon_fiber", to = "carbon-fiber", method = "json", pending = false},
	{from = "ei-rocket-control-unit", to = "ribbonia-rocket-control-unit", method = "json", pending = false},
}

-- N1: fi_neodym remains distinct because the shared neodymium ID opens three profitable loops.

local definitions = require("prototypes.compatibility.common.merges.definitions")

local function find_chain(source)
	for _, chain in ipairs(definitions.chains or {}) do
		if chain.kind == "items" then
			local owner = chain.members and chain.members[1]
			for _, member in ipairs(chain.members or {}) do
				if member.name == source then return chain, owner end
			end
		end
	end
	return nil
end

local function find_json(source)
	for _, merge in ipairs(definitions.items or {}) do
		if merge.from == source then return merge end
	end
	return nil
end

local pending_count = 0
for _, pair in ipairs(expected) do
	local chain, owner = find_chain(pair.from)
	local merge = find_json(pair.from)
	if pair.pending then
		pending_count = pending_count + 1
		check(chain == nil and merge == nil,
			pair.from .. ": declared, remove pending from test_merges_pass2_coverage.lua")
	else
		if pair.method == "chain" then
			check(chain ~= nil, pair.from .. " is missing from definitions.chains")
			check(owner and owner.name == pair.to,
				pair.from .. " must be owned by " .. pair.to .. " in the all-mods chain")
		else
			if not merge then
				error(pair.from .. " is missing from definitions.items", 2)
			end
			check(merge.to == pair.to, pair.from .. " must map to owner " .. pair.to)
			check(merge.migration == "merged-dupes-pass2.json",
				pair.from .. " must use migrations/merged-dupes-pass2.json")
		end
	end
end

print("test_merges_pass2_coverage: ok (" .. pending_count .. " pending)")
