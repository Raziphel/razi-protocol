-- upgraded-rocket-turrets_2.1.2/data.lua:42-50,116-124 clones the vanilla turret after
-- assigning its next_upgrade to MK1, then only sets a new upgrade for levels below MK4.
-- Clear the inherited MK1 link so an MK4 turret cannot upgrade back to MK1.
local mk4_upgrade = {}

function mk4_upgrade.data_final_fixes()
	if not (mods and mods["upgraded-rocket-turrets"]) then
		return
	end

	local turrets = data and data.raw and data.raw["ammo-turret"] or {}
	local mk4 = turrets["upgraded-rocket-mk4"]
	if mk4 and mk4.next_upgrade == "upgraded-rocket-mk1" then
		mk4.next_upgrade = nil
		log("razi-protocol: upgraded-rocket-turrets: removed Mk4's upgrade to Mk1")
	end
end

return mk4_upgrade
