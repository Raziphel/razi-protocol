local M = {}

---@param effects table|nil
---@param damage_type string
---@return table|nil
local function find_damage_effect(effects, damage_type)
	for _, effect in pairs(effects or {}) do
		if effect.type == "damage" and effect.damage and effect.damage.type == damage_type then
			return effect
		end
	end
end

---@param projectile table|nil
---@return table|nil
local function projectile_effects(projectile)
	local action = projectile and projectile.action
	local delivery = action and action.action_delivery
	return delivery and delivery.target_effects
end

---@param ammo table|nil
---@param name string
---@param expected_damage number
---@param new_damage number
local function rebalance_magazine(ammo, name, expected_damage, new_damage)
	local action = ammo and ammo.ammo_type and ammo.ammo_type.action
	local delivery = action and action.action_delivery
	local physical = find_damage_effect(delivery and delivery.target_effects, "physical")
	if not (ammo and physical and physical.damage.amount == expected_damage and ammo.magazine_size == 16) then
		return
	end

	physical.damage.amount = new_damage
	ammo.magazine_size = 30
	if log then
		log("razi-protocol: Bellicos and Aegis " .. name .. ": physical damage " .. expected_damage .. " -> " .. new_damage
			.. ", magazine_size 16 -> 30")
	end
end

function M.data_final_fixes()
	local raw = data and data.raw or {}
	local ammo = raw.ammo or {}
	local realistic_weapons = settings and settings.startup and settings.startup["kr-realistic-weapons"]
	if realistic_weapons and realistic_weapons.value then
		-- K2's realistic weapons raises its reference magazines; these remain at vanilla damage in Bellicos and Aegis
		-- (bellicos-and-aegis/prototypes/items/items-beryllium.lua:211-253 and :333-375).
		rebalance_magazine(ammo["high-velocity-magazine"], "high-velocity-magazine", 5, 12)
		rebalance_magazine(ammo["high-velocity-piercing-magazine"], "high-velocity-piercing-magazine", 12, 18)
	end

	-- The Bellicos impactor trails the ordinary rocket damage scale (bellicos-and-aegis/prototypes/entity/projectiles.lua:6-31).
	local projectiles = raw.projectile or {}
	local rocket_explosion = find_damage_effect(projectile_effects(projectiles.rocket), "explosion")
	local impactor = projectiles["high-velocity-rocket"]
	local impact = find_damage_effect(projectile_effects(impactor), "impact")
	local physical = find_damage_effect(projectile_effects(impactor), "physical")
	if rocket_explosion and rocket_explosion.damage.amount == 300 and impact and impact.damage.amount == 150
		and physical and physical.damage.amount == 150 then
		impact.damage.amount = 225
		if log then
			log("razi-protocol: Bellicos and Aegis high-velocity-rocket: impact damage 150 -> 225")
		end
	end
end

return M
