---@diagnostic disable: missing-fields, need-check-nil, inject-field
-- E.A.R.S. copies keep the tint of the matching icon layer of their source prototype.
-- Run from the mod root with the library bootstrap: tests/run.sh
package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(ok, message)
	if not ok then
		error(message, 2)
	end
end

local logs = {}
rawset(_G, "log", function(line)
	logs[#logs + 1] = line
end)
rawset(_G, "mods", { ["planet-rabbasca"] = "0.24.4" })

local fix = require("prototypes.fixes.planet-rabbasca.ears_icon_tint")

local CRUSHER_ICON = "__space-age__/graphics/icons/crusher.png"
local EARS_CORE_ICON = "__planet-rabbasca__/graphics/icons/harene-ears-core.png"
local EXPECTED_TINT = { r = 0.7, g = 0.87, b = 0.79, a = 1 }

local function layer_has_tint(layer, tint)
	return layer.tint and layer.tint.r == tint.r and layer.tint.g == tint.g
		and layer.tint.b == tint.b and layer.tint.a == tint.a
end

local function world()
	local furnace_source = {
		name = "macerator",
		icons = { { icon = CRUSHER_ICON, icon_size = 64, tint = {
			r = EXPECTED_TINT.r, g = EXPECTED_TINT.g, b = EXPECTED_TINT.b, a = EXPECTED_TINT.a,
		} } },
	}
	local furnace_copy = {
		name = "harene-infused-macerator",
		factoriopedia_alternative = "macerator",
		icons = {
			{ icon = CRUSHER_ICON, icon_size = 64, scale = 0.5, shift = { 2, 4 } },
			{ icon = EARS_CORE_ICON, icon_size = 64, scale = 1 },
		},
	}
	local item_source = {
		name = "macerator",
		icons = { { icon = CRUSHER_ICON, icon_size = 64, tint = {
			r = EXPECTED_TINT.r, g = EXPECTED_TINT.g, b = EXPECTED_TINT.b, a = EXPECTED_TINT.a,
		} } },
	}
	local item_copy = {
		name = "harene-infused-macerator",
		factoriopedia_alternative = "macerator",
		icons = {
			{ icon = CRUSHER_ICON, icon_size = 64, scale = 0.5, shift = { 2, 4 } },
			{ icon = EARS_CORE_ICON, icon_size = 64, scale = 1 },
		},
	}
	local item_crusher_copy = {
		name = "harene-infused-crusher",
		factoriopedia_alternative = "crusher",
		icons = {
			{ icon = CRUSHER_ICON, icon_size = 64 },
			{ icon = EARS_CORE_ICON, icon_size = 64 },
		},
	}
	local crusher_copy = {
		name = "harene-infused-crusher",
		factoriopedia_alternative = "crusher",
		icons = {
			{ icon = CRUSHER_ICON, icon_size = 64 },
			{ icon = EARS_CORE_ICON, icon_size = 64 },
		},
	}
	local existing_tint = { r = 0.2, g = 0.3, b = 0.4, a = 1 }
	local already_tinted_copy = {
		name = "harene-infused-already-tinted",
		factoriopedia_alternative = "already-tinted",
		icons = { { icon = "shared.png", tint = existing_tint } },
	}
	local mismatched_copy = {
		name = "harene-infused-mismatched",
		factoriopedia_alternative = "mismatched",
		icons = { { icon = "different.png" } },
	}
	local same_name_without_alternative = {
		name = "harene-infused-macerator",
		icons = { { icon = CRUSHER_ICON, icon_size = 64 } },
	}
	local raw = {
		furnace = {
			crusher = { name = "crusher", icons = { { icon = CRUSHER_ICON, icon_size = 64 } } },
			macerator = furnace_source,
			["harene-infused-crusher"] = crusher_copy,
			["harene-infused-macerator"] = furnace_copy,
			["already-tinted"] = { name = "already-tinted", icons = {
				{ icon = "shared.png", tint = { r = 0.8, g = 0.7, b = 0.6, a = 1 } },
			} },
			["harene-infused-already-tinted"] = already_tinted_copy,
			mismatched = { name = "mismatched", icons = {
				{ icon = "source.png", tint = { r = 0.8, g = 0.7, b = 0.6, a = 1 } },
			} },
			["harene-infused-mismatched"] = mismatched_copy,
		},
		item = {
			crusher = { name = "crusher", icons = { { icon = CRUSHER_ICON, icon_size = 64 } } },
			macerator = item_source,
			["harene-infused-crusher"] = item_crusher_copy,
			["harene-infused-macerator"] = item_copy,
		},
		["assembling-machine"] = {
			macerator = { name = "macerator", icons = { {
				icon = CRUSHER_ICON, icon_size = 64,
				tint = { r = EXPECTED_TINT.r, g = EXPECTED_TINT.g, b = EXPECTED_TINT.b, a = EXPECTED_TINT.a },
			} } },
			["harene-infused-macerator"] = same_name_without_alternative,
		},
	}
	return raw, {
		furnace_copy = furnace_copy,
		furnace_source = furnace_source,
		furnace_core = furnace_copy.icons[2],
		item_copy = item_copy,
		item_source = item_source,
		item_core = item_copy.icons[2],
		crusher_copy = crusher_copy,
		item_crusher_copy = item_crusher_copy,
		already_tinted_copy = already_tinted_copy,
		already_tinted = existing_tint,
		mismatched_copy = mismatched_copy,
		same_name_without_alternative = same_name_without_alternative,
	}
end

local raw, prototypes = world()
rawset(_G, "data", { raw = raw })
fix.data_final_fixes()

check(layer_has_tint(prototypes.furnace_copy.icons[1], EXPECTED_TINT),
	"the E.A.R.S. furnace copy takes the macerator icon tint")
check(layer_has_tint(prototypes.item_copy.icons[1], EXPECTED_TINT),
	"the E.A.R.S. item copy takes the macerator icon tint")
check(prototypes.furnace_copy.icons[1].tint ~= prototypes.furnace_source.icons[1].tint
	and prototypes.item_copy.icons[1].tint ~= prototypes.item_source.icons[1].tint,
	"each copied tint has its own table")
check(prototypes.furnace_copy.icons[1].icon_size == 64 and prototypes.furnace_copy.icons[1].scale == 0.5
	and prototypes.furnace_copy.icons[1].shift[1] == 2 and prototypes.furnace_copy.icons[1].shift[2] == 4,
	"the matching copy layer keeps its other fields")
check(prototypes.furnace_copy.icons[2] == prototypes.furnace_core
	and prototypes.item_copy.icons[2] == prototypes.item_core,
	"the E.A.R.S. core layers stay untouched")
check(prototypes.crusher_copy.icons[1].tint == nil and prototypes.item_crusher_copy.icons[1].tint == nil,
	"the E.A.R.S. crusher copies stay untinted")
check(prototypes.already_tinted_copy.icons[1].tint == prototypes.already_tinted,
	"a copy layer that already has a tint stays unchanged")
check(prototypes.mismatched_copy.icons[1].tint == nil,
	"a copy layer with a different icon file stays unchanged")
check(prototypes.same_name_without_alternative.icons[1].tint == nil,
	"a same-named prototype without the E.A.R.S. alternative stays unchanged")

local furnace_log = "razi-protocol: planet-rabbasca: E.A.R.S. icon tint for furnace harene-infused-macerator"
local item_log = "razi-protocol: planet-rabbasca: E.A.R.S. icon tint for item harene-infused-macerator"
check(#logs == 2, "each changed prototype is logged once")
check((logs[1] == furnace_log or logs[2] == furnace_log)
	and (logs[1] == item_log or logs[2] == item_log), "the furnace and item changes are logged")

fix.data_final_fixes()
check(#logs == 2, "the repeated run makes no changes and logs nothing")

rawset(_G, "mods", {})
logs = {}
local no_mod_raw, no_mod_prototypes = world()
rawset(_G, "data", { raw = no_mod_raw })
fix.data_final_fixes()
check(no_mod_prototypes.furnace_copy.icons[1].tint == nil and #logs == 0,
	"nothing changes without planet-rabbasca")

print("test_mod_fixes_rabbasca_ears_icon_tint: ok")
