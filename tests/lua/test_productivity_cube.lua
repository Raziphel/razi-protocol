package.path = "./?.lua;./?/init.lua;" .. package.path

---@param value any
---@return any
local function copy(value)
	if type(value) ~= "table" then
		return value
	end
	local result = {}
	for key, entry in pairs(value) do
		result[copy(key)] = copy(entry)
	end
	return result
end

---@param condition boolean
---@param message string
local function check(condition, message)
	if not condition then
		error(message, 2)
	end
end

rawset(table, "deepcopy", copy)
rawset(_G, "log", function() end)

local cube = "__core__/graphics/icons/technology/constants/constant-recipe-productivity.png"
local shared_icons = {
	{icon = cube, icon_size = 128, scale = 0.5, shift = {50, 50}, floating = true},
	{icon = cube, icon_size = 128, scale = 0.25, shift = {8, 8}},
}
local raw = {
	technology = {
		["cube-tech-a"] = {name = "cube-tech-a", icons = shared_icons, effects = {}},
		["cube-tech-b"] = {name = "cube-tech-b", icons = shared_icons, effects = {}},
		["ferrum-robotics-science-pack"] = {
			name = "ferrum-robotics-science-pack",
			icons = {
				{icon = "ferrum-robotics.png", icon_size = 256},
				{icon = cube, icon_size = 128, scale = 0.5, shift = {50, 50}},
			},
			effects = {{type = "unlock-recipe", recipe = "ferrum-robotics-science-pack"}},
		},
	},
}
rawset(_G, "data", {raw = raw})

local module = require("prototypes.ui.distinct_icons.productivity_cube")
check(module.data_final_fixes() == 3, "the pass changes both shared-icon technologies and the Ferrum exception")

for _, name in ipairs({"cube-tech-a", "cube-tech-b"}) do
	local icons = raw.technology[name].icons
	check(icons ~= shared_icons, name .. " receives a private icon array")
	check(icons[1].scale == 0.72 and math.abs(icons[1].shift[1] - 35.92) < 0.000001
		and math.abs(icons[1].shift[2] - 35.92) < 0.000001, name .. " enlarges the cube around its lower-right corner")
	check(icons[2].scale == 0.25 and icons[2].shift[1] == 8, name .. " leaves cubes at other scales unchanged")
end
check(shared_icons[1].scale == 0.5 and shared_icons[1].shift[1] == 50,
	"the shared source icon array remains unchanged")
local ferrum_icons = raw.technology["ferrum-robotics-science-pack"].icons
check(#ferrum_icons == 1 and ferrum_icons[1].icon == "ferrum-robotics.png",
	"Ferrum robotics science pack loses only its productivity cube")

print("ok: productivity cube changed 3 technologies")
