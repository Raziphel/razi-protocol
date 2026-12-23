-- Every visible location in the loaded mod set must belong to an Atlas system.
local catalog = require("__razi-protocol__.lib.galactic_catalog")

---@param runner any
return function(runner)
	runner.test("every visible space location belongs to an Atlas system", function()
		local unassigned = {}
		for name, location in pairs(prototypes.space_location) do
			if not location.hidden and catalog.system(name) == "unassigned" then
				unassigned[#unassigned + 1] = name
			end
		end
		table.sort(unassigned)
		runner.assert(#unassigned == 0,
			"visible space locations assigned to unassigned: " .. table.concat(unassigned, ", "))
	end)
end
