-- Razi Rocket Reusability owns wreck spawning, beacons and salvage outputs.
-- These optional, source-safe bulk recipes reuse its *final* K2SO/Muluna-
-- adjusted output rather than copying or replacing another mod's economy.
-- No prerequisite is added to a planet, rocket silo or source technology.
local M = {}

local function present(kind, name)
  return data.raw[kind] and data.raw[kind][name]
end

local function ingredient_ready(entry)
  return entry.name and present("item", entry.name)
end

local function unlocked_technology(name)
  local tech = present("technology", name)
  return tech and tech.hidden ~= true and tech.enabled ~= false
end

-- A furnace has a fixed number of source slots; assembling machines take any number of ingredients.
local function too_small_for(category, item_count)
  for _, furnace in pairs(data.raw.furnace or {}) do
    if (furnace.source_inventory_size or 1) < item_count then
      for _, served in ipairs(furnace.crafting_categories or {}) do
        if served == category then return true end
      end
    end
  end
  return false
end

-- The copies need 2-3 ingredients, the native recipe needs one. Drop the categories that a furnace with too few source slots
-- serves (Krastorio's kr-crusher, one slot, shares kr-crushing with the assemblers), so it is not listed as able to craft a recipe
-- it cannot make. A category is dropped only while another one stays. The assembler that serves nothing but the dropped category
-- (kr-crusher__rigor-module) no longer makes these recipes; that is accepted.
local function keep_craftable_categories(recipe)
  local item_count = 0
  for _, ingredient in ipairs(recipe.ingredients) do
    if ingredient.type == nil or ingredient.type == "item" then item_count = item_count + 1 end
  end
  local categories = recipe.categories
  if not categories or #categories < 2 then return end
  local kept = {}
  for _, category in ipairs(categories) do
    if not too_small_for(category, item_count) then kept[#kept + 1] = category end
  end
  if #kept == 0 or #kept == #categories then return end
  log("razi-protocol: " .. recipe.name .. " drops the crafting categories served by furnaces taking fewer than " .. item_count
    .. " ingredients, keeping " .. table.concat(kept, ", "))
  recipe.categories = kept
end

local function boosted_outputs(native, batches, small_bonus)
  local outputs = table.deepcopy(native.results or {})
  local bonus_given = false
  for _, result in ipairs(outputs) do
    if result.amount then result.amount = result.amount * batches end
    if result.amount_min then result.amount_min = result.amount_min * batches end
    if result.amount_max then result.amount_max = result.amount_max * batches end
    -- The first native non-chunk output gets a small fixed handling bonus.
    -- This adapts to incomplete rocket parts AND K2SO's source-safe fallback.
    if not bonus_given and result.name ~= "rocket-chunk"
      and (result.type == nil or result.type == "item") then
      if result.amount_min and result.amount_max then
        result.amount_min = result.amount_min + small_bonus
        result.amount_max = result.amount_max + small_bonus
        bonus_given = true
      elseif result.amount then
        result.amount = result.amount + small_bonus
        bonus_given = true
      end
    end
  end
  return bonus_given and outputs or nil
end

local RECIPE_ICON = "__razi-rocket-reusability__/graphics/icons/rocket-chunk-crushing.png"
local TECHNOLOGY_ICON = "__razi-rocket-reusability__/graphics/icons/rocket-reusability-research.png"

local function add_icon_badge(prototype, icon, icon_size, badge, scale, shift)
  if prototype.icons ~= nil or prototype.icon ~= icon or (prototype.icon_size or 64) ~= icon_size then
    return false
  end

  prototype.icons = {
    {icon = icon, icon_size = icon_size},
    {icon = badge, icon_size = 64, scale = scale, shift = shift},
  }
  prototype.icon = nil
  prototype.icon_size = nil
  return true
end

local tiers = {
  {
    name = "razi-rocket-salvage-precision",
    badge = "__space-age__/graphics/icons/holmium-plate.png",
    prerequisites = {"remnant-beacon", "planet-discovery-fulgora"},
    ingredients = {
      {type="item", name="rocket-chunk", amount=3},
      {type="item", name="holmium-plate", amount=1}
    },
    batches=3, bonus=1, time_factor=0.85, count=550, order="a"
  },
  {
    name = "razi-rocket-salvage-cryogenic",
    badge = "__space-age__/graphics/icons/ice.png",
    prerequisites = {"razi-rocket-salvage-precision", "planet-discovery-aquilo"},
    ingredients = {
      {type="item", name="rocket-chunk", amount=4},
      {type="item", name="ice", amount=15},
      {type="item", name="processing-unit", amount=2}
    },
    batches=4, bonus=1, time_factor=0.75, count=900, order="b"
  },
  {
    name = "razi-rocket-salvage-network",
    badge = "__Moshine__/graphics/icons/optical-fiber.png",
    prerequisites = {
      "razi-rocket-salvage-cryogenic",
      "razi-network-precision-matrix", "interplanetary-trade-logistics"
    },
    ingredients = {
      {type="item", name="rocket-chunk", amount=6},
      {type="item", name="razi-network-precision-matrix", amount=1}
    },
    batches=6, bonus=2, time_factor=0.70, count=1500, order="c"
  }
}

function M.data_final_fixes()
  if not (mods and mods["razi-rocket-reusability"]) then return end
  local native = present("recipe","rocket-chunk-processing")
  local beacon = present("technology","remnant-beacon")
  if not (native and native.results and beacon and beacon.unit
    and beacon.unit.ingredients and ingredient_ready({name="rocket-chunk"})) then
    return
  end

  for _, tier in ipairs(tiers) do
    local valid = not present("technology",tier.name)
      and not present("recipe",tier.name.."-processing")
    for _, prereq in ipairs(tier.prerequisites) do
      valid = valid and unlocked_technology(prereq)
    end
    for _, ingredient in ipairs(tier.ingredients) do
      valid = valid and ingredient_ready(ingredient)
    end
    local outputs = boosted_outputs(native,tier.batches,tier.bonus)
    if valid and outputs then
      local recipe = table.deepcopy(native)
      recipe.name = tier.name.."-processing"
      recipe.localised_name = {"recipe-name."..recipe.name}
      recipe.localised_description = {"recipe-description."..recipe.name}
      recipe.enabled = false
      recipe.ingredients = table.deepcopy(tier.ingredients)
      recipe.results = outputs
      keep_craftable_categories(recipe)
      recipe.energy_required = math.max(1, (native.energy_required or 2)
        * tier.batches * tier.time_factor)
      -- No productivity stacking on bulk bonus recipes.
      recipe.allow_productivity = false
      recipe.auto_recycle = false
      recipe.order = "z[razi-salvage]-"..tier.order
      local recipe_icon_changed = add_icon_badge(recipe, RECIPE_ICON, 64, tier.badge, 0.28125, {9, -9})
      local tech = {
        type = "technology",
        name = tier.name,
        icon = TECHNOLOGY_ICON,
        icon_size = 190,
        prerequisites = table.deepcopy(tier.prerequisites),
        effects = {{type="unlock-recipe",recipe=recipe.name}},
        unit = {
          count = tier.count,
          ingredients = table.deepcopy(beacon.unit.ingredients),
          time = beacon.unit.time or 60
        },
        order = "z[razi-salvage]-"..tier.order
      }
      local tech_icon_changed = add_icon_badge(tech, TECHNOLOGY_ICON, 190, tier.badge, 0.84375, {45, -45})
      if recipe_icon_changed then
        log("razi-protocol: icon of recipe " .. recipe.name .. " from its original icon")
      end
      if tech_icon_changed then
        log("razi-protocol: icon of technology " .. tech.name .. " from its original icon")
      end
      data:extend({recipe,tech})
    end
  end
end

return M
