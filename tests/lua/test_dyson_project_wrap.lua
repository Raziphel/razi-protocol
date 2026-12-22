package.path = "./?.lua;./?/init.lua;" .. package.path

---@param ok boolean
---@param message string
local function check(ok, message)
	if not ok then error(message, 2) end
end

local dyson = require("scripts.dyson.dyson")
local runtime = require("scripts.dyson.runtime")
local marks = require("scripts.journal.marks")

---@param spec table
---@return table
local function node(spec)
	local element = { style = {}, caption = spec.caption, type = spec.type }
	if spec.type == "label" then
		element.style.maximal_width = nil
		_G.drawn_labels[#_G.drawn_labels + 1] = element
	end
	element.add = function(child_spec) return node(child_spec) end
	return element
end

---@param width number
---@param snapshot table
---@param technologies table<string, table>
---@return table
local function draw(width, snapshot, technologies)
	_G.drawn_labels = {}
	local previous_snapshot = runtime.snapshot
	runtime.snapshot = function() return snapshot end
	dyson.render(node({ type = "flow" }), { force = { technologies = technologies } }, {
		embedded = true,
		width = width,
	})
	runtime.snapshot = previous_snapshot
	return _G.drawn_labels
end

local cases = {
	{ name = "no receivers", snapshot = { physical_available = true, receivers = 0, sites = {} } },
	{ name = "receivers", snapshot = { physical_available = true, receivers = 1,
		sites = { { name = "Nauvis", count = 1 } } } },
	{ name = "receiver entity unavailable", snapshot = { physical_available = false, sites = {} } },
	{ name = "unresearched stage", snapshot = { physical_available = false, sites = {} },
		technologies = { [dyson.stages[1][1]] = { researched = false, prerequisites = {} } } },
	{ name = "no technologies", snapshot = { physical_available = false, sites = {} }, technologies = {} },
}

for _, width in ipairs({ 420, 700 }) do
	for _, case in ipairs(cases) do
		local labels = draw(width, case.snapshot, case.technologies or {})
		check(#labels > 0, case.name .. " at width " .. width .. " draws no labels")
		for _, element in ipairs(labels) do
			local caption = element.caption
			local caption_key = type(caption) == "table" and caption[1] or nil
			local unrestricted = caption == marks.done or caption == marks.pending
				or caption_key == "razi-ops.dyson-completed"
				or caption_key == "razi-ops.dyson-pending"
			check(element.style.single_line == false,
				case.name .. " at width " .. width .. " has a single-line label")
			if unrestricted then
				check(element.style.maximal_width == nil,
					"short stage marks and states must not have a width limit")
			else
				check(type(element.style.maximal_width) == "number"
					and element.style.maximal_width <= width,
					case.name .. " at width " .. width .. " has an unbounded label")
			end
		end
	end
end

_G.drawn_labels = nil
print("Dyson project labels wrap within the Journal width across project states")
