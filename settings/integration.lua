data:extend({
	{
		type = "bool-setting",
		name = "razi-route-distance-repair",
		setting_type = "startup",
		default_value = true,
		order = "ba[integration]-z[distance-repair]"
	},
	{
		type = "string-setting",
		name = "razi-route-length",
		setting_type = "startup",
		default_value = "standard",
		allowed_values = {"short", "reduced", "standard", "long", "extended"},
		order = "ba[integration]-z2[route-length]"
	},
	{
		type = "string-setting",
		name = "razi-planetary-interdependence",
		setting_type = "startup",
		default_value = "balanced",
		allowed_values = {"off", "balanced", "deep"},
		order = "ba[integration]-0[interdependence]"
	},
	{
		type = "bool-setting",
		name = "razi-distributed-technology",
		setting_type = "startup",
		default_value = false,
		order = "ba[integration]-c[planetary-tech-distribution]"
	},
	{
		type = "bool-setting",
		name = "razi-infinite-research-cards",
		setting_type = "startup",
		default_value = true,
		order = "ba[integration]-d2[infinite-research-cards]"
	},
	{
		type = "bool-setting",
		name = "razi-stage-aquilo-breakthroughs",
		setting_type = "startup",
		default_value = true,
		order = "ba[integration]-c2[aquilo-breakthroughs]"
	},
	{
		type = "bool-setting",
		name = "razi-orbital-catapult-local-links",
		setting_type = "startup",
		default_value = true,
		order = "ba[integration]-e[catapult-links]"
	},
	{
		type = "bool-setting",
		name = "razi-orbital-catapult-regional-links",
		setting_type = "startup",
		default_value = true,
		order = "ba[integration]-e2[regional-catapult-links]"
	},
	{
		type = "bool-setting",
		name = "razi-muluna-barrel-gates",
		setting_type = "startup",
		default_value = true,
		order = "ba[integration]-f[muluna-barrel-gates]"
	}
})

-- All six BZ mods read this in data-util.lua: bztin, bzlead, bzcarbon, bzsilicon, bztitanium and bzzirconium.
-- None of them declares it, so Razi owns the setting. Keep this exact name; BZ looks it up directly.
if mods and (mods.bztin or mods.bzlead or mods.bzcarbon or mods.bzsilicon or mods.bztitanium or mods.bzzirconium) then
	data:extend({
		{
			type = "bool-setting",
			name = "bz-tabula-rasa",
			setting_type = "startup",
			default_value = false,
			order = "ba[integration]-g[bz-tabula-rasa]"
		}
	})
end
