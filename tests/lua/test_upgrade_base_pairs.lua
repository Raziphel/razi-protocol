---@diagnostic disable: need-check-nil, undefined-field
package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(ok, message)
	if not ok then error(message, 2) end
end

local expected = dofile("tests/load/upgrade-base/merge-pairs.lua")
local definitions = require("prototypes.compatibility.common.merges.definitions")
check(#expected == 2, "upgrade fixture must keep exactly the reviewed merge pairs")

local runtime
for _, chain in ipairs(definitions.chains) do
	if chain.kind == "items" then
		for index = 1, #chain.members - 1 do
			if chain.members[index].name == "plutonium-238"
				and chain.members[index + 1].name == "ske_plutonium_238" then
				runtime = true
			end
		end
	end
end
check(runtime, "runtime pair must be adjacent in the ordered item chain")

local json_pair
for _, pair in ipairs(definitions.items) do
	if pair.from == "platin-plate" and pair.to == "platinum-plate"
		and pair.migration == "merged-nexus.json" then json_pair = true end
end
check(json_pair, "JSON pair must use the Nexus save migration")
check(expected[1].from == "ske_plutonium_238" and expected[1].to == "plutonium-238"
	and expected[1].kind == "runtime", "fixture runtime pair must match the reviewed chain")
check(expected[2].from == "platin-plate" and expected[2].to == "platinum-plate"
	and expected[2].kind == "json" and expected[2].since == "3.7.0",
	"fixture JSON pair must match the reviewed item pair and include its first version")

for _, pair in ipairs(expected) do
	if pair.kind == "json" then
		check(type(pair.since) == "string" and pair.since:match("^%d+%.%d+%.%d+$"),
			"every JSON fixture pair must include its first version")
	end
end

local selector = dofile("tests/load/upgrade-base/toggles.lua")
local function setting(kind, default, extra)
	local value = {mod = "razi-protocol", setting_type = "startup", type = kind, default_value = default}
	for key, entry in pairs(extra or {}) do value[key] = entry end
	return value
end

local old = {same = setting("bool-setting", false), changed = setting("bool-setting", false)}
local current = {
	same = setting("bool-setting", false),
	changed = setting("bool-setting", true),
	new = setting("bool-setting", false),
	bounded = setting("int-setting", 1, {minimum_value = 1, maximum_value = 3}),
	unbounded = setting("double-setting", 0.5),
	choices = setting("string-setting", "one", {allowed_values = {"one", "two"}}),
	unknown = setting("string-setting", "same", {allowed_values = {"same"}}),
	color = setting("color-setting", {r = 1, g = 0, b = 0}),
}
local selected = selector.select(old, current)
check(selected.same == nil, "matching old and current defaults do not toggle")
check(selected.changed == false and selected.new == true, "boolean default changes and new settings toggle")
check(selected.bounded == 3 and selected.unbounded == 1.5 and selected.choices == "two",
	"bounded, unbounded and allowed-value settings choose alternates")
check(selected.unknown == nil and selected.color == nil, "unsupported settings are skipped")

return true
