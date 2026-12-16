-- K2SO materials hidden while their visible kr-<name> replacements exist are treated as retired.
-- Run from the mod root with the library bootstrap: tests/run.sh
package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(ok, message)
	if not ok then
		error(message, 2)
	end
end

local k2so_materials = require("prototypes.compatibility.Krastorio2-spaced-out.k2so_materials")

local retired = k2so_materials.retired({
	oxygen = {name = "oxygen", hidden = true},
	["kr-oxygen"] = {name = "kr-oxygen"},
})
check(#retired == 1 and retired[1] == "oxygen", "hidden oxygen is retired when K2 oxygen is visible")

retired = k2so_materials.retired({
	oxygen = {name = "oxygen"},
	["kr-oxygen"] = {name = "kr-oxygen"},
})
check(#retired == 0, "visible oxygen is not retired")

print("k2so materials: ok")
