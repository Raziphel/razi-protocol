local common = require("scripts.migration.crushed_coal_merge.common")

local M = {}

local function pair_for_recipe(recipe, context)
	if not recipe then
		return nil
	end
	local from = recipe.name:match("^umr_interface_(.+)_recipe$")
	return from and context.pairs_by_from[from] or nil
end

function M.disable_old_recipes(forces, pairs)
	for _, force in ipairs(forces) do
		for _, pair in ipairs(pairs) do
			local recipe = force.recipes["umr_interface_" .. pair.from .. "_recipe"]
			if recipe then
				recipe.enabled = false
			end
		end
	end
end

local function spill(surface, entity, stack)
	if stack.count <= 0 then
		return
	end
	surface.spill_item_stack({
		position = entity.position,
		stack = stack,
		force = entity.force,
	})
end

local function return_expelled(surface, entity, expelled, context, restore_source)
	local input = entity.get_inventory(defines.inventory.crafter_input)
	for _, item in ipairs(expelled or {}) do
		local name = item.name
		local item_pair = context.pairs_by_from[name]
		if not restore_source and item_pair then
			name = item_pair.to
		end
		local stack = {name = name, count = item.count, quality = common.quality_name(item)}
		local inserted = input and input.insert(stack) or 0
		if inserted > 0 and not restore_source and item_pair then
			common.record_stack(context)
		end
		if inserted < stack.count then
			spill(surface, entity, {name = name, count = stack.count - inserted, quality = stack.quality})
			context.stats.spilled = context.stats.spilled + stack.count - inserted
		end
	end
end

function M.process_surface(surface, entities, context)
	for _, entity in ipairs(entities) do
		local is_machine = entity.type == "assembling-machine"
		local is_machine_ghost = entity.type == "entity-ghost" and entity.ghost_type == "assembling-machine"
		if is_machine or is_machine_ghost then
			local recipe, quality = entity.get_recipe()
			local pair = pair_for_recipe(recipe, context)
			if pair then
				local target_recipe = "umr_interface_" .. pair.to .. "_recipe"
				if not prototypes.recipe[target_recipe] then
					context.skip_inventories[common.entity_key(entity)] = true
					common.record_manual(context)
				else
					local old_quality = quality and quality.name or "normal"
					local expelled = entity.set_recipe(target_recipe, old_quality)
					local current, current_quality = entity.get_recipe()
					local confirmed = current and current.name == target_recipe
						and (current_quality and current_quality.name or "normal") == old_quality
					if confirmed then
						if is_machine then
							return_expelled(surface, entity, expelled, context, false)
						end
					else
						context.skip_inventories[common.entity_key(entity)] = true
						common.record_failure(context, pair.from)
						if is_machine then
							return_expelled(surface, entity, expelled, context, true)
						end
					end
				end
			end
		end
	end
end

return M
