local M = {}

local function differs(old, current)
	return old == nil or old.default_value ~= current.default_value
end

local function alternate(setting)
	local default = setting.default_value
	if setting.type == "bool-setting" then
		return not default
	end
	if setting.type == "color-setting" then return nil end
	local values = setting.allowed_values
	if type(values) == "table" then
		for _, value in ipairs(values) do
			if value ~= default then return value end
		end
		return nil
	end
	if setting.type == "string-setting" then return nil end
	if setting.maximum_value ~= nil and setting.maximum_value ~= default then return setting.maximum_value end
	if setting.minimum_value ~= nil and setting.minimum_value ~= default then return setting.minimum_value end
	return default + 1
end

function M.select(old, current)
	local toggles = {}
	for name, setting in pairs(current or {}) do
		if setting.mod == "razi-protocol" and setting.setting_type == "startup" and differs(old and old[name], setting) then
			local value = alternate(setting)
			if value ~= nil then toggles[name] = value end
		end
	end
	return toggles
end

return M
