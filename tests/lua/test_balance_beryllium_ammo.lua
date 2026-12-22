---@diagnostic disable: missing-fields
-- Beryllium ammo follows K2's realistic-weapons damage scale without changing unrelated prototypes.
package.path = "./?.lua;./?/init.lua;" .. package.path

---@param ok boolean
---@param message string
local function check(ok, message)
	if not ok then
		error(message, 2)
	end
end

---@param amount number
---@param damage_type string
local function damage(amount, damage_type)
	return {type = "damage", damage = {amount = amount, type = damage_type}}
end

---@param rocket_damage number
local function fixture(rocket_damage)
	return {
		ammo = {
			["high-velocity-magazine"] = {
				magazine_size = 16,
				ammo_type = {action = {action_delivery = {target_effects = {damage(5, "physical")}}}},
			},
			["high-velocity-piercing-magazine"] = {
				magazine_size = 16,
				ammo_type = {action = {action_delivery = {target_effects = {damage(12, "physical")}}}},
			},
			["high-velocity-piercing-rocket"] = {
				ammo_type = {action = {action_delivery = {target_effects = {damage(1, "physical")}}}},
			},
		},
		projectile = {
			rocket = {action = {action_delivery = {target_effects = {damage(rocket_damage, "explosion")}}}},
			["high-velocity-rocket"] = {
				action = {action_delivery = {target_effects = {damage(150, "impact"), damage(150, "physical")}}},
			},
			["high-velocity-piercing-rocket"] = {
				action = {action_delivery = {target_effects = {damage(300, "impact"), damage(750, "physical")}}},
			},
		},
	}
end

---@param effects table|nil
---@param damage_type string
---@return number|nil
local function damage_amount(effects, damage_type)
	for _, effect in pairs(effects or {}) do
		if effect.type == "damage" and effect.damage and effect.damage.type == damage_type then
			return effect.damage.amount
		end
	end
end

local fix = require("prototypes.balance.bellicos-and-aegis.beryllium_ammo")
local logs = {}
rawset(_G, "log", function(message) logs[#logs + 1] = message end)

local raw = fixture(300)
rawset(_G, "mods", { ["Krastorio2-spaced-out"] = "2.0.19" })
rawset(_G, "settings", {startup = { ["kr-realistic-weapons"] = {value = true} }})
rawset(_G, "data", {raw = raw})
fix.data_final_fixes()
check(raw.ammo["high-velocity-magazine"].magazine_size == 30
	and damage_amount(raw.ammo["high-velocity-magazine"].ammo_type.action.action_delivery.target_effects, "physical") == 12,
	"the standard lightweight magazine deals 12 damage and holds 30 rounds")
check(raw.ammo["high-velocity-piercing-magazine"].magazine_size == 30
	and damage_amount(raw.ammo["high-velocity-piercing-magazine"].ammo_type.action.action_delivery.target_effects, "physical") == 18,
	"the piercing lightweight magazine deals 18 damage and holds 30 rounds")
local rocket_effects = raw.projectile["high-velocity-rocket"].action.action_delivery.target_effects
check(damage_amount(rocket_effects, "impact") == 225 and damage_amount(rocket_effects, "physical") == 150,
	"the impactor rocket gains impact damage and keeps physical damage")
check(damage_amount(raw.projectile["high-velocity-piercing-rocket"].action.action_delivery.target_effects, "impact") == 300
	and damage_amount(raw.ammo["high-velocity-piercing-rocket"].ammo_type.action.action_delivery.target_effects, "physical") == 1,
	"piercing rockets stay unchanged")
check(#logs == 3, "each changed ammunition prototype is logged")

raw = fixture(300)
raw.ammo["high-velocity-magazine"].magazine_size = 20
raw.ammo["high-velocity-piercing-magazine"].ammo_type.action.action_delivery.target_effects[1].damage.amount = 13
rawset(_G, "data", {raw = raw})
logs = {}
fix.data_final_fixes()
check(raw.ammo["high-velocity-magazine"].magazine_size == 20
	and damage_amount(raw.ammo["high-velocity-magazine"].ammo_type.action.action_delivery.target_effects, "physical") == 5,
	"a magazine with a foreign size keeps both original fields")
check(raw.ammo["high-velocity-piercing-magazine"].magazine_size == 16
	and damage_amount(raw.ammo["high-velocity-piercing-magazine"].ammo_type.action.action_delivery.target_effects, "physical") == 13,
	"a magazine with foreign damage keeps both original fields")
check(#logs == 1, "only the rocket change is logged after foreign magazine values")

raw = fixture(300)
rawset(_G, "settings", {startup = { ["kr-realistic-weapons"] = {value = false} }})
rawset(_G, "data", {raw = raw})
logs = {}
fix.data_final_fixes()
check(raw.ammo["high-velocity-magazine"].magazine_size == 16
	and damage_amount(raw.ammo["high-velocity-magazine"].ammo_type.action.action_delivery.target_effects, "physical") == 5,
	"disabled realistic weapons leave magazine balance alone")
check(damage_amount(raw.projectile["high-velocity-rocket"].action.action_delivery.target_effects, "impact") == 225,
	"rocket impact balance does not depend on realistic weapons")

raw = fixture(200)
rawset(_G, "settings", {startup = { ["kr-realistic-weapons"] = {value = true} }})
rawset(_G, "data", {raw = raw})
logs = {}
fix.data_final_fixes()
check(damage_amount(raw.projectile["high-velocity-rocket"].action.action_delivery.target_effects, "impact") == 150,
	"a rocket with a foreign explosion value is left unchanged")
check(#logs == 2, "only the matching magazines are logged when the rocket source differs")

raw = fixture(300)
raw.projectile["high-velocity-rocket"].action.action_delivery.target_effects[2].damage.amount = 151
rawset(_G, "data", {raw = raw})
logs = {}
fix.data_final_fixes()
check(damage_amount(raw.projectile["high-velocity-rocket"].action.action_delivery.target_effects, "impact") == 150,
	"a rocket with a foreign physical value is left unchanged")
check(#logs == 2, "only the matching magazines are logged when the rocket physical damage differs")

raw = fixture(300)
raw.projectile["high-velocity-rocket"].action.action_delivery.target_effects[1].damage.amount = 151
rawset(_G, "data", {raw = raw})
logs = {}
fix.data_final_fixes()
check(damage_amount(raw.projectile["high-velocity-rocket"].action.action_delivery.target_effects, "impact") == 151,
	"a rocket with foreign impact damage is left unchanged")
check(#logs == 2, "only the matching magazines are logged when the rocket impact damage differs")

rawset(_G, "data", {raw = {}})
rawset(_G, "mods", {})
logs = {}
fix.data_final_fixes()
check(#logs == 0, "missing mods and prototypes are harmless")

print("test_balance_beryllium_ammo: ok")
