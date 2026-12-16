local crushed_coal_weight = {}

function crushed_coal_weight.data_final_fixes()
	local mod_data = (data.raw["mod-data"] or {})["razi-merges"]
	local runtime_pairs = mod_data and type(mod_data.data) == "table" and mod_data.data.runtime_pairs
	if type(runtime_pairs) ~= "table" then
		return
	end
	local merged_248k_coal = false

	for _, pair in ipairs(runtime_pairs) do
		if pair.from == "fi_crushed_coal" and pair.to == "ei-crushed-coal" then
			merged_248k_coal = true
			break
		end
	end

	local item = (data.raw.item or {})["ei-crushed-coal"]
	if merged_248k_coal and item and item.weight == nil then
		-- 248k coal weighs 2 kg; keep its stored weight when it becomes ESI coal.
		item.weight = 2 * kg
		log("razi-protocol: ei-crushed-coal weight = 2 kg for 248k coal merge")
	end
end

return crushed_coal_weight
