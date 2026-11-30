-- Checks that the migrations of merged fluids carry both barrels of each fluid: shared_fluids.lua hides
-- <fluid>-barrel and <fluid>-titanium-barrel (pelagos makes the second for every barrelled fluid).
-- Run from the mod root: tests/run.sh

local function check(ok, message)
	if not ok then
		error(message, 2)
	end
end

for _, path in ipairs({ "migrations/merged-materials.json", "migrations/shared-fluids.json" }) do
	local file = assert(io.open(path, "r"))
	local source = file:read("*a")
	file:close()
	local fluids = source:match('"fluid"%s*:%s*(%b[])')
	check(fluids, path .. " has no fluid section")
	local count = 0
	for old, new in fluids:gmatch('%[%s*"([^"]+)"%s*,%s*"([^"]+)"%s*%]') do
		count = count + 1
		for _, suffix in ipairs({ "-barrel", "-titanium-barrel" }) do
			local pair = '["' .. old .. suffix .. '", "' .. new .. suffix .. '"]'
			check(source:find(pair, 1, true), path .. " misses " .. pair)
		end
	end
	check(count > 0, path .. " has no fluid pairs")
end

print("test_merged_materials_migration: ok")
