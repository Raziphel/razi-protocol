---@diagnostic disable: need-check-nil, param-type-mismatch
-- Every module named in a require exists. A migration runs only on an old save, and a missing module there stops the
-- load of that save while new maps, tests and data dumps all pass, so this reads the files instead of running them.
local function check(ok, message)
	if not ok then
		error(message, 2)
	end
end

local ROOTS = {prototypes = true, scripts = true, lib = true, settings = true}

local function exists(path)
	local file = io.open(path, "r")
	if file then
		file:close()
		return true
	end
	return false
end

check(exists("lib/story_slots.lua") and not exists("scripts/story/slots.lua"),
	"Story slot metadata belongs in lib/story_slots.lua")

local missing, seen = {}, 0
local pipe = io.popen("find . -type f -name '*.lua' -not -path './.git/*'")
check(pipe, "Cannot list the Lua files")
for path in pipe:lines() do
	local file = io.open(path, "r")
	check(file, "Cannot read " .. path)
	local text = file:read("*a")
	file:close()
	for _, pattern in ipairs({'require%s*%(?%s*"([^"]+)"', "require%s*%(?%s*'([^']+)'"}) do
		for name in text:gmatch(pattern) do
			local root = name:match("^([%w_]+)[%./]")
			-- a name that ends in a dot is the start of a concatenated path: a test builds those
			if ROOTS[root] and not name:find("%.$") then
				seen = seen + 1
				local target = (name:gsub("%.", "/"))
				if not exists(target .. ".lua") and not exists(target .. "/init.lua") then
					missing[#missing + 1] = path .. " -> " .. name
				end
			end
		end
	end
end
pipe:close()

check(seen > 500, "Expected the scan to see the requires of the mod, saw " .. seen)
check(#missing == 0, "Modules that do not exist:\n" .. table.concat(missing, "\n"))

-- Runtime modules must not reach data prototypes or call require from a
-- function. Factorio only allows module loading during the main chunk.
local function read_source(path)
	local file = assert(io.open(path, "r"))
	local source = file:read("*a")
	file:close()
	return source
end

local function module_path(name)
	local root = name:match("^([%w_]+)[%./]")
	if not ROOTS[root] then return nil end
	local path = name:gsub("%.", "/")
	if exists(path .. ".lua") then return path .. ".lua" end
	if exists(path .. "/init.lua") then return path .. "/init.lua" end
	return nil
end

local function require_names(source)
	local names = {}
	for _, pattern in ipairs({'require%s*%(?%s*"([^\"]+)"', "require%s*%(?%s*'([^']+)'"}) do
		for name in source:gmatch(pattern) do names[#names + 1] = name end
	end
	return names
end

local runtime_files, runtime_seen = {}, {}
local queue = {"control.lua"}
while #queue > 0 do
	local path = table.remove(queue)
	if not runtime_seen[path] then
		runtime_seen[path] = true
		local source = read_source(path)
		runtime_files[#runtime_files + 1] = path
		for _, name in ipairs(require_names(source)) do
			local target = module_path(name)
			if target then queue[#queue + 1] = target end
		end
	end
end

local lua = arg and arg[-1]
check(type(lua) == "string" and #lua > 0, "Could not find the Lua 5.2 executable from arg[-1]")
local luac = lua:gsub("[^/]+$", "luac")
check(exists(luac), "Could not find Lua 5.2 luac beside " .. lua)
local function quote(value)
	return "'" .. value:gsub("'", "'\\''") .. "'"
end

local nested_requires = {}
for _, path in ipairs(runtime_files) do
	local output = io.popen(quote(luac) .. " -p -l " .. quote(path) .. " 2>&1")
	check(output, "Could not inspect bytecode for " .. path)
	local nested = false
	for line in output:lines() do
		if line:match("^main%s+<") then
			nested = false
		elseif line:match("^function%s+<") then
			nested = true
		elseif nested and line:find('GETTABUP%s+.*_ENV "require"') then
			nested_requires[#nested_requires + 1] = path .. ": " .. line
		end
	end
	check(output:close(), "luac failed to inspect " .. path)
end
check(not exists("luac.out"), "luac wrote luac.out while listing bytecode")
check(#nested_requires == 0,
	"Runtime functions must not call require:\n" .. table.concat(nested_requires, "\n"))

print("test_module_paths: ok")
