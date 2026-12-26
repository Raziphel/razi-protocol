local M = {}

-- Space Age keeps the vanilla locomotive and wagons off space platforms with gravity >= 1
-- (space-age/base-data-updates.lua:173-198). nuclear-steps takes that condition off the trains and leaves the limit to
-- the rails, signals and stops, which go on heavy space platform foundation only
-- (nuclear-steps_0.4.6/data-updates/rail-network-in-space.lua:31-64). YIR 1.4.0 defines rolling stock without a gravity
-- condition (yi_railway prototypes/_loco_future.lua:5-6, prototypes/_wagon_small.lua:44-46), and Tenebris Prime copies it
-- as bioluminescent-* with only its own pressure. The YIR addon z_yira_yuokirails 1.4.0 names its big cargo wagons
-- z_yira_* (prototypes/wagon_big.lua), also without the condition. Every YIR train and its copies follow the vanilla
-- prototype of their type: they get the condition only where the vanilla one has it.
local train_types = { "locomotive", "cargo-wagon", "fluid-wagon", "artillery-wagon" }
local yir_name_patterns = {
	"^yir_",
	"^y_",
	"^bioluminescent%-yir_",
	"^bioluminescent%-y_",
	"^z_yira_",
	"^bioluminescent%-z_yira_",
}

local function has_condition(conditions, property)
	for _, condition in pairs(conditions or {}) do
		if condition.property == property then
			return true
		end
	end

	return false
end

local function is_yir_train(name)
	for _, pattern in ipairs(yir_name_patterns) do
		if name:match(pattern) then
			return true
		end
	end

	return false
end

local function note(message)
	if log then
		log("razi-protocol: yi_railway: " .. message)
	end
end

function M.data_final_fixes()
	if not (mods and mods["yi_railway"]) then
		return
	end

	local raw = data.raw
	local gravity = raw["surface-property"] and raw["surface-property"].gravity
	if not gravity then
		return
	end

	for _, train_type in ipairs(train_types) do
		local prototypes = raw[train_type] or {}
		local vanilla = prototypes[train_type]

		if vanilla and not has_condition(vanilla.surface_conditions, "gravity") then
			note(train_type .. ": no gravity condition, like the vanilla one")
		else
			local changed = 0
			for name, prototype in pairs(prototypes) do
				if is_yir_train(name) then
					if has_condition(prototype.surface_conditions, "gravity") then
						note(name .. " already has a gravity condition, left as is")
					else
						prototype.surface_conditions = prototype.surface_conditions or {}
						prototype.surface_conditions[#prototype.surface_conditions + 1] = {
							property = "gravity",
							min = 1,
						}
						changed = changed + 1
					end
				end
			end

			if changed > 0 then
				note(train_type .. ": gravity >= 1 for " .. changed .. " prototypes")
			end
		end
	end
end

return M
