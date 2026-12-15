package.path = "./?.lua;./?/init.lua;" .. package.path

---@param value any
---@return any
local function copy(value)
	if type(value) ~= "table" then return value end
	local result = {}
	for key, entry in pairs(value) do
		result[copy(key)] = copy(entry)
	end
	return result
end

---@param left any
---@param right any
---@return boolean
local function equal(left, right)
	if type(left) ~= type(right) then return false end
	if type(left) ~= "table" then return left == right end
	for key, value in pairs(left) do
		if not equal(value, right[key]) then return false end
	end
	for key in pairs(right) do
		if left[key] == nil then return false end
	end
	return true
end

---@param condition boolean
---@param message string
local function check(condition, message)
	if not condition then error(message, 2) end
end

local logs = {}
---@param message string
local function capture_log(message)
	logs[#logs + 1] = message
end
rawset(_G, "log", capture_log)

local star = {icon = "__base__/graphics/icons/signal/signal-star.png", icon_size = 64,
	scale = 0.28125, shift = {9, -9}}
local compute = {icon = "__Solar-Halo__/computer/compute.png", icon_size = 64,
	scale = 0.28125, shift = {-9, -9}}
local product = {icon = "product.png", icon_size = 64}
local recipes = {}
local halo_names = {
	"igrys-halo-agricultural-science-pack-enhanced",
	"igrys-halo-automation-science-pack-enhanced",
	"igrys-halo-chemical-science-pack-enhanced",
	"igrys-halo-cryogenic-science-pack-enhanced",
	"igrys-halo-electrochemical-science-pack-enhanced",
	"igrys-halo-electromagnetic-science-pack-enhanced",
	"igrys-halo-halo-science-pack-enhanced",
	"igrys-halo-hydraulic-science-pack-enhanced",
	"igrys-halo-logistic-science-pack-enhanced",
	"igrys-halo-metallurgic-science-pack-enhanced",
	"igrys-halo-military-science-pack-enhanced",
	"igrys-halo-production-science-pack-enhanced",
	"igrys-halo-promethium-science-pack-enhanced",
	"igrys-halo-science-pack-enhanced",
	"igrys-halo-space-science-pack-enhanced",
	"igrys-halo-utility-science-pack-enhanced",
}
for _, name in ipairs(halo_names) do
	local ingredients = {{name = "halo-compute"}, {name = "igrys-magic-fluid"}}
	if name == "igrys-halo-science-pack-enhanced" then
		ingredients = {{name = "halo-compute"}, {name = "battery"}, {name = "advanced-circuit"},
			{name = "igrys-magic-fluid"}}
	end
	recipes[name] = {
		type = "recipe", name = name, ingredients = ingredients,
		results = {{type = "item", name = "test-product", amount = 1}},
	}
end

recipes["igrys-automation-science-pack-enhanced"] = {
	type = "recipe", name = "igrys-automation-science-pack-enhanced",
	ingredients = {{name = "igrys-magic-fluid"}}, main_product = "automation-science-pack",
	results = {{type = "item", name = "automation-science-pack", amount = 5}},
}
recipes["igrys-space-science-pack-cooling-enhanced"] = {
	type = "recipe", name = "igrys-space-science-pack-cooling-enhanced",
	ingredients = {{name = "fluoroketone-cold"}, {name = "igrys-magic-fluid"}},
	main_product = "space-science-pack",
	icons = {
		{icon = "optimization-card.png"},
		{icon = "fluoroketone-cold.png", icon_size = 64, scale = 0.26, shift = {8, 8}},
	},
}
recipes["kr-burn-igrys-magic-fluid"] = {
	type = "recipe", name = "kr-burn-igrys-magic-fluid",
	ingredients = {{name = "igrys-magic-fluid"}},
	icons = {{icon = "burner.png", icon_size = 64}},
}
recipes["recipe-without-magic-fluid"] = {
	type = "recipe", name = "recipe-without-magic-fluid",
	ingredients = {{name = "water"}}, icons = {{icon = "unchanged.png", icon_size = 64}},
}

local raw = {
	recipe = recipes,
	item = {
		["test-product"] = {type = "item", name = "test-product", icon = product.icon, icon_size = product.icon_size},
		["automation-science-pack"] = {
			type = "tool", name = "automation-science-pack", icon = "automation-pack.png", icon_size = 64,
		},
	},
}
rawset(_G, "mods", {["Solar-Halo"] = "test"})
rawset(_G, "data", {raw = raw})

local module = require("prototypes.ui.distinct_icons.igrys_enhanced")
check(module.data_final_fixes() == 19, "the pass changes 15 halo pairs, one halo recipe without the pair, and three other consumers")

for _, name in ipairs(halo_names) do
	local expected = {copy(product), copy(star)}
	if name ~= "igrys-halo-science-pack-enhanced" then expected[#expected + 1] = copy(compute) end
	check(equal(recipes[name].icons, expected), name .. " has the full expected product, star, and optional compute layers")
end

check(equal(recipes["igrys-automation-science-pack-enhanced"].icons, {
	{icon = "automation-pack.png", icon_size = 64}, copy(star),
}), "a recipe without its own icon inherits the main product layers")
check(equal(recipes["igrys-space-science-pack-cooling-enhanced"].icons, {
	{icon = "optimization-card.png"},
	{icon = "fluoroketone-cold.png", icon_size = 64, scale = 0.26, shift = {8, 8}},
	copy(star),
}), "the existing cooling mini stays in place before the star")
check(equal(recipes["kr-burn-igrys-magic-fluid"].icons, {{icon = "burner.png", icon_size = 64}, copy(star)}),
	"selection follows the magic-fluid input for a recipe outside the enhanced name family")
check(equal(recipes["recipe-without-magic-fluid"].icons, {{icon = "unchanged.png", icon_size = 64}}),
	"a recipe without the magic-fluid input stays unchanged")
check(#logs == 20, "the pass logs each of 19 changes and its summary")

rawset(_G, "mods", {})
recipes["igrys-halo-no-compute-mod-enhanced"] = {
	type = "recipe", name = "igrys-halo-no-compute-mod-enhanced",
	ingredients = {{name = "halo-compute"}, {name = "igrys-magic-fluid"}},
	results = {{type = "item", name = "test-product", amount = 1}},
}
logs = {}
check(module.data_final_fixes() == 1, "without Solar-Halo only the new recipe receives a layer")
check(equal(recipes["igrys-halo-no-compute-mod-enhanced"].icons, {copy(product), copy(star)}),
	"without Solar-Halo the compute layer is omitted while the star is still added")

print("ok: Igrys icons changed 19 recipes")
