-- nuclear-steps_0.4.1/prototypes/technology.lua:640-665,669-695 defines the white-hole
-- and Gargante discoveries with impossible-science-pack, which the mod labels as locked.
-- Hide those discoveries so they cannot block progression.
local impossible_discoveries = {}

local DISCOVERIES = {
	"planet-discovery-white-hole",
	"planet-discovery-gargante-black-hole",
}

local function needs_impossible_pack(technology)
	for _, ingredient in ipairs(technology.unit and technology.unit.ingredients or {}) do
		if (ingredient.name or ingredient[1]) == "impossible-science-pack" then
			return true
		end
	end
	return false
end

function impossible_discoveries.data_final_fixes()
	if not (mods and mods["nuclear-steps"]) then
		return
	end

	local technologies = data and data.raw and data.raw.technology or {}
	for _, name in ipairs(DISCOVERIES) do
		local technology = technologies[name]
		if technology and not technology.hidden and needs_impossible_pack(technology) then
			technology.hidden = true
			log("razi-protocol: Nuclear Steps: " .. name .. " is hidden, its price uses impossible-science-pack")
		end
	end
end

return impossible_discoveries
