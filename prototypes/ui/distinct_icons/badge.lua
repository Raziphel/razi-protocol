local badge = {}

local DIR = "__razi-protocol__/graphics/icons/distinct/"

local ICONS = {
	["2"] = {
		icon = "__base__/graphics/icons/signal/signal_2.png",
		size = 64,
	},
	["3"] = {
		icon = "__base__/graphics/icons/signal/signal_3.png",
		size = 64,
	},
	explosion = {
		icon = "__base__/graphics/icons/signal/signal-explosion.png",
		size = 64,
		outline = "outline-explosion.png",
		outline_size = 72,
		black_outline = true,
	},
	lightning = {
		icon = "__base__/graphics/icons/signal/signal-lightning.png",
		size = 64,
		outline = "outline-lightning.png",
		outline_size = 72,
		black_outline = true,
	},
	snowflake = {
		icon = "__base__/graphics/icons/signal/signal-snowflake.png",
		size = 64,
		outline = "outline-snowflake.png",
		outline_size = 72,
		black_outline = true,
	},
	damage = {
		icon = "__base__/graphics/icons/signal/signal-damage.png",
		size = 64,
		outline = "outline-damage.png",
		outline_size = 72,
		black_outline = true,
	},
	science = {
		icon = "__base__/graphics/icons/signal/signal-science-pack.png",
		size = 64,
		outline = "outline-science.png",
		outline_size = 72,
		black_outline = true,
	},
	omega = {
		icon = "__Nexus-Graphics__/graphics/items/omega-alloy.png",
		size = 64,
		outline = "outline-omega.png",
		outline_size = 72,
	},
	motor = {
		icon = "__cr-commons__/graphics/icons/motor.png",
		size = 128,
		outline = "outline-motor.png",
		outline_size = 142,
	},
	voidfluid = {
		icon = "__VoidProcessing-Updated__/graphics/technology/semi-destabilized-void_256.png",
		size = 256,
		outline = "outline-voidfluid.png",
		outline_size = 282,
	},
	isotope = {
		icon = "__skewer_shattered_planet_assets__/graphics/icons/isotope_seperation_facility.png",
		size = 64,
		outline = "outline-isotope.png",
		outline_size = 72,
	},
}

function badge.path(file)
	return DIR .. file
end

function badge.layers(key, kind)
	local source = ICONS[key]
	if not source then
		error("Unknown distinct icon badge: " .. tostring(key), 2)
	end

	local scale
	local shift
	if kind == "item" then
		scale = 0.25 * 64 / source.size
		shift = {8, 8}
	elseif kind == "technology" then
		scale = 0.75 * 64 / source.size
		shift = {40, 40}
	else
		error("Unknown distinct icon badge kind: " .. tostring(kind), 2)
	end

	local layers = {}
	if source.outline then
		local outline = {
			icon = badge.path(source.outline),
			icon_size = source.outline_size,
			scale = scale,
			shift = {shift[1], shift[2]},
		}
		if source.black_outline then
			outline.tint = {0, 0, 0, 1}
		end
		layers[#layers + 1] = outline
	end

	layers[#layers + 1] = {
		icon = source.icon,
		icon_size = source.size,
		scale = scale,
		shift = {shift[1], shift[2]},
	}
	return layers
end

return badge
