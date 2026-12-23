local early_bullet_upgrades = {}

local TECHNOLOGIES = {"physical-projectile-damage-1", "weapon-shooting-speed-1"}

-- Krastorio2 2.1.4 adds this prerequisite to both upgrades (prototypes/updates/base/technologies.lua:31,50),
-- although Lignumis makes wood science the only research ingredient for these first upgrades.
function early_bullet_upgrades.data_final_fixes()
	local technologies = data.raw.technology
	if not (mods and mods["lignumis"] and mods["Krastorio2-spaced-out"] and technologies) then
		return
	end

	for _, name in ipairs(TECHNOLOGIES) do
		local technology = technologies[name]
		local unit = technology and technology.unit
		local ingredients = unit and unit.ingredients
		---@type any
		local ingredient = type(ingredients) == "table" and ingredients[1]
		if type(ingredients) == "table" and #ingredients == 1 and type(ingredient) == "table"
			and (ingredient[1] == "wood-science-pack" or ingredient.name == "wood-science-pack") then
			local prerequisites = technology.prerequisites or {}
			if #prerequisites > 1 then
				for index = #prerequisites, 1, -1 do
					if prerequisites[index] == "automation-science-pack" then
						table.remove(prerequisites, index)
						technology.prerequisites = prerequisites
						log("razi-protocol: " .. name .. " no longer requires automation-science-pack before Nauvis")
						break
					end
				end
			end
		end
	end
end

return early_bullet_upgrades
