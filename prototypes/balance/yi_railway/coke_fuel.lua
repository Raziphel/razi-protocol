local M = {}

-- Industrial Coks is made from four coal in a chemical plant (yi_railway prototypes/z_recipes.lua). Up to yi_railway
-- 1.4.0 it had 35 MJ, so the pack's 6 MJ Krastorio 2 coal returned 35 MJ from 24 MJ of input in any boiler or furnace.
-- yi_railway 1.4.1 lowered it to 16 MJ. Razi Protocol caps the coke at 20 MJ, the pack's solid-fuel value, and leaves
-- lower values alone.
local fuel_name = "yir_fuel_coks"
local cap_value = "20MJ"

local function note(message)
	if log then
		log("razi-protocol: yi_railway: " .. message)
	end
end

function M.data_final_fixes()
	if not (mods and mods["yi_railway"]) then
		return
	end

	local fuel = data.raw.item and data.raw.item[fuel_name]
	if not (fuel and fuel.fuel_value) then
		return
	end

	local util = require("__core__.lualib.util")
	local value = util.parse_energy(fuel.fuel_value)
	if value > util.parse_energy(cap_value) then
		note(fuel_name .. " fuel_value " .. fuel.fuel_value .. " -> " .. cap_value)
		fuel.fuel_value = cap_value
	else
		note(fuel_name .. " fuel_value is " .. fuel.fuel_value .. ", not above " .. cap_value .. ", left as is")
	end
end

return M
