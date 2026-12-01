-- Krastorio 2 2.1.4 takes rocket-fuel off the prerequisites of rocket-silo (prototypes/updates/base/technologies.lua:72),
-- but the rocket part of the pack still needs rocket fuel. The silo could then be researched before the rocket fuel it
-- needs to launch anything. It requires rocket-fuel again when its rocket part needs the fuel and nothing before the
-- silo requires that technology, unless rocket-fuel itself comes after the silo.
local rocket_silo_rocket_fuel = {}

local function needs_fuel(recipe)
	for _, ingredient in ipairs(recipe and recipe.ingredients or {}) do
		if ingredient.name == "rocket-fuel" then
			return true
		end
	end
	return false
end

-- Whether the technology requires `name`, directly or through its prerequisites.
local function requires(technologies, start, name)
	local seen, queue = {}, {start}
	while #queue > 0 do
		local technology = technologies[table.remove(queue)]
		for _, prerequisite in ipairs(technology and technology.prerequisites or {}) do
			if prerequisite == name then
				return true
			end
			if not seen[prerequisite] then
				seen[prerequisite] = true
				queue[#queue + 1] = prerequisite
			end
		end
	end
	return false
end

function rocket_silo_rocket_fuel.data_final_fixes()
	local technologies = data.raw.technology or {}
	local silo = technologies["rocket-silo"]
	if silo and technologies["rocket-fuel"] and needs_fuel((data.raw.recipe or {})["rocket-part"])
		and not requires(technologies, "rocket-silo", "rocket-fuel")
		and not requires(technologies, "rocket-fuel", "rocket-silo") then
		silo.prerequisites = silo.prerequisites or {}
		table.insert(silo.prerequisites, "rocket-fuel")
		log("razi-protocol: rocket-silo requires rocket-fuel, which its rocket part needs")
	end
end

return rocket_silo_rocket_fuel
