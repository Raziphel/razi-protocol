---@diagnostic disable: need-check-nil
-- AAI loaders that remain visible use K2 power; hidden tiers cannot be upgrade targets.

return function(runner)
	if not script.active_mods["aai-loaders"] then
		return
	end

	local duplicates = {
		"aai-wood-loader",
		"aai-loader",
		"aai-fast-loader",
		"aai-express-loader",
		"aai-turbo-loader",
		"aai-kr-advanced-loader",
		"aai-hyper-loader",
		"aai-kr-superior-loader",
	}

	runner.test("visible AAI loaders take electricity from the matching K2 tier", function()
		for name, loader in pairs(prototypes.entity) do
			if loader.type == "loader-1x1" and name:find("^aai%-") and not loader.hidden then
				runner.assert(loader.electric_energy_source_prototype,
					name .. " has no electric energy source")
			end
		end
	end)

	runner.test("duplicate AAI loader tiers and their items are hidden", function()
		for _, name in ipairs(duplicates) do
			local loader = prototypes.entity[name]
			local item = prototypes.item[name]
			if loader then
				runner.assert(loader.hidden, name .. " loader is visible")
			end
			if item then
				runner.assert(item.hidden, name .. " item is visible")
			end
		end
	end)

	runner.test("visible loaders do not upgrade to hidden loaders", function()
		for name, loader in pairs(prototypes.entity) do
			if loader.type == "loader-1x1" and not loader.hidden and loader.next_upgrade then
				runner.assert(not loader.next_upgrade.hidden,
					name .. " upgrades to hidden loader " .. loader.next_upgrade.name)
			end
		end
	end)
end
