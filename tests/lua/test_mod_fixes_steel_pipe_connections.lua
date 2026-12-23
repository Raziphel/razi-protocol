-- Steel-pipe connections restored by prototypes/fixes/common/steel_pipe_connections.lua.
package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(ok, message)
	if not ok then error(message, 2) end
end

local logs = {}
rawset(_G, "log", function(message) logs[#logs + 1] = message end)

local function run(raw, active_mods)
	rawset(_G, "data", { raw = raw })
	rawset(_G, "mods", active_mods or {})
	package.loaded["prototypes.fixes.common.steel_pipe_connections"] = nil
	require("prototypes.fixes.common.steel_pipe_connections").data_final_fixes()
end

local function box(categories, connection_type)
	return { volume = 100, pipe_connections = { {
		flow_direction = "input", direction = 0, position = { -1, 2 },
		connection_type = connection_type, connection_category = categories,
	} } }
end

local function categories(box_value, index)
	return box_value.pipe_connections[index or 1].connection_category
end

local function same_categories(actual, expected)
	if type(actual) ~= "table" or #actual ~= #expected then return false end
	for index, value in ipairs(expected) do
		if actual[index] ~= value then return false end
	end
	return true
end

local steel_raw = { pipe = { ["kr-steel-pipe"] = {} }, ["assembling-machine"] = {
	plant = { fluid_box = box({ "fusion-plasma", "default", "fusion-generator", "fusion-reactor" }) },
} }
run(steel_raw)
check(same_categories(categories(steel_raw["assembling-machine"].plant.fluid_box),
	{ "fusion-plasma", "default", "fusion-generator", "fusion-reactor", "kr-steel-pipe" }),
	"existing categories keep their order and steel is appended")
check(rawget(steel_raw["assembling-machine"].plant.fluid_box, "connection_category") == nil,
	"the fluid box itself has no connection category")

local cryogenic = { fluid_boxes = {
	first = box({ "fusion-plasma", "default" }),
	second = box({ "fusion-plasma", "default" }),
	third = box({ "fusion-plasma", "default" }),
} }
run({ pipe = { ["kr-steel-pipe"] = {} }, ["assembling-machine"] = { ["cryogenic-plant"] = cryogenic } })
for _, key in ipairs({ "first", "second", "third" }) do
	check(same_categories(categories(cryogenic.fluid_boxes[key]), { "fusion-plasma", "default", "kr-steel-pipe" }),
		"all cryogenic fluid boxes are repaired: " .. key)
end

local split_box = { volume = 100, pipe_connections = {
	{ flow_direction = "input", direction = 0, position = { -1, 2 }, connection_category = { "default" } },
	{ flow_direction = "input", direction = 0, position = { -1, 2 },
		connection_type = "underground", connection_category = { "default" } },
} }
run({ pipe = { ["kr-steel-pipe"] = {} }, machine = { split = { fluid_box = split_box } } })
check(categories(split_box)[2] == "kr-steel-pipe" and same_categories(categories(split_box, 2), { "default" }),
	"only the normal connection changes in a box with two connections")

local raw = { pipe = { ["kr-steel-pipe"] = {} }, ["fusion-reactor"] = {
	core = { input_fluid_box = box("default") }, missing = { fluid_box = box(nil) },
	curie = { fluid_box = box({ "curie-expanse-reactor" }) }, data = { fluid_box = box("data") },
	empty = { fluid_box = box({}) }, no_connections = { fluid_box = { volume = 100 } },
} }
logs = {}
run(raw)
check(same_categories(categories(raw["fusion-reactor"].core.input_fluid_box), { "default", "kr-steel-pipe" }),
	"string category becomes a list with steel appended")
check(same_categories(categories(raw["fusion-reactor"].missing.fluid_box), { "default", "kr-steel-pipe" }),
	"missing category becomes default with steel appended")
check(categories(raw["fusion-reactor"].curie.fluid_box)[1] == "curie-expanse-reactor"
	and categories(raw["fusion-reactor"].data.fluid_box) == "data"
	and #categories(raw["fusion-reactor"].empty.fluid_box) == 0,
	"ports without default stay unchanged")
check(#logs == 2, "only default and missing-category ports are logged")

raw = { pipe = { ["kr-steel-pipe"] = {} }, machine = {
	underground = { fluid_box = box({ "default" }, "underground") },
	linked = { fluid_box = box({ "default" }, "linked") },
	normal = { fluid_box = box({ "default" }, "normal") },
	unspecified = { fluid_box = box({ "default" }) },
} }
logs = {}
run(raw)
check(categories(raw.machine.underground.fluid_box)[2] == nil and categories(raw.machine.linked.fluid_box)[2] == nil,
	"underground and linked connections are untouched")
check(categories(raw.machine.normal.fluid_box)[2] == "kr-steel-pipe"
	and categories(raw.machine.unspecified.fluid_box)[2] == "kr-steel-pipe" and #logs == 2,
	"normal and unspecified connection types change")

for _, field in ipairs({ "fluid_box", "input_fluid_box", "output_fluid_box", "fuel_fluid_box", "oxidizer_fluid_box" }) do
	local prototype = { [field] = box({ "default" }) }
	run({ pipe = { ["kr-steel-pipe"] = {} }, machine = { test = prototype } })
	check(categories(prototype[field])[2] == "kr-steel-pipe", field .. " is repaired")
end
for _, port in ipairs({ "fluid_boxes", "energy_source.fluid_box", "energy_source.output_fluid_box" }) do
	local prototype = {}
	if port == "fluid_boxes" then
		prototype.fluid_boxes = { false, named_box = box({ "default" }) }
	else
		local field = string.match(port, "[^.]+$")
		prototype.energy_source = { type = "fluid", [field] = box({ "default" }) }
	end
	run({ pipe = { ["kr-steel-pipe"] = {} }, machine = { test = prototype } })
	local target = port == "fluid_boxes" and prototype.fluid_boxes.named_box or prototype.energy_source
	if port ~= "fluid_boxes" then target = prototype.energy_source[string.match(port, "[^.]+$")] end
	check(categories(target)[2] == "kr-steel-pipe", port .. " is repaired")
end
local malformed_connections = { input_fluid_box = { volume = 100, pipe_connections = {
	false, { connection_category = "default" },
} } }
run({ pipe = { ["kr-steel-pipe"] = {} }, machine = { test = malformed_connections } })
check(categories(malformed_connections.input_fluid_box, 2)[2] == "kr-steel-pipe",
	"a non-table pipe connection is skipped safely")
logs = {}
run({ pipe = { ["kr-steel-pipe"] = {} }, machine = { test = {
	input_fluid_box = { volume = 100, pipe_connections = { false } },
} } })
check(#logs == 0, "a non-table connection is not logged as changed")
local electric = { energy_source = { type = "electric", fluid_box = box({ "default" }),
	output_fluid_box = box({ "default" }) } }
run({ pipe = { ["kr-steel-pipe"] = {} }, machine = { electric = electric } })
check(categories(electric.energy_source.fluid_box)[2] == nil
	and categories(electric.energy_source.output_fluid_box)[2] == nil, "electric sources are ignored")

raw = { pipe = { ["kr-steel-pipe"] = {}, ordinary = { fluid_box = box({ "default" }) } },
	machine = { burner = { fluid_box = box({ "default" }) },
		broken_list = { fluid_boxes = { false, box({ "default" }) } } },
	["pipe-to-ground"] = { ground = { fluid_box = box({ "default" }) } },
	["burner-generator"] = { burner = { fluid_box = box({ "default" }) } } }
run(raw)
check(categories(raw.pipe.ordinary.fluid_box)[2] == nil
	and categories(raw["pipe-to-ground"].ground.fluid_box)[2] == nil
	and categories(raw["burner-generator"].burner.fluid_box)[2] == nil
	and categories(raw.machine.burner.fluid_box)[2] == "kr-steel-pipe"
	and categories(raw.machine.broken_list.fluid_boxes[2])[2] == "kr-steel-pipe",
	"excluded types stay untouched and non-table fluid boxes are safe")

local shared = { "default" }
raw = { pipe = { ["kr-steel-pipe"] = {}, ordinary = { fluid_box = box(shared) } },
	machine = { ordinary = { fluid_box = box(shared) } } }
run(raw)
check(#shared == 1 and categories(raw.pipe.ordinary.fluid_box)[1] == "default",
	"shared category lists are copied")

local dyed_names = { "cryogenic-plant", "bioluminescent-cryogenic-plant", "harene-infused-cryogenic-plant" }
local prototypes = { other = { fluid_box = box({ "default" }) } }
for _, name in ipairs(dyed_names) do
	prototypes[name] = { fluid_box = box({ "default" }) }
end
for _, name in ipairs({ "a", "b", "c", "d", "e", "f", "g", "h" }) do
	prototypes[name] = { fluid_box = box({ "default" }) }
end
local many_types = {
	pipe = { ["kr-steel-pipe"] = {} }, ["assembling-machine"] = prototypes,
	boiler = { zeta = { fluid_box = box({ "default" }) } },
	beacon = { alpha = { fluid_box = box({ "default" }) } },
	container = { beta = { fluid_box = box({ "default" }) } },
	["electric-energy-interface"] = { gamma = { fluid_box = box({ "default" }) } },
	furnace = { delta = { fluid_box = box({ "default" }) } },
	lab = { epsilon = { fluid_box = box({ "default" }) } },
	["mining-drill"] = { eta = { fluid_box = box({ "default" }) } },
}
logs = {}
run(many_types, { ["planetaris-dyes"] = "1.0.8" })
local dye_categories = { "default", "kr-steel-pipe", "pipe-red", "pipe-blue", "pipe-green", "pipe-yellow", "pipe-cyan", "pipe-magenta" }
for _, name in ipairs(dyed_names) do
	check(same_categories(categories(prototypes[name].fluid_box), dye_categories), name .. " gets six dye categories")
end
check(same_categories(categories(prototypes.other.fluid_box), { "default", "kr-steel-pipe" }),
	"other machines get steel but not dye categories")
local expected = {
	"razi-protocol: assembling-machine/a takes steel pipes again",
	"razi-protocol: assembling-machine/b takes steel pipes again",
	"razi-protocol: assembling-machine/bioluminescent-cryogenic-plant takes steel pipes again",
	"razi-protocol: assembling-machine/c takes steel pipes again",
	"razi-protocol: assembling-machine/cryogenic-plant takes steel pipes again",
	"razi-protocol: assembling-machine/d takes steel pipes again",
	"razi-protocol: assembling-machine/e takes steel pipes again",
	"razi-protocol: assembling-machine/f takes steel pipes again",
	"razi-protocol: assembling-machine/g takes steel pipes again",
	"razi-protocol: assembling-machine/h takes steel pipes again",
	"razi-protocol: assembling-machine/harene-infused-cryogenic-plant takes steel pipes again",
	"razi-protocol: assembling-machine/other takes steel pipes again",
	"razi-protocol: beacon/alpha takes steel pipes again",
	"razi-protocol: boiler/zeta takes steel pipes again",
	"razi-protocol: container/beta takes steel pipes again",
	"razi-protocol: electric-energy-interface/gamma takes steel pipes again",
	"razi-protocol: furnace/delta takes steel pipes again",
	"razi-protocol: lab/epsilon takes steel pipes again",
	"razi-protocol: mining-drill/eta takes steel pipes again",
}
check(#logs == #expected, "every changed prototype logs once")
for index, line in ipairs(expected) do check(logs[index] == line, "sorted log line " .. index) end
logs = {}
require("prototypes.fixes.common.steel_pipe_connections").data_final_fixes()
check(#logs == 0, "second pass is idempotent")

raw = { pipe = {}, ["assembling-machine"] = { ["cryogenic-plant"] = { fluid_box = box({ "default" }) } } }
logs = {}
run(raw, { unrelated = "1.0.0" })
check(#categories(raw["assembling-machine"]["cryogenic-plant"].fluid_box) == 1 and #logs == 0,
	"no dyes are added without Planetaris Dyes")
raw = { pipe = {}, ["assembling-machine"] = { ["cryogenic-plant"] = { fluid_box = box({ "default" }) } } }
logs = {}
run(raw, { ["planetaris-dyes"] = "1.0.8" })
check(same_categories(categories(raw["assembling-machine"]["cryogenic-plant"].fluid_box),
	{ "default", "pipe-red", "pipe-blue", "pipe-green", "pipe-yellow", "pipe-cyan", "pipe-magenta" })
	and logs[1] == "razi-protocol: assembling-machine/cryogenic-plant takes dyed pipes again",
	"dye categories and log work without K2 steel pipes")
local no_steel_raw = { pipe = {}, ["fusion-reactor"] = { core = { fluid_box = box({ "default" }) } } }
run(no_steel_raw)
check(categories(no_steel_raw["fusion-reactor"].core.fluid_box)[2] == nil, "no K2 steel pipe means no steel category")
run({})
rawset(_G, "data", nil)
package.loaded["prototypes.fixes.common.steel_pipe_connections"] = nil
require("prototypes.fixes.common.steel_pipe_connections").data_final_fixes()
rawset(_G, "data", { raw = nil })
require("prototypes.fixes.common.steel_pipe_connections").data_final_fixes()

local init = assert(io.open("prototypes/fixes/init.lua", "r"))
local source = init:read("*a")
init:close()
local roboport = assert(source:find('require("prototypes.fixes.common.roboport_space")', 1, true))
local repair = assert(source:find('require("prototypes.fixes.common.steel_pipe_connections")', 1, true))
check(roboport < repair, "repair is wired after roboport_space")
print("mod_fixes_steel_pipe_connections: ok")
