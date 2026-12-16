-- Combine duplicate recipe ingredients created when item or fluid merges rename an entry to a prototype the
-- recipe already consumes.
local ingredients = {}

local function same_fluid_limits(a, b)
	return a.temperature == b.temperature
		and a.minimum_temperature == b.minimum_temperature
		and a.maximum_temperature == b.maximum_temperature
		and a.fluidbox_index == b.fluidbox_index
end

local function add_amounts(target, entry)
	target.amount = (target.amount or 0) + (entry.amount or 0)
	if target.ignored_by_stats ~= nil or entry.ignored_by_stats ~= nil then
		target.ignored_by_stats = (target.ignored_by_stats or 0) + (entry.ignored_by_stats or 0)
	end
end

local function sorted_names(set)
	local names = {}
	for name in pairs(set) do
		names[#names + 1] = name
	end
	table.sort(names)
	return names
end

local function merge_entry(seen, entry, kind)
	if kind == "item" then
		local first = seen[entry.name]
		if first then
			add_amounts(first, entry)
			return true, false
		end
		seen[entry.name] = entry
		return false, false
	end
	local existing = seen[entry.name]
	if existing then
		for _, candidate in ipairs(existing) do
			if same_fluid_limits(candidate, entry) then
				add_amounts(candidate, entry)
				return true, false
			end
		end
		existing[#existing + 1] = entry
		return false, true
	end
	seen[entry.name] = {entry}
	return false, false
end

--- Merge duplicate ingredient entries of `kind` ("item" or "fluid") in `entries`.
function ingredients.merge_duplicates(recipe_name, entries, kind)
	if type(entries) ~= "table" then
		return
	end
	local seen, merged, kept_separate = {}, {}, {}
	local write = 1
	for read = 1, #entries do
		local entry = entries[read]
		if type(entry) == "table" and entry.type == kind then
			local was_merged, was_kept_separate = merge_entry(seen, entry, kind)
			if was_merged then
				merged[entry.name] = true
				entry = nil
			elseif was_kept_separate then
				kept_separate[entry.name] = true
			end
		end
		if entry ~= nil then
			entries[write] = entry
			write = write + 1
		end
	end
	for i = write, #entries do
		entries[i] = nil
	end
	if next(merged) then
		local label = kind == "fluid" and "merged duplicate fluid ingredient " or "merged duplicate ingredient "
		log("razi-protocol: " .. label .. table.concat(sorted_names(merged), ", ") .. " in recipe " .. recipe_name)
	end
	if next(kept_separate) then
		log("razi-protocol: recipe " .. recipe_name .. " keeps two entries of fluid "
			.. table.concat(sorted_names(kept_separate), ", "))
	end
end

return ingredients