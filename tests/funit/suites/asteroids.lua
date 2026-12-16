---@diagnostic disable: need-check-nil
-- The asteroid prototypes after data-final-fixes, including optional Rubia and Krastorio2 compatibility.
local quality_runtime = require("__razi-protocol__.scripts.asteroids.quality")
local difficulty = require("__razi-protocol__.lib.difficulty.asteroids")
local great_projects = require("__razi-protocol__.scripts.projects.great_projects")

-- Runtime LuaEntityPrototype.resistances is a damage-type dictionary; percent is a 0-1 fraction.
local function resistance(asteroid, damage)
	return asteroid.resistances and asteroid.resistances[damage]
end

return function(runner)
	runner.test("one railgun shot kills a huge asteroid on every difficulty", function()
		local checked = 0
		for name, asteroid in pairs(prototypes.entity) do
			if asteroid.type == "asteroid" and name:match("^huge%-.+%-asteroid$") then
				local kinetic = resistance(asteroid, "rubia-kinetic")
				if kinetic then
					local max_health = asteroid.get_max_health()
					if max_health <= 5000 then
						checked = checked + 1
						-- Rubia's railgun deals 10,000 rubia-kinetic damage.
						-- huge-metallic_dense and huge-promethium have 10,000 HP and need two shots on Normal.
						local damage = (10000 - (kinetic.decrease or 0)) * (1 - (kinetic.percent or 0))
						runner.assert(damage >= max_health,
							name .. " survives one railgun shot at " .. tostring(damage) .. " damage and " .. max_health .. " HP")
					end
				end
			end
		end
		runner.assert(checked > 0, "no huge asteroid with rubia-kinetic: the test checks nothing")
	end)

	-- Quality asteroids keep the armor of the normal one and gain health with quality, so they take more shots by design.
	runner.test("a huge asteroid of any quality dies to at most three railgun shots", function()
		local checked = 0
		for name, asteroid in pairs(prototypes.entity) do
			if asteroid.type == "asteroid" and name:match("^huge%-.+%-asteroid$") then
				local kinetic = resistance(asteroid, "rubia-kinetic")
				if kinetic and asteroid.get_max_health() <= 5000 then
					local damage = (10000 - (kinetic.decrease or 0)) * (1 - (kinetic.percent or 0))
					for quality_name in pairs(prototypes.quality) do
						if quality_name ~= "quality-unknown" then
							checked = checked + 1
							local max_health = asteroid.get_max_health(quality_name)
							local shots = math.ceil(max_health / damage)
							runner.assert(shots <= 3, name .. " of " .. quality_name .. " quality needs " .. shots
								.. " railgun shots at " .. tostring(damage) .. " damage and " .. max_health .. " HP")
						end
					end
				end
			end
		end
		runner.assert(checked > 0, "no huge asteroid with rubia-kinetic: the test checks nothing")
	end)

	runner.test("K2 rockets meet the same armor as rockets on big asteroids", function()
		local checked = 0
		for name, asteroid in pairs(prototypes.entity) do
			if asteroid.type == "asteroid" and name:match("^big%-.+%-asteroid$") then
				local k2_explosion = resistance(asteroid, "kr-explosion")
				local explosion = resistance(asteroid, "explosion")
				if k2_explosion and explosion then
					checked = checked + 1
					runner.assert(math.abs(k2_explosion.percent - explosion.percent) < 1e-6,
						name .. " has " .. tostring(k2_explosion.percent) .. " kr-explosion and "
							.. tostring(explosion.percent) .. " explosion resistance")
				end
			end
		end
		runner.assert(checked > 0,
			"no big asteroid with both kr-explosion and explosion: the test checks nothing")
	end)

	runner.test("real space connections reach runtime asteroid route levels", function()
		difficulty.prepare_routes(prototypes.space_connection)
		local selected, selected_level
		for _, connection in pairs(prototypes.space_connection) do
			local metadata = quality_runtime.route_metadata(connection)
			local from_level = difficulty.location_level(metadata.from)
			local to_level = difficulty.location_level(metadata.to)
			if from_level > 1 or to_level > 1 then
				local level = difficulty.route_level(metadata, 0.5, "balanced")
				if level > 1 then
					selected, selected_level = connection, level
					break
				end
			end
		end
		runner.assert(selected ~= nil,
			"no existing space connection produced a runtime route level above 1")
		if selected then
			local metadata = quality_runtime.route_metadata(selected)
			runner.assert(selected_level > 1 and metadata.from and metadata.to,
				"runtime route metadata lost real connection endpoints")
		end
	end)

	runner.test("Great Projects reads endpoints from a real belt connection", function()
		local connection
		for _, candidate in pairs(prototypes.space_connection) do
			local from = candidate.from and candidate.from.name
			local to = candidate.to and candidate.to.name
			if (from == "asteroid-belt-inner-edge" and to == "asteroid-belt-outer-edge")
				or (from == "asteroid-belt-outer-edge" and to == "asteroid-belt-inner-edge") then
				connection = candidate
				break
			end
		end
		runner.assert(connection ~= nil,
			"no existing space connection joins the asteroid belt edges")
		if not connection then return end

		local force = {index = 900000001, platforms = {}}
		local departure = {
			valid = true, hub = {valid = true}, index = 900000002, force = force,
			scheduled_for_deletion = 0, completed_trips = 0,
			last_visited_space_location = connection.from,
			space_connection = connection
		}
		local arrival = {
			valid = true, hub = {valid = true}, index = departure.index, force = force,
			scheduled_for_deletion = 0, completed_trips = 1,
			space_location = connection.to
		}
		runner.assert(not great_projects.observe(departure),
			"a real route departure must remain pending until arrival")
		runner.assert(great_projects.observe(arrival),
			"Great Projects did not record a completed trip on the real belt route")
		runner.assert(select(1, great_projects.beltbreaker(force)) == 1,
			"Great Projects did not count the completed belt crossing")
	end)
end
