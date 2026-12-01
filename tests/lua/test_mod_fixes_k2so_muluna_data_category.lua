---@diagnostic disable: missing-fields, assign-type-mismatch, need-check-nil
-- The Muluna data category declared in data-updates (fixes/Krastorio2-spaced-out/muluna_data_category.lua) on a mocked data.raw.
-- Run from the mod root with the library bootstrap:
--   LUA_INIT=@tests/lua/razi_lib_bootstrap.lua RAZI_LIB_PATH=<RaziLib> lua5.2 tests/lua/test_mod_fixes_k2so_muluna_data_category.lua
package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(ok, message)
	if not ok then
		error(message, 2)
	end
end

local CATEGORY = "crafting-with-fluid-and-data"
---@type string[]
local logged = {}

local function run(raw)
	logged = {}
	rawset(_G, "log", function(text) logged[#logged + 1] = text end)
	local data_table = {raw = raw}
	function data_table:extend(prototypes)
		for _, prototype in ipairs(prototypes) do
			self.raw[prototype.type] = self.raw[prototype.type] or {}
			self.raw[prototype.type][prototype.name] = prototype
		end
	end
	rawset(_G, "data", data_table)
	package.loaded["prototypes.fixes.Krastorio2-spaced-out.muluna_data_category"] = nil
	require("prototypes.fixes.Krastorio2-spaced-out.muluna_data_category").data_updates()
	return raw
end

local function assembler(categories)
	return {["kr-advanced-assembling-machine"] = {type = "assembling-machine", name = "kr-advanced-assembling-machine",
		crafting_categories = categories}}
end

-- a machine lists the category before it exists: the category is declared and logged
do
	local raw = run({["assembling-machine"] = assembler({"crafting", CATEGORY}), ["recipe-category"] = {crafting = {}}})
	local declared = raw["recipe-category"][CATEGORY]
	check(declared ~= nil, "category not declared")
	check(declared.type == "recipe-category" and declared.order == "a[fluid]-b[data]", "category values differ from Muluna's")
	check(#logged == 1 and string.find(logged[1], "kr-advanced-assembling-machine", 1, true), "declaration not logged")
end

-- the category already exists: it is left as it is
do
	local existing = {type = "recipe-category", name = CATEGORY, order = "z"}
	local raw = run({["assembling-machine"] = assembler({CATEGORY}), ["recipe-category"] = {[CATEGORY] = existing}})
	check(raw["recipe-category"][CATEGORY] == existing, "existing category replaced")
	check(#logged == 0, "logged with an existing category")
end

-- no machine lists it (no Krastorio 2 Spaced Out or no Muluna): nothing is declared
do
	local raw = run({["assembling-machine"] = assembler({"crafting"})})
	check(raw["recipe-category"] == nil or raw["recipe-category"][CATEGORY] == nil, "declared without a machine")
	check(#logged == 0, "logged without a machine")
end

-- a pack without machines or categories: nothing fails
do
	run({})
	check(#logged == 0, "logged in an empty pack")
end

print("k2so muluna data category: ok")
