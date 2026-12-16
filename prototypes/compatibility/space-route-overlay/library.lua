local library = {}

function library.data_final_fixes()
	local setting = settings and settings.startup and settings.startup["SRO-use-as-library-deep"]
	if not (mods and mods["space-route-overlay"] and setting and setting.value == true) then
		return
	end

	require("__space-route-overlay__.prototypes.render-connection-overlay")
	log("razi-protocol: Space Route Overlay draws the routes as a library, after Razi Protocol")
end

return library
