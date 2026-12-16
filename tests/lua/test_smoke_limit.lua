---@diagnostic disable: missing-fields
-- Exact asteroid-smoke copies merge into the metallic vanilla prototypes; customized copies and referenced smokes stay.
package.path = "./?.lua;./?/init.lua;" .. package.path

local support = require("tests.lua.loops_support")
local check = support.check
local smoke_limit = require("prototypes.compatibility.common.smoke_limit")

local sizes = {"chunk", "small", "medium", "big", "huge"}
local owners = {"bismuth", "crystalline", "metallic_dense", "oxyde_rad"}
local raw_smokes = {}
local effects = {}
local effect_by_name = {}

for _, size in ipairs(sizes) do
	local original_name = "asteroid-smoke-metallic-" .. size
	raw_smokes[original_name] = {
		name = original_name,
		color = {r = 0.2, g = 0.3, b = 0.4},
		animation = {layers = {{filename = "smoke.png", scale = 0.5}}},
	}
	for _, owner in ipairs(owners) do
		local name = "asteroid-smoke-" .. owner .. "-" .. size
		local copy = support.copy(raw_smokes[original_name])
		copy.name = name
		if owner == "bismuth" and size == "chunk" then
			copy.color.r = 0.8
		end
		raw_smokes[name] = copy
		local effect = {type = "create-trivial-smoke", smoke_name = name}
		effects[#effects + 1] = effect
		effect_by_name[name] = effect
	end
end

raw_smokes["kr-virus-particle-smoke"] = {name = "kr-virus-particle-smoke", animation = {filename = "virus.png"}}
raw_smokes["maraxsis-nuclear-bubbles"] = {name = "maraxsis-nuclear-bubbles", animation = {filename = "bubbles.png"}}

local raw = support.install({}, nil, {
	["trivial-smoke"] = raw_smokes,
	explosion = {
		asteroid = {
			effects = effects,
			created_effect = {
				type = "nested-result",
				action = {
					type = "area",
					action_delivery = {type = "instant", target_effects = {
						{type = "create-trivial-smoke", smoke_name = "asteroid-smoke-bismuth-small"},
					}},
				},
			},
		},
	},
	item = {
		unrelated = {nested = {smoke_reference = "maraxsis-nuclear-bubbles"}},
		scripted = {smoke = "asteroid-smoke-oxyde_rad-huge"},
	},
})

smoke_limit.data_final_fixes()

for _, size in ipairs(sizes) do
	for _, owner in ipairs(owners) do
		local name = "asteroid-smoke-" .. owner .. "-" .. size
		local retained = owner == "bismuth" and size == "chunk"
		local referenced = owner == "oxyde_rad" and size == "huge"
		check((raw["trivial-smoke"][name] ~= nil) == (retained or referenced),
			name .. (retained and " keeps its changed color" or referenced and " stays while another prototype names it"
				or " is removed as an exact copy"))
		check(effect_by_name[name].smoke_name == (retained and name or "asteroid-smoke-metallic-" .. size),
			name .. " explosion effect points to the retained prototype")
	end
end
check(raw["trivial-smoke"]["kr-virus-particle-smoke"] == nil,
	"an unreferenced virus smoke is removed")
check(raw["trivial-smoke"]["maraxsis-nuclear-bubbles"] ~= nil,
	"a smoke referenced by another prototype is retained")
check(raw.explosion.asteroid.created_effect.action.action_delivery.target_effects[1].smoke_name
	== "asteroid-smoke-metallic-small", "nested explosion trigger effects are rewritten")
check(support.logged("kr-virus-particle-smoke") == 1 and support.logged("asteroid-smoke-bismuth-chunk") == 0
	and support.logged("asteroid-smoke-oxyde_rad-huge") == 0,
	"each deletion is logged, while the changed copy is silent")

local log_count = #support.logs
smoke_limit.data_final_fixes()
check(#support.logs == log_count, "a second pass makes no further changes")

print("smoke limit: ok")
