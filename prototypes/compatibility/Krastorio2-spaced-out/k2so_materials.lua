local k2so_materials = {}

-- Materials K2SO renames to kr-<name> and hides (enforce-k2-items.lua:3-12).
local materials = {"oxygen", "hydrogen", "chlorine", "ammonia", "lithium"}

function k2so_materials.retired(fluids)
	local retired = {}
	for _, material in ipairs(materials) do
		local old = fluids[material]
		local replacement = fluids["kr-" .. material]
		if old and old.hidden and replacement and not replacement.hidden then
			retired[#retired + 1] = material
		end
	end
	return retired
end

return k2so_materials
