-- K2 2.1.4 skips the string category (prototypes/final-fixes/steel-pipe-connectivity.lua:6-14).
-- Skewer Shattered Planet 1.0.42 replaces cryogenic categories (vanilla-changes-final.lua:5-10);
-- Rabbasca 0.24.6 does the same (compatibility/vesta-final-fixes.lua:5-10).
-- Nuclear Steps 0.4.6 uses a string (prototypes/entity/fast-neutron-reactor.lua:138).
-- K2 also misses energy_source.output_fluid_box, the lead output of the Nuclear Steps heat exchanger.
local M = {}

local steel_category = "kr-steel-pipe"
local dyed_categories = { "pipe-red", "pipe-blue", "pipe-green", "pipe-yellow", "pipe-cyan", "pipe-magenta" }
local dyed_plants = {
	["cryogenic-plant"] = true,
	["bioluminescent-cryogenic-plant"] = true,
	["harene-infused-cryogenic-plant"] = true,
}

local function has_category(categories, wanted)
	if type(categories) == "table" then
		for _, category in ipairs(categories) do
			if category == wanted then
				return true
			end
		end
	end
	return false
end

local function connection_categories(connection)
	if connection.connection_category == nil then
		return { "default" }
	end
	if type(connection.connection_category) == "string" then
		return { connection.connection_category }
	end
	if type(connection.connection_category) == "table" then
		return connection.connection_category
	end
	return {}
end

local function repair_connection(connection, add_steel, add_dyes)
	if type(connection) ~= "table" then
		return false, false
	end
	if connection.connection_type ~= nil and connection.connection_type ~= "normal" then
		return false, false
	end
	local categories = connection_categories(connection)
	if not has_category(categories, "default") then
		return false, false
	end

	local steel_added = add_steel and not has_category(categories, steel_category)
	local dyes_added = false
	if add_dyes then
		for _, category in ipairs(dyed_categories) do
			if not has_category(categories, category) then
				dyes_added = true
			end
		end
	end
	if not steel_added and not dyes_added then
		return false, false
	end

	local updated = {}
	for _, category in ipairs(categories) do
		updated[#updated + 1] = category
	end
	if steel_added then
		updated[#updated + 1] = steel_category
	end
	if add_dyes then
		for _, category in ipairs(dyed_categories) do
			if not has_category(updated, category) then
				updated[#updated + 1] = category
			end
		end
	end
	connection.connection_category = updated
	return steel_added, dyes_added
end

local function data_final_fixes()
	if not data or type(data.raw) ~= "table" then
		return
	end
	local raw = data.raw
	local add_steel = raw.pipe ~= nil and raw.pipe[steel_category] ~= nil
	local add_dyes = mods and mods["planetaris-dyes"] ~= nil
	local types = {}
	for prototype_type in pairs(raw) do
		if prototype_type ~= "pipe" and prototype_type ~= "pipe-to-ground" and prototype_type ~= "burner-generator" then
			types[#types + 1] = prototype_type
		end
	end
	table.sort(types)

	for _, prototype_type in ipairs(types) do
		local prototypes = raw[prototype_type]
		if type(prototypes) == "table" then
			local names = {}
			for name in pairs(prototypes) do
				names[#names + 1] = name
			end
			table.sort(names)
			for _, name in ipairs(names) do
				local prototype = prototypes[name]
				if type(prototype) == "table" then
					local plant_dyes = add_dyes and prototype_type == "assembling-machine" and dyed_plants[name] == true
					local steel_changed, dyes_changed = false, false
					local function repair(box)
						if type(box) == "table" and type(box.pipe_connections) == "table" then
							for _, connection in pairs(box.pipe_connections) do
								local steel, dyes = repair_connection(connection, add_steel, plant_dyes)
								steel_changed = steel_changed or steel
								dyes_changed = dyes_changed or dyes
							end
						end
					end
					for _, field in ipairs({ "fluid_box", "input_fluid_box", "output_fluid_box", "fuel_fluid_box", "oxidizer_fluid_box" }) do
						repair(prototype[field])
					end
					if type(prototype.fluid_boxes) == "table" then
						for _, box in pairs(prototype.fluid_boxes) do
							repair(box)
						end
					end
					local energy_source = prototype.energy_source
					if type(energy_source) == "table" and energy_source.type == "fluid" then
						repair(energy_source.fluid_box)
						repair(energy_source.output_fluid_box)
					end
					if steel_changed then
						log("razi-protocol: " .. prototype_type .. "/" .. name .. " takes steel pipes again")
					elseif dyes_changed then
						log("razi-protocol: " .. prototype_type .. "/" .. name .. " takes dyed pipes again")
					end
				end
			end
		end
	end
end

M.data_final_fixes = data_final_fixes
return M
