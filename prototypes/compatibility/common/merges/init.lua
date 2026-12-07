local definitions = require("prototypes.compatibility.common.merges.definitions")
local items = require("prototypes.compatibility.common.merges.items")
local fluids = require("prototypes.compatibility.common.merges.fluids")

local merges = {}

function merges.data_final_fixes()
	fluids.data_final_fixes(definitions.fluids)
	items.data_final_fixes(definitions.items)
end

return merges
