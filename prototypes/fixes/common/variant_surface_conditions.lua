local variant_surface_conditions = {}

-- Copies of an entity made before another mod limited the entity miss the
-- limit and stand where the base cannot. The logistic and construction mode
-- copies of the Krastorio 2 roboports and Tellus' roboport variants miss the
-- dust condition that Arig puts on the roboport (data-updates.lua:56-61) and
-- the pressure minimum of Cerys. The copy takes the conditions of its base;
-- conditions on properties the base does not limit stay.
--
-- The same holds for more kinds of copy:
-- - the rigor-module assembler copies of the two recyclers miss the Ribbonia ban (mad-ai <= 0, banlist.lua:47);
-- - the minimal rails of minimalist-rails need gravity 0.1, the vanilla rails 1, so rails stood on Cerys (0.15) with
--   rail-minimal only (minimalist-rails/data-updates.lua:9-29). No rails on Cerys, as in vanilla;
-- - Abacayba_Moon_of_Nauvis_0.0.51/prototypes/entity/abacayba_rail.lua defines Itaverax rails without the condition
--   Nuclear Steps adds to straight-rail (mod-compatibility/cerys-moon-of-fulgora.lua:28-49).
local roboports = {
	["roboport"] = true,
	["kr-big-roboport"] = true,
	["kr-small-roboport"] = true
}

local nuclear_minimal_rail_types = {
	["straight-rail"] = true,
	["curved-rail-a"] = true,
	["curved-rail-b"] = true,
	["half-diagonal-rail"] = true,
}

local function by_property(conditions)
	local result = {}
	for _, condition in pairs(conditions or {}) do
		result[condition.property] = condition
	end

	return result
end

local function same(left, right)
	return left and right and left.min == right.min and left.max == right.max
end

local function deep_copy(value)
	if type(value) ~= "table" then return value end
	local result = {}
	for key, child in pairs(value) do result[deep_copy(key)] = deep_copy(child) end
	return result
end

local function same_conditions(left, right)
	local left_by_property, right_by_property = by_property(left), by_property(right)
	for property, condition in pairs(left_by_property) do
		if not same(condition, right_by_property[property]) then return false end
	end
	for property in pairs(right_by_property) do
		if not left_by_property[property] then return false end
	end
	return true
end

local function nuclear_space_train_rule(rules)
	for _, rule in pairs(rules or {}) do
		if rule.colliding_tiles and rule.colliding_tiles.layers
			and rule.colliding_tiles.layers.forbid_space_train == true then
			return rule
		end
	end
	return nil
end

