---@diagnostic disable: missing-fields, need-check-nil, inject-field, undefined-field
package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(ok, message)
	if not ok then
		error(message, 2)
	end
end

local function make_world(options)
	options = options or {}
	local results = {
		{ type = "item", name = "iron-gear-wheel", amount = 1, shared_probability = { min = 0, max = 0.2 } },
		{ type = "item", name = "holmium-ore", amount = 1, shared_probability = { min = 0.59, max = 0.6 } },
	}
	if options.extra_result then
		results[#results + 1] = { type = "item", name = options.extra_result, amount = 1, independent_probability = 0.01 }
	end
	local logs = {}
	rawset(_G, "data", {
		raw = {
			item = options.no_ore and {} or { ["tin-ore"] = {} },
			recipe = { ["scrap-recycling"] = { results = results } },
		},
	})
	rawset(_G, "mods", options.no_mod and { ["space-age"] = "2.1.25" }
		or { bztin = "2.1.16", ["space-age"] = "2.1.25" })
	rawset(_G, "log", function(message)
		logs[#logs + 1] = message
	end)
	package.loaded["prototypes.compatibility.bztin.fulgora_scrap_tin"] = nil
	require("prototypes.compatibility.bztin.fulgora_scrap_tin").data_updates()
	return data.raw.recipe["scrap-recycling"].results, logs
end

local function tin_results(results)
	local found = {}
	for _, result in ipairs(results) do
		if result.name == "tin-ore" then
			found[#found + 1] = result
		end
	end
	return found
end

local results, logs = make_world()
local tin = tin_results(results)
check(#tin == 1 and tin[1].type == "item" and tin[1].amount == 1 and tin[1].independent_probability == 0.015
	and tin[1].shared_probability == nil, "scrap gives tin ore at 1.5 % beside the shared table")
check(#results == 3 and results[2].name == "holmium-ore", "the other scrap results stay as they were")
check(#logs == 1 and logs[1] == "razi-protocol: bz: scrap-recycling gives tin-ore at 0.015", "the change is logged")

-- A second run adds nothing.
require("prototypes.compatibility.bztin.fulgora_scrap_tin").data_updates()
check(#tin_results(data.raw.recipe["scrap-recycling"].results) == 1, "the pass runs once")

-- If BZ itself put tin into the scrap (its bypass off), razi adds nothing.
for _, name in ipairs({ "tinned-cable", "solder", "tin-plate", "tin-ore" }) do
	results = make_world({ extra_result = name })
	check(#results == 3, "no razi tin when the scrap already gives " .. name)
end

-- Without BZ Tin or its ore, the scrap stays vanilla.
for _, options in ipairs({ { no_mod = true }, { no_ore = true } }) do
	results, logs = make_world(options)
	check(#tin_results(results) == 0 and #logs == 0, "no tin without BZ Tin and its ore")
end

print("test_bz_fulgora_scrap_tin: ok")
