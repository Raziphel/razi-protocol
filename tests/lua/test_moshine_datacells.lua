-- Data cells grow only in the processing grid (prototypes/fixes/Moshine/moshine_datacells.lua).
package.path = "./?.lua;./?/init.lua;" .. package.path
local support = require("tests.lua.loops_support")
local check = support.check

local cells = {"datacell-equation", "datacell-dna-raw", "bm-datacell-warp-path"}
local function has(list, name)
	for _, entry in ipairs(list) do
		if entry == name then return true end
	end
	return false
end

local raw = support.install({}, {})
raw.item = {["tree-seed"] = {stack_size = 10, plant_result = "tree-plant"}}
for _, cell in ipairs(cells) do
	raw.item[cell] = {stack_size = 200, plant_result = cell .. "-plant"}
end
raw["agricultural-tower"] = {
	["processing-grid"] = {accepted_seeds = {cells[1], cells[2], cells[3]}},
	["bioluminescent-processing-grid"] = {accepted_seeds = {cells[1], cells[2], cells[3]}},
	["agricultural-tower"] = {accepted_seeds = {"tree-seed", cells[1], cells[2], cells[3]}},
	["burner-agricultural-tower"] = {},
}
rawset(_G, "mods", {Moshine = "1.2.14"})
rawset(_G, "table", setmetatable({deepcopy = function(list) return {table.unpack(list)} end}, {__index = table}))

require("prototypes.fixes.Moshine.moshine_datacells").data_final_fixes()

local towers = raw["agricultural-tower"]
for _, cell in ipairs(cells) do
	check(has(towers["processing-grid"].accepted_seeds, cell), "The processing grid lost " .. cell)
	check(has(towers["bioluminescent-processing-grid"].accepted_seeds, cell), "The copy of the processing grid lost " .. cell)
	check(not has(towers["agricultural-tower"].accepted_seeds, cell), "The plain tower still plants " .. cell)
	check(not has(towers["burner-agricultural-tower"].accepted_seeds, cell), "A tower without a list still plants " .. cell)
end
check(has(towers["agricultural-tower"].accepted_seeds, "tree-seed") and has(towers["burner-agricultural-tower"].accepted_seeds, "tree-seed"),
	"A tower lost an ordinary seed")
print("test_moshine_datacells: ok")