-- The copy takes the conditions of its base; conditions on properties the base does not limit stay. Also used by
-- prototypes/fixes/planet-rabbasca/ears_surface_conditions.lua.
function variant_surface_conditions.sync(copy, base)
	if not copy or not base or not base.surface_conditions then
		return
	end

	local wanted = {}
	local own = by_property(copy.surface_conditions)
	local base_conditions = by_property(base.surface_conditions)
	for _, condition in ipairs(base.surface_conditions) do
		wanted[#wanted + 1] = {property = condition.property, min = condition.min, max = condition.max}
	end
	for _, condition in ipairs(copy.surface_conditions or {}) do
		if not base_conditions[condition.property] then
			wanted[#wanted + 1] = condition
		end
	end

	local changed = false
	for property, condition in pairs(by_property(wanted)) do
		changed = changed or not same(own[property], condition)
	end
	if changed then
		copy.surface_conditions = wanted
		log("razi-protocol: " .. copy.name .. " takes the surface conditions of " .. base.name)
	end
end

local function base_name_of(name)
	if name:find("^tellus%-roboport") then
		return "roboport"
	end

	return name:match("^(.+)%-logistic%-mode$") or name:match("^(.+)%-construction%-mode$") or name
end

local function sync_roboports()
	for name, roboport in pairs(data.raw.roboport or {}) do
		local base_name = base_name_of(name)
		if base_name ~= name and roboports[base_name] then
			variant_surface_conditions.sync(roboport, data.raw.roboport[base_name])
		end
	end
end

local function sync_rigor_recyclers()
	for _, name in pairs({"recycler", "steam-recycler"}) do
		variant_surface_conditions.sync(
			data.raw["assembling-machine"] and data.raw["assembling-machine"][name .. "__rigor-module"],
			data.raw.furnace and data.raw.furnace[name]
		)
	end
end

function variant_surface_conditions.sync_minimal_rails()
	if not (mods and mods["minimalist-rails"]) then return end
	local nuclear_steps = mods["nuclear-steps"] ~= nil
	for type_name, prototypes in pairs(data.raw) do
		if type_name:find("rail", 1, true) then
			local names = {}
			for name in pairs(prototypes) do names[#names + 1] = name end
			table.sort(names)
			for _, name in ipairs(names) do
				local rail = prototypes[name]
				local base_name = name:match("^(.+)%-minimal$")
				local base = base_name and prototypes[base_name]
				if base then
					if nuclear_steps and nuclear_minimal_rail_types[type_name] then
						if not same_conditions(rail.surface_conditions, base.surface_conditions) then
							rail.surface_conditions = base.surface_conditions and deep_copy(base.surface_conditions) or nil
							log("razi-protocol: " .. rail.name .. " takes the surface conditions of " .. base.name)
						end

						local rule = nuclear_space_train_rule(base.tile_buildability_rules)
						if rule and not nuclear_space_train_rule(rail.tile_buildability_rules) then
							rail.tile_buildability_rules = rail.tile_buildability_rules or {}
							rail.tile_buildability_rules[#rail.tile_buildability_rules + 1] = deep_copy(rule)
							log("razi-protocol: " .. rail.name .. " takes the Nuclear Steps foundation rule of " .. base.name)
						end
					else
						variant_surface_conditions.sync(rail, base)
					end
				end
			end
		end
	end
end

function variant_surface_conditions.sync_itaverax_rails()
	if not (mods and mods["nuclear-steps"]) then return end
	local rails = {
		{"straight-rail", "itaverax-straight-rail"},
		{"half-diagonal-rail", "itaverax-half-diagonal-rail"},
		{"curved-rail-a", "itaverax-curved-rail-a"},
		{"curved-rail-b", "itaverax-curved-rail-b"},
	}
	for _, pair in ipairs(rails) do
		local prototypes = data.raw[pair[1]] or {}
		local copy, base = prototypes[pair[2]], prototypes[pair[1]]
		local has_radiation = false
		for _, condition in ipairs((copy and copy.surface_conditions) or {}) do
			if condition.property == "cerys-ambient-radiation" then
				has_radiation = true
				break
			end
		end
		if copy and base and not has_radiation then
			for _, condition in ipairs(base.surface_conditions or {}) do
				if condition.property == "cerys-ambient-radiation" then
					copy.surface_conditions = copy.surface_conditions or {}
					copy.surface_conditions[#copy.surface_conditions + 1] = deep_copy(condition)
					log("razi-protocol: " .. copy.name .. " takes the Cerys radiation condition of " .. base.name)
					break
				end
			end
		end
	end
end

function variant_surface_conditions.sync_panglia_inserters()
	if not (data and data.raw and data.raw.inserter) then return end
	local names = {}
	for name in pairs(data.raw.inserter) do
		if name:match("^(.+)_panglia_fast_version$") then names[#names + 1] = name end
	end
	table.sort(names)
	for _, name in ipairs(names) do
		local base_name = name:match("^(.+)_panglia_fast_version$")
		variant_surface_conditions.sync(data.raw.inserter[name], data.raw.inserter[base_name])
	end
end

function variant_surface_conditions.data_final_fixes()
	sync_roboports()
	sync_rigor_recyclers()
	variant_surface_conditions.sync_minimal_rails()
end

return variant_surface_conditions
