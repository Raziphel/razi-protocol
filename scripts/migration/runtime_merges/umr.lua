local common = require("scripts.migration.runtime_merges.common")

local M = {}

---@param recipe LuaRecipe?
---@param context RaziRuntimeMergeContext
---@return RaziRuntimeMergePair?
local function pair_for_recipe(recipe, context)
	if not recipe then
		return nil
	end
	local from = recipe.name:match("^umr_interface_(.+)_recipe$")
	return from and context.item_pairs_by_from[from] or nil
end

---@param forces LuaForce[]
---@param pairs RaziRuntimeMergePair[]
function M.disable_old_recipes(forces, pairs)
	for _, force in ipairs(forces) do
		for _, pair in ipairs(pairs) do
			if pair.kind == "items" then
				local recipe = force.recipes["umr_interface_" .. pair.from .. "_recipe"]
				if recipe then
					recipe.enabled = false
				end
			end
		end
	end
end

---@param surface LuaSurface
---@param entity LuaEntity
---@param name string
---@param count ItemCountType
---@param quality string
local function spill(surface, entity, name, count, quality)
	if count <= 0 then
		return
	end
	---@type ItemStackDefinition
	local stack = {name = name, count = count, quality = quality}
	surface.spill_item_stack({
		position = entity.position,
		stack = stack,
		force = entity.force,
	})
end

---@param surface LuaSurface
---@param entity LuaEntity
---@param expelled ItemWithQualityCount[]?
---@param context RaziRuntimeMergeContext
---@param restore_source boolean
local function return_expelled(surface, entity, expelled, context, restore_source)
	local input = entity.get_inventory(defines.inventory.crafter_input)
	for _, item in ipairs(expelled or {}) do
		---@type string
		local name = item.name
		local count = item.count
		local item_pair = context.item_pairs_by_from[name]
		if not restore_source and item_pair then
			name = item_pair.to
		end
		local quality = common.quality_name(item)
		---@type ItemStackDefinition
		local stack = {name = name, count = count, quality = quality}
		---@type ItemCountType
		local inserted = 0
		if input then
			inserted = input.insert(stack)
		end
		if inserted > 0 and not restore_source and item_pair then
			common.record_stack(context)
		end
		if inserted < count then
			local leftover = math.floor(count - inserted)
			spill(surface, entity, name, leftover, quality)
			context.stats.spilled = context.stats.spilled + leftover
		end
	end
end

---@param surface LuaSurface
---@param entities LuaEntity[]
---@param context RaziRuntimeMergeContext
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
