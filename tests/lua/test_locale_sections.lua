local files = io.popen("ls locale/*/*.cfg 2>/dev/null")

for listed_path in files:lines() do
	local path = tostring(listed_path)
	local file, open_error = io.open(path, "r")
	if not file then error("Cannot read " .. path .. ": " .. tostring(open_error)) end
	local contents = file:read("*a"):gsub("^\239\187\191", "")
	file:close()

	local sections = {}
	local keys = {}
	local section
	local line_number = 0

	for line in contents:gmatch("([^\n]*)\n?") do
		line_number = line_number + 1
		local value = line:gsub("\r$", ""):match("^%s*(.-)%s*$")
		if value ~= "" and not value:match("^[#;]") then
			local header = value:match("^%[(.-)%]$")
			if header then
				header = header:match("^%s*(.-)%s*$")
				assert(not sections[header], path .. ":" .. line_number .. ": duplicate section " .. header)
				sections[header] = line_number
				section = header
			else
				local name = value:match("^([^=]+)=")
				if name then
					name = name:match("^%s*(.-)%s*$")
					local key = (section or "<root>") .. "." .. name
					assert(not keys[key], path .. ":" .. line_number .. ": duplicate key " .. key)
					keys[key] = line_number
				end
			end
		end
	end
end

files:close()
print("test_locale_sections: ok")
