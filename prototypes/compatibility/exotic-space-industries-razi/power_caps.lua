local M = {}

-- Chapter benchmarks: beetlejuice uses kr-advanced-steam-turbine (200 MW), and deep-space uses
-- kr-antimatter-reactor (3 GW), following the approved 248k comparisons.
-- The ESI measurements came from the 2026-11-30 pack dump: 400 MW at exotic-space-industries-razi/prototypes/quantum_age/big-turbine.lua:62
-- (configured at exotic-space-industries-razi/lib/data.lua:283) and 100 GW at exotic-space-industries-razi/prototypes/exotic_age/black-hole.lua:257.
local caps = {
	{
		type = "generator",
		name = "ei-big-turbine",
		path = "max_power_output",
		from = "400MW",
		to = "200MW",
	},
	{
		type = "electric-energy-interface",
		name = "ei-energy-extractor-pylon",
		path = "energy_source.output_flow_limit",
		from = "100GW",
		to = "3GW",
	},
}

local function note(message)
	if log then
		log("razi-protocol: esi: " .. message)
	end
end

local function field_at_path(prototype, path)
	local current = prototype
	local parent
	local key

	for segment in path:gmatch("[^%.]+") do
		if type(current) ~= "table" then
			return nil, nil, nil
		end
		parent = current
		key = segment
		current = current[key]
	end

	return current, parent, key
end

local function display(value)
	if value == nil then
		return "nil"
	end
	return tostring(value)
end

function M.data_final_fixes()
	if not (mods and mods["exotic-space-industries-razi"]) then
		return
	end

	for _, cap in ipairs(caps) do
		local prototypes = data.raw[cap.type] or {}
		local prototype = prototypes[cap.name]
		if prototype then
			local current, parent, key = field_at_path(prototype, cap.path)
			if parent and current == cap.from then
				parent[key] = cap.to
				note("set " .. cap.name .. " " .. cap.path .. " to " .. cap.to)
			else
				note(cap.name .. " " .. cap.path .. " is " .. display(current)
					.. ", expected " .. display(cap.from) .. ", left as is")
			end
		end
	end

	local turbine = data.raw.generator and data.raw.generator["ei-big-turbine"]
	if turbine and turbine.max_power_output == "200MW" and turbine.scale_fluid_usage ~= true then
		-- Without scaling, ESI's turbine consumes steam at its 400 MW rate at every output level.
		-- Scaling fluid use makes consumption follow the capped max_power_output.
		turbine.scale_fluid_usage = true
		note("set ei-big-turbine scale_fluid_usage to true")
	end
end

return M
