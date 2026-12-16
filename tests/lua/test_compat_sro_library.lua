---@diagnostic disable: lowercase-global
package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(ok, message)
	if not ok then
		error(message, 2)
	end
end

local original_require = require
local render_calls = {}
local logs = {}
local library = original_require("prototypes.compatibility.space-route-overlay.library")

rawset(_G, "require", function(name)
	if name == "__space-route-overlay__.prototypes.render-connection-overlay" then
		render_calls[#render_calls + 1] = name
		return true
	end
	return original_require(name)
end)
rawset(_G, "log", function(message) logs[#logs + 1] = message end)

rawset(_G, "mods", { ["space-route-overlay"] = "0.3.13" })
rawset(_G, "settings", { startup = { ["SRO-use-as-library-deep"] = { value = true } } })
library.data_final_fixes()
check(#render_calls == 1, "SRO library renderer must be called once when enabled")
check(logs[1] == "razi-protocol: Space Route Overlay draws the routes as a library, after Razi Protocol",
	"SRO library mode must log that Razi draws the routes")

rawset(_G, "settings", { startup = {} })
library.data_final_fixes()
check(#render_calls == 1, "missing SRO setting must skip the library renderer")

rawset(_G, "settings", { startup = { ["SRO-use-as-library-deep"] = { value = true } } })
rawset(_G, "mods", {})
library.data_final_fixes()
check(#render_calls == 1, "missing SRO must skip the library renderer")
check(#logs == 1, "skipped SRO compatibility must not log")

rawset(_G, "require", original_require)
rawset(_G, "log", nil)
rawset(_G, "mods", nil)
rawset(_G, "settings", nil)
print("test_compat_sro_library: ok")
