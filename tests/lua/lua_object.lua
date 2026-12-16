-- A small Lua 5.2 stand-in for read-only Factorio LuaObjects.
return function(fields)
	local handle = io.tmpfile()
	debug.setmetatable(handle, {
		__index = fields,
		__newindex = function()
			error("read-only LuaObject")
		end
	})
	return handle
end
