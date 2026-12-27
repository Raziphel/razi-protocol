-- Placement checks for Balack, Solar Halo, Muluna, and Maraxsis tile rules.

return function(runner)
	local position = {x = 16, y = 16}
	local function fill(surface, tile_name)
		local tiles = {}
		for x = 6, 25 do
			for y = 6, 25 do
				tiles[#tiles + 1] = {name = tile_name, position = {x = x, y = y}}
			end
		end
		surface.set_tiles(tiles, false)
		runner.assert(surface.get_tile(position).name == tile_name,
			"expected " .. tile_name .. " at the center of the test surface")
	end

	local function new_surface(name, tile_name)
		local surface = game.create_surface("razi-funit-placement-" .. name, {width = 64, height = 64})
		surface.request_to_generate_chunks({0, 0}, 1)
		surface.force_generate_chunk_requests()
		for _, entity in pairs(surface.find_entities_filtered{area = {{6, 6}, {26, 26}}}) do
			entity.destroy()
		end
		fill(surface, tile_name)
		return surface
	end

	local function can_place(surface, name)
		return surface.can_place_entity{
			name = name,
			position = position,
			force = "player",
			build_check_type = defines.build_check_type.manual,
		}
	end

	runner.test("Balack bio cube placement follows its pool rule", function()
		local surface = new_surface("balack-pool", "bm-bio-cube-pool")
		runner.assert(can_place(surface, "bm-bio-cube"), "bm-bio-cube cannot be placed on its pool")
		fill(surface, "grass-1")
		runner.assert(not can_place(surface, "bm-bio-cube"), "bm-bio-cube can be placed on grass")
		game.delete_surface(surface)
	end)

	if prototypes.tile["halo-foundation"] then
		runner.test("machines can be placed on the Solar Halo foundation", function()
			local surface = new_surface("solar-halo-foundation", "halo-foundation")
			for _, name in ipairs({"assembling-machine-3", "chemical-plant"}) do
				runner.assert(can_place(surface, name), name .. " cannot be placed on halo-foundation")
			end
			game.delete_surface(surface)
		end)
	end

	runner.test("Muluna burner roboport placement follows pressure", function()
		local surface = new_surface("muluna-roboport", "concrete")
		surface.set_property("pressure", 3)
		runner.assert(can_place(surface, "muluna-burner-roboport"),
			"muluna-burner-roboport cannot be placed at pressure 3")
		surface.set_property("pressure", 200000)
		runner.assert(not can_place(surface, "muluna-burner-roboport"),
			"muluna-burner-roboport can be placed at pressure 200000")
		game.delete_surface(surface)
	end)

	runner.test("Maraxsis still forbids coral and allows concrete", function()
		local surface = new_surface("maraxsis-rules", "lowland-cream-red-underwater")
		runner.assert(not can_place(surface, "assembling-machine-3"),
			"assembling-machine-3 can be placed on Maraxsis coral")
		fill(surface, "concrete")
		runner.assert(can_place(surface, "assembling-machine-3"),
			"assembling-machine-3 cannot be placed on concrete")
		game.delete_surface(surface)
	end)
end
