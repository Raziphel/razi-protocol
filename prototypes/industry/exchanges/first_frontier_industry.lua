-- Early cross-star factory. An optional alternative to existing production,
-- never a new requirement for reaching a planet. Keep the native recipe and
-- its source technology in charge.
local production=require("prototypes.industry.exchanges.planet_production_exchanges")
local M={}

-- Castra Prime 0.9.6 moves piercing magazines to castra-crafting, 0.10.0 keeps
-- their own category and adds castra-forge.
-- Read the REAL source recipe on every data-final-fixes run so another
-- mod's category override does not silently delete our optional factory.
local function native_category(name,fallback)
  local recipes=data and data.raw and data.raw.recipe
  local recipe=recipes and recipes[name]
  if not recipe then return fallback end
  ---@diagnostic disable-next-line: undefined-field
  return recipe.category or (recipe.categories and recipe.categories[1])
    or fallback
end

M.rules={
  -- Castra gets a reason to receive biological composites and Moshine
  -- circuits. Use the native magazine recipe if K2SO has kept it.
  {
    name="razi-frontier-castra-composite-rounds",
    required_mods={"Moshine","castra-prime"},
    source="piercing-rounds-magazine",product="piercing-rounds-magazine",
    category=native_category("piercing-rounds-magazine","castra-crafting"),
    keep_native_category=true,working_world="castra",
    planets={"planet-discovery-castra","planet-discovery-gleba",
      "planet-discovery-moshine"},
    supplier_recipes={{recipe="carbon-fiber",product="carbon-fiber"},
      {recipe="silicon-cell",product="silicon-cell"}},
    science={"solaris-tech-card","nyxaris-tech-card"},
    additional={{type="item",name="carbon-fiber",amount=1},
      {type="item",name="silicon-cell",amount=1}},
    batch=4,bonus=1,target_bonus_fraction=0.20,count=640,time=45,
    bonus_icon="carbon-fiber",
    require_supplier_provenance=true,max_bonus_fraction=0.25,min_throughput_ratio=1.04,
    time_multiplier=1.15
  }
}

-- An exchange gets one category of its source recipe. Castra Prime lists its
-- Forge as an extra category, so the alternative needs it as well.
local function add_castra_forge(rule)
  local recipes=data.raw.recipe
  local source,alternative=recipes[rule.source],recipes[rule.name]
  if not source or not alternative then return end
  local categories=alternative.categories or {}
  for _,category in ipairs(source.categories or {}) do
    if category=="castra-forge" and rule.category~=category then
      categories[#categories+1]=category
      alternative.categories=categories
      return
    end
  end
end

function M.data_final_fixes()
  -- Existing exchange engine checks producer recipes, research unlocks,
  -- science labs, legal machines/surfaces, caps and interdependence setting.
  production.register_additional(M.rules)
  for _,rule in ipairs(M.rules) do add_castra_forge(rule) end
end
return M
