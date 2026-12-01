-- Krastorio 2 Foliax unlocks K2 buildings (AI core, energy control unit,
-- advanced machines, and singularity beacon) in Foliax technologies before
-- their usual K2 chapter. Add discovery prerequisites to the technology that
-- unlocks each recipe: Ribbonia and Muria for chapter 2, Cubium and Tenebris
-- for chapter 3. The discovery cards are not added to Foliax research costs,
-- which its labs do not accept. Leave ancestors of foliax-exodus untouched so
-- the Foliax rocket silo does not move into chapter 2.
-- Source: foliax_3.0.13.zip, foliax_3.0.13/prototypes/technology.lua:2223-2287.

local M = {}
local Graph = require("__razi_lib__/lib/technology_graph")

local chapter_two_recipes = {
	["kr-ai-core"] = true,
	["kr-energy-control-unit"] = true,
	["kr-energy-storage"] = true,
	["foliax-kr-energy-storage"] = true,
	["kr-advanced-assembling-machine"] = true,
	["kr-advanced-furnace"] = true,
	["kr-advanced-chemical-plant"] = true,
	["kr-superior-substation"] = true,
	["kr-small-roboport"] = true,
	["kr-big-roboport"] = true,
	["kr-imersite-powder"] = true,
	["kr-imersite-crystal"] = true,
}

local chapter_gates = {
	[2] = {"planet-discovery-ribbonia", "planet-discovery-muria"},
	[3] = {"planet-discovery-cubium", "planet-discovery-tenebris"},
}

local function is_foliax_technology(name)
	return name:sub(1, #"foliax-adv-") == "foliax-adv-"
		or name == "foliax-ecu"
		or name == "foliax-imersium"
end

local function recipe_chapter(name)
	if not name then
		return nil
	end
	if name == "kr-singularity-beacon" then
		return 3
	end
	if chapter_two_recipes[name] or name:sub(1, #"foliax-imersium-") == "foliax-imersium-" then
		return 2
	end
end

local function note(message)
	if log then
		log("razi-protocol: foliax: " .. message)
	end
end

function M.data_final_fixes()
	if not (mods and mods["foliax"]) then
		return
	end

	local technologies = data.raw.technology or {}
	local chapters = {}
	local names = {}
	for name, technology in pairs(technologies) do
		if is_foliax_technology(name) then
			for _, effect in ipairs(technology.effects or {}) do
				if effect.type == "unlock-recipe" then
					local chapter = recipe_chapter(effect.recipe)
					if chapter and chapter > (chapters[name] or 0) then
						chapters[name] = chapter
					end
				end
			end
		end
	end

	for name in pairs(chapters) do
		names[#names + 1] = name
	end
	table.sort(names)

	for _, name in ipairs(names) do
		if Graph.reaches(technologies, "foliax-exodus", name) then
			note(name .. " skipped: it is an ancestor of foliax-exodus")
		else
			for _, gate in ipairs(chapter_gates[chapters[name]]) do
				if not technologies[gate] then
					note(name .. " skipped missing chapter gate " .. gate)
				elseif Graph.add_prerequisite(technologies, name, gate) then
					note(name .. " gained chapter gate " .. gate)
				end
			end
		end
	end
end

return M
