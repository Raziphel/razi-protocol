local helpers = {}

-- The allow-list keeps world-changing explosions running when no player is nearby: nuke-effects-* place tiles,
-- demolisher fissures deal damage, and planet-crucible-explosive-rocket-icon creates a projectile. A sound with
-- modifiers = {type = "main-menu"} is filtered too, which is the safe choice; none of the scoped explosions use it.
---@param effects table|nil any part of a trigger: a list, a trigger, a delivery or an effect
---@return integer changed how many effects got only_when_visible
function helpers.flag_visual_explosions(effects)
	local raw = type(data) == "table" and type(data.raw) == "table" and data.raw or nil
	local explosions = raw and raw.explosion
	if type(effects) ~= "table" or type(explosions) ~= "table" then
		return 0
	end

	local allowed_types = {
		direct = true,
		area = true,
		instant = true,
		["create-particle"] = true,
		["create-trivial-smoke"] = true,
		["play-sound"] = true,
		["camera-effect"] = true,
	}
	local function visual(value, seen)
		if type(value) ~= "table" then
			return true
		end
		if seen[value] then
			return true
		end
		seen[value] = true
		if type(value.type) == "string" and not allowed_types[value.type] then
			return false
		end
		for _, child in pairs(value) do
			if type(child) == "table" and not visual(child, seen) then
				return false
			end
		end
		return true
	end

	local changed = 0
	local visited = {}
	local function visit(value)
		if type(value) ~= "table" or visited[value] then
			return
		end
		visited[value] = true
		if (value.type == "create-entity" or value.type == "create-explosion")
			and type(value.entity_name) == "string"
			and explosions[value.entity_name] ~= nil
			and value.only_when_visible == nil
			and value.trigger_created_entity ~= true then
			local explosion = explosions[value.entity_name]
			if type(explosion) == "table" and visual(explosion.created_effect, {}) and visual(explosion.explosion_effect, {}) then
				value.only_when_visible = true
				changed = changed + 1
			end
		end
		for _, child in pairs(value) do
			if type(child) == "table" then
				visit(child)
			end
		end
	end

	visit(effects)
	return changed
end

return helpers
