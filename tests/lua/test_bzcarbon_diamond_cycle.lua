---@diagnostic disable: lowercase-global, need-check-nil
package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(ok, message)
	if not ok then
		error(message, 2)
	end
end

local module_name = "prototypes.fixes.PlanetAthos.bzcarbon_diamond_cycle"

local function load(active_mods, prerequisites)
	local technology = prerequisites and {name = "diamond-processing", prerequisites = prerequisites}
	local raw = {technology = {["diamond-processing"] = technology}}
	rawset(_G, "data", {raw = raw, extend = function(_, prototypes)
		for _, prototype in ipairs(prototypes) do
			raw[prototype.type] = raw[prototype.type] or {}
			raw[prototype.type][prototype.name] = prototype
		end
	end})
	rawset(_G, "mods", active_mods)
	rawset(_G, "log", function() end)
	package.loaded[module_name] = nil
	return require(module_name), technology
end

local all = {bzcarbon = "2.0.23", PlanetAthos = "1.1.3"}

local fix, technology = load(all, {"atomacer", "ionit-liquefaction"})
fix.data()
check(#technology.prerequisites == 0, "the Nexus diamond-processing waits for nothing during the data-updates of other mods")
table.insert(technology.prerequisites, "added-meanwhile")
fix.data_updates()
check(table.concat(technology.prerequisites, ",") == "atomacer,ionit-liquefaction,added-meanwhile",
	"our data-updates puts the prerequisites back and keeps the ones added meanwhile")
check(next(data.raw["mod-data"]) == nil, "the saved list leaves the prototypes")

fix, technology = load(all, {"advanced-material-processing-2"})
fix.data()
check(#technology.prerequisites == 1, "bzcarbon's own diamond-processing is left alone")

fix, technology = load({PlanetAthos = "1.1.3"}, {"atomacer", "ionit-liquefaction"})
fix.data()
check(#technology.prerequisites == 2, "without bzcarbon nothing changes")

fix = load(all, nil)
fix.data()
fix.data_updates()

print("test_bzcarbon_diamond_cycle: ok")
