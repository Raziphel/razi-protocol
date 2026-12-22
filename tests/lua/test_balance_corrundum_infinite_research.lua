---@diagnostic disable: missing-fields
-- Corrundum research balance is applied before Razi creates infinite card continuations.
package.path = "./?.lua;./?/init.lua;" .. package.path

---@param ok boolean
---@param message string
local function check(ok, message)
	if not ok then
		error(message, 2)
	end
end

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
rawset(table, "deepcopy", copy)
rawset(_G, "log", function() end)

local balance = require("prototypes.balance.corrundum.infinite_research")
local cards = require("prototypes.balance.common.infinite_research_cards")

---@param acid_formula string
---@param turbine_max_level string|number
---@param cards_enabled boolean
---@return table
local function build(acid_formula, turbine_max_level, cards_enabled)
	local raw = {
		technology = {
			["sulfuric-acid-productivity-infinite"] = {
				type = "technology", name = "sulfuric-acid-productivity-infinite", max_level = "infinite",
				icons = {{icon = "__base__/graphics/technology/sulfur-processing.png", icon_size = 256}},
				unit = {count_formula = acid_formula, time = 60, ingredients = {{"automation-science-pack", 1}}},
				effects = {{type = "change-recipe-productivity", recipe = "sulfuric-acid", change = 0.1}},
			},
			["steam-turbine-productivity-infinite"] = {
				type = "technology", name = "steam-turbine-productivity-infinite", max_level = turbine_max_level,
				icons = {{icon = "__base__/graphics/technology/fluid-handling.png", icon_size = 256}},
				unit = {count_formula = "1.5^L*1000", time = 60, ingredients = {{"automation-science-pack", 1}}},
				effects = {{type = "change-recipe-productivity", recipe = "steam-turbine", change = 0.15}},
			},
		},
		tool = { ["calidus-tech-card"] = {icon = "calidus.png", icon_size = 256} },
		item = {},
		recipe = { ["calidus-tech-card"] = {enabled = true, ingredients = {{"automation-science-pack", 1}}} },
		lab = {lab = {inputs = {"calidus-tech-card", "automation-science-pack"}}},
	}
	rawset(_G, "data", {raw = raw, extend = function(_, prototypes)
		for _, prototype in ipairs(prototypes) do
			raw[prototype.type][prototype.name] = prototype
		end
	end})
	rawset(_G, "settings", {startup = { ["razi-infinite-research-cards"] = {value = cards_enabled} }})
	return raw
end

local raw = build("1.1^L*1000", "infinite", true)
balance.data_final_fixes()
check(raw.technology["sulfuric-acid-productivity-infinite"].unit.count_formula == "1.5^L*1000",
	"sulfuric acid research uses the 1.5 growth formula")
check(raw.technology["steam-turbine-productivity-infinite"].max_level == 5,
	"steam turbine research ends at level five")
cards.data_final_fixes()
---@type any
local acid_continuation = raw.technology["razi-cards-sulfuric-acid-productivity-infinite-6"]
check(acid_continuation and acid_continuation.unit.count_formula == "1.5^L*1000",
	"the acid continuation copies the updated formula")
check(raw.technology["razi-cards-steam-turbine-productivity-infinite-6"] == nil,
	"the capped turbine research gets no continuation")

raw = build("1.2^L*1000", 7, true)
balance.data_final_fixes()
check(raw.technology["sulfuric-acid-productivity-infinite"].unit.count_formula == "1.2^L*1000"
	and raw.technology["steam-turbine-productivity-infinite"].max_level == 7,
	"foreign source values stay unchanged")

raw = build("1.1^L*1000", "infinite", false)
balance.data_final_fixes()
cards.data_final_fixes()
check(raw.technology["sulfuric-acid-productivity-infinite"].unit.count_formula == "1.5^L*1000"
	and raw.technology["steam-turbine-productivity-infinite"].max_level == 5,
	"balance applies with infinite card research disabled")
check(raw.technology["razi-cards-sulfuric-acid-productivity-infinite-6"] == nil
	and raw.technology["razi-cards-steam-turbine-productivity-infinite-6"] == nil,
	"disabled infinite card research adds no continuation")

local source_file = assert(io.open("data-final-fixes.lua", "r"))
local source = source_file:read("*a")
source_file:close()
local balance_at = source:find('require("prototypes.balance.corrundum.infinite_research").data_final_fixes()', 1, true)
local cards_at = source:find('require("prototypes.balance.common.infinite_research_cards").data_final_fixes()', 1, true)
check(balance_at and cards_at and balance_at < cards_at, "Corrundum changes run before infinite research cards")

print("test_balance_corrundum_infinite_research: ok")
