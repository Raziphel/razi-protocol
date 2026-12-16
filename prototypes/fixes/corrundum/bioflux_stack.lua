local bioflux_stack = {}

-- The ice box of Corrundum counts stacks using values written into control.lua: bioflux and raw-fish are both 100
-- (1.0.51: lines 276-279, 292-295, 503-506). K2 raises bioflux to 200 and raw-fish to 50. Until Corrundum PR #88
-- reads sizes from item prototypes, keep these two values within the sizes its runtime expects.
function bioflux_stack.data_final_fixes()
	local bioflux = data.raw.capsule and data.raw.capsule.bioflux
	if mods["corrundum"] and bioflux and bioflux.stack_size > 100 then
		bioflux.stack_size = 100
		log("razi-protocol: bioflux stack_size = 100 (corrundum ice box, until corrundum #88)")
	end

	local raw_fish = data.raw.capsule and data.raw.capsule["raw-fish"]
	if mods["corrundum"] and raw_fish and raw_fish.stack_size and raw_fish.stack_size < 100 then
		raw_fish.stack_size = 100
		log("razi-protocol: raw-fish stack_size = 100 (corrundum ice box, until corrundum #88)")
	end
end

return bioflux_stack
