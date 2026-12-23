-- Hidden dependencies keep data-stage patches behind the mods whose prototypes they change.
-- Run from the mod root:
--   lua5.2 tests/lua/test_dependencies_order.lua
local function check(ok, message)
	if not ok then
		error(message, 2)
	end
end

local info_file = assert(io.open("info.json", "r"))
local info = info_file:read("*a")
info_file:close()

local dependency_block = info:match('"dependencies"%s*:%s*(%b[])')
check(dependency_block, "info.json has no dependencies array")

local dependency_entries = {}
local dependency_names = {}
for entry in dependency_block:gmatch('"([^"]+)"') do
	dependency_entries[entry] = true
	local name = entry:gsub("^%(%?%)%s*", ""):gsub("^[+?!~]+%s*", "")
	name = name:gsub("%s+>=%s+.*$", "")
	if name ~= "" then dependency_names[name] = true end
end

for _, name in ipairs({"dea-dia-system", "pelagos", "Flare Stack"}) do
	check(dependency_entries["(?) " .. name], name .. " must be a hidden optional dependency without a version")
end

for _, name in ipairs({"usnr", "Arachnids_enemy", "Electric_flying_enemies"}) do
	check(dependency_entries["(?) " .. name], name .. " must be a hidden optional dependency without a version")
end

-- These source checks are intentionally not load-order dependencies. The
-- remaining omissions have an upstream ordering, no data-stage patch, or an
-- intentional cycle documented by the compatibility audit.
local dependency_exceptions = {
	IridescentIndustry = "required by Arcanyx when its integration is present",
	["crushing-industry"] = "loaded through source planet dependencies where supported",
	["module-category-defaults"] = "required by source modules that use the shared defaults",
	Toxic_biters = "optional enemy integration; no explicit load-order requirement",
	["heavy-trucks-autopilot"] = "dependency was intentionally removed; keep its guarded compatibility",
	["quality-asteroids"] = "the compatibility module returns before changing prototypes",
	["space-route-overlay"] = "it declares razi-protocol as a hidden dependency; adding the reverse edge cycles",
	["planetaris-dyes"] = "it changes pipe connections in data-updates, before our data-final-fixes",
}

local nexus_fork = "Nexus-" .. "Updated"
local threat_fork = "Nexus-Threat-" .. "Updated"
check(not dependency_block:find(nexus_fork, 1, true), "dependencies still mention the Nexus fork")
check(not dependency_block:find(threat_fork, 1, true), "dependencies still mention the Nexus Threat fork")

local files = io.popen("find prototypes scripts -type f -name '*.lua' -print")
if not files then
	error("could not list Lua sources")
end
local referenced_mods = {}
for path in files:lines() do
	local filename = tostring(path)
	local file = assert(io.open(filename, "r"))
	local source = file:read("*a")
	file:close()
	check(not source:find(nexus_fork, 1, true), filename .. " still mentions the Nexus fork")
	check(not source:find(threat_fork, 1, true), filename .. " still mentions the Nexus Threat fork")
	if filename:match("^prototypes/") then
		local searchable = " " .. source
		for previous, name in searchable:gmatch('([^%w_.])mods%s*%[%s*"([^\"]+)"%s*%]') do
			if previous ~= "." then referenced_mods[name] = true end
		end
		for previous, name in searchable:gmatch("([^%w_.])mods%s*%[%s*'([^']+)'%s*%]") do
			if previous ~= "." then referenced_mods[name] = true end
		end
	end
end
check(files:close(), "could not finish scanning Lua sources")

for name in pairs(referenced_mods) do
	check(dependency_names[name] or dependency_exceptions[name],
		"mods[\"" .. name .. "\"] needs an info.json dependency or an explicit exception")
end
for name in pairs(dependency_exceptions) do
	check(referenced_mods[name], "stale dependency exception for " .. name)
end

print("test_dependencies_order: ok")
