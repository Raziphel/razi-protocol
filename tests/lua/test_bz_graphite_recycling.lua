---@diagnostic disable: inject-field

local function check(ok, message)
	if not ok then
		error(message, 2)
	end
end

local module_name = "prototypes.compatibility.bzcarbon.graphite_recycling"

local function install(options)
	options = options or {}
	rawset(_G, "mods", options.mods)
	rawset(_G, "data", { raw = options.raw or {} })
	local logs = {}
	rawset(_G, "log", function(message)
		logs[#logs + 1] = message
	end)
	package.loaded[module_name] = nil
	return require(module_name), logs
end

local raw = {
	recipe = {
		graphite = { auto_recycle = false },
		["graphite-synthesis"] = {},
	},
}
local recycling, logs = install({ mods = { bzcarbon = "2.0.23" }, raw = raw })
recycling.data()
check(raw.recipe["graphite-synthesis"].redo_recycling == true,
	"BZ Carbon marks graphite synthesis when PlanetAthos graphite cannot be recycled")
check(#logs == 1 and logs[1] == "razi-protocol: graphite-synthesis is marked for the recycling rebuild of BZ: "
	.. "PlanetAthos's graphite recipe has auto_recycle = false", "the graphite recycling mark is logged once")

for _, auto_recycle in ipairs({ true, "unset" }) do
	local recipe = { graphite = {}, ["graphite-synthesis"] = {} }
	if auto_recycle ~= "unset" then
		recipe.graphite.auto_recycle = auto_recycle
	end
	local module, case_logs = install({ mods = { bzcarbon = "2.0.23" }, raw = { recipe = recipe } })
	module.data()
	check(recipe["graphite-synthesis"].redo_recycling == nil and #case_logs == 0,
		"graphite synthesis is unchanged unless graphite.auto_recycle is false")
end

local without_bz_raw = { recipe = { graphite = { auto_recycle = false }, ["graphite-synthesis"] = {} } }
local without_bz, without_bz_logs = install({ mods = {}, raw = without_bz_raw })
without_bz.data()
check(without_bz_raw.recipe["graphite-synthesis"].redo_recycling == nil and #without_bz_logs == 0,
	"graphite synthesis is unchanged without BZ Carbon")

local already_marked_raw = {
	recipe = {
		graphite = { auto_recycle = false },
		["graphite-synthesis"] = { redo_recycling = true },
	},
}
local already_marked, already_marked_logs = install({
	mods = { bzcarbon = "2.0.23" },
	raw = already_marked_raw,
})
already_marked.data()
check(already_marked_raw.recipe["graphite-synthesis"].redo_recycling == true and #already_marked_logs == 0,
	"an existing recycling mark is preserved without a duplicate log line")

for _, recipe in ipairs({ {}, { graphite = { auto_recycle = false } }, { ["graphite-synthesis"] = {} } }) do
	local module, case_logs = install({ mods = { bzcarbon = "2.0.23" }, raw = { recipe = recipe } })
	module.data()
	check(#case_logs == 0, "missing graphite prototypes are skipped")
end
