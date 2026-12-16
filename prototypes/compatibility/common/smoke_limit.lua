local M = {}

local OWNERS = {"bismuth", "crystalline", "metallic_dense", "oxyde_rad"}
local SIZES = {"chunk", "small", "medium", "big", "huge"}
local UNUSED_SMOKES = {"kr-virus-particle-smoke", "maraxsis-nuclear-bubbles"}

local function note(message)
	if log then
		log("razi-protocol: smoke limit: " .. message)
	end
end

local function deep_equal(left, right, checked)
	if left == right then
		return true
	end
	if type(left) ~= type(right) or type(left) ~= "table" then
		return false
	end

	checked[left] = checked[left] or {}
	if checked[left][right] then
		return true
	end
	checked[left][right] = true

	for key, value in pairs(left) do
		if right[key] == nil or not deep_equal(value, right[key], checked) then
			return false
		end
	end
	for key in pairs(right) do
		if left[key] == nil then
			return false
		end
	end
	return true
end

local function equal_except_name(left, right)
	for key, value in pairs(left) do
		if key ~= "name" and (right[key] == nil or not deep_equal(value, right[key], {})) then
			return false
		end
	end
	for key in pairs(right) do
		if key ~= "name" and left[key] == nil then
			return false
		end
	end
	return true
end

local function rewrite_smoke_references(value, replacements, seen)
	if type(value) ~= "table" or seen[value] then
		return
	end
	seen[value] = true

	if value.type == "create-trivial-smoke" then
		local replacement = replacements[value.smoke_name]
		if replacement then
			value.smoke_name = replacement
		end
	end

	for _, nested in pairs(value) do
		rewrite_smoke_references(nested, replacements, seen)
	end
end

local function collect_string_references(value, references, seen)
	if type(value) == "string" then
		references[value] = true
	elseif type(value) == "table" and not seen[value] then
		seen[value] = true
		for _, nested in pairs(value) do
			collect_string_references(nested, references, seen)
		end
	end
end

local function prototype_string_references(raw)
	local references = {}
	local seen = {}
	for _, prototypes in pairs(raw) do
		if type(prototypes) == "table" then
			for _, prototype in pairs(prototypes) do
				if type(prototype) == "table" then
					for key, value in pairs(prototype) do
						-- A prototype's root name identifies it; nested name fields are still references.
						if key ~= "name" then
							collect_string_references(value, references, seen)
						end
					end
				end
			end
		end
	end
	return references
end

function M.data_final_fixes()
	local raw = data and data.raw
	local smokes = raw and raw["trivial-smoke"]
	if not smokes then
		return
	end

	-- These mods copy vanilla metallic asteroid smokes and reference the copies in explosions:
	-- planetaris-hyarion/prototypes/entities/asteroids/smoke.lua:7-52,
	-- Crystalline-Library/prototypes/asteroid/smoke.lua:7-52, and
	-- bellicos-and-aegis/prototypes/entity/asteroids/smoke.lua:7-110.
	local replacements = {}
	for _, owner in ipairs(OWNERS) do
		for _, size in ipairs(SIZES) do
			local name = "asteroid-smoke-" .. owner .. "-" .. size
			local original_name = "asteroid-smoke-metallic-" .. size
			local copy = smokes[name]
			local original = smokes[original_name]
			if copy and original and equal_except_name(copy, original) then
				smokes[name] = nil
				replacements[name] = {original_name = original_name, copy = copy}
			end
		end
	end

	if next(replacements) then
		local targets = {}
		for name, replacement in pairs(replacements) do
			targets[name] = replacement.original_name
		end
		for _, explosion in pairs(raw.explosion or {}) do
			rewrite_smoke_references(explosion, targets, {})
		end
	end

	-- A copy still named anywhere outside the rewritten explosion effects stays.
	local references = prototype_string_references(raw)
	for name, replacement in pairs(replacements) do
		if references[name] then
			smokes[name] = replacement.copy
		else
			note("removed " .. name .. " in favor of " .. replacement.original_name)
		end
	end

	-- Krastorio 2 defines an unused virus smoke (prototypes/smokes/virus-particle-smoke.lua:5);
	-- Maraxsis only defines these bubbles (prototypes/entity/bubbles.lua:35).
	for _, name in ipairs(UNUSED_SMOKES) do
		if smokes[name] and not references[name] then
			smokes[name] = nil
			note("removed unreferenced " .. name)
		end
	end
end

return M
