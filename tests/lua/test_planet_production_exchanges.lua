---@diagnostic disable: missing-fields, need-check-nil, assign-type-mismatch, undefined-field, param-type-mismatch
package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(value, reason)
  if not value then error(reason, 2) end
end

local function clone(value)
  if type(value) ~= "table" then return value end
  local copied = {}
  for key, inner in pairs(value) do copied[clone(key)] = clone(inner) end
  return copied
end
rawset(table, "deepcopy", clone)

local function ingredients(list)
  local result = {}
  for _, pair in ipairs(list) do
    result[#result + 1] = {type=pair[1], name=pair[2], amount=pair[3]}
  end
  return result
end

local function source_recipe(name, output, results, materials, category)
  return {
    type="recipe", name=name, enabled=false,
    category=category, energy_required=2, allow_productivity=true,
    icon="__base__/graphics/icons/iron-plate.png", icon_size=64,
    ingredients=ingredients(materials), results=ingredients(results),
    main_product=output
  }
end

-- Factorio 2.1: the base science packs are "item" prototypes; the system
-- tech cards of the mods are "tool" prototypes.
local function setup(options)
  options = options or {}
  local items={}
  for _, name in ipairs({
    "kr-rare-metals", "kr-electronic-components",
    "kr-silicon", "kr-glass", "plastic-bar", "holmium-plate",
    "carbon-fiber", "silicon-cell", "stone"
  }) do
    items[name]={icon="__base__/graphics/icons/iron-plate.png",icon_size=64}
  end
  local capsules={bioflux={
    icon="__space-age__/graphics/icons/bioflux.png",icon_size=64
  }}
  for _, name in ipairs({"automation-science-pack", "logistic-science-pack",
    "chemical-science-pack", "production-science-pack",
    "utility-science-pack"}) do items[name]={} end
  local fluids={}
  for _, name in ipairs({"kr-molten-rare-metals", "water", "kr-dirty-water"}) do
    fluids[name]={}
  end
  local recipes={
    ["kr-casting-rare-metals"]=source_recipe("kr-casting-rare-metals",
      "kr-rare-metals",{
        {"item", "kr-rare-metals", 1},{"fluid", "kr-dirty-water", 5}
      },{
        {"fluid", "kr-molten-rare-metals", 10},
        {"fluid", "water", 10}
      },"metallurgy"),
    ["kr-electronic-components"]=source_recipe("kr-electronic-components",
      "kr-electronic-components",{{"item","kr-electronic-components",4}},{
        {"item","kr-silicon",2},{"item","kr-glass",2},
        {"item","plastic-bar",2}
      },"crafting"),
    ["piercing-rounds-magazine"]=source_recipe("piercing-rounds-magazine",
      "piercing-rounds-magazine",{{"item","piercing-rounds-magazine",1}},{
        {"item","stone",2}},"crafting"),
    ["kr-electromagnetic-research-data"]={
      surface_conditions={{property="magnetic-field",min=99,max=99}}}
  }
  recipes["kr-casting-rare-metals"].results[2].ignored_by_productivity=5
  local techs={}
  for _, name in ipairs({
    "planet-discovery-vulcanus","planet-discovery-gleba",
    "planet-discovery-fulgora","planet-discovery-aquilo",
    "vibrant-discovery","vespera-discovery",
    "beetlejuice-discovery","umbra-discovery"
  }) do
    techs[name]={name=name,prerequisites={},
      icon="__base__/graphics/technology/automation.png",icon_size=256}
  end
  for _, rule in ipairs({
    {"foundry","kr-casting-rare-metals"},
    {"kr-electronic-components","kr-electronic-components"},
    {"military-piercing","piercing-rounds-magazine"}
  }) do
    techs[rule[1]]=techs[rule[1]] or {name=rule[1],prerequisites={},
      icon="__base__/graphics/technology/automation.png",icon_size=256}
    techs[rule[1]].effects={{type="unlock-recipe",recipe=rule[2]}}
  end
  local raw={
    item=items,fluid=fluids,recipe=recipes,technology=techs,
    capsule=capsules,
    -- the magazine is an "ammo" prototype, not an "item"
    ammo={["piercing-rounds-magazine"]={
      icon="__base__/graphics/icons/iron-plate.png",icon_size=64}},
    tool={["calidus-tech-card"]={},["solaris-tech-card"]={},
      ["nyxaris-tech-card"]={}},
    planet={vulcanus={surface_properties={pressure=4000}},
      fulgora={surface_properties={["magnetic-field"]=99}}},
    lab={["kr-advanced-lab"]={inputs={"calidus-tech-card",
      "solaris-tech-card","nyxaris-tech-card",
      "automation-science-pack","logistic-science-pack",
      "chemical-science-pack","production-science-pack",
      "utility-science-pack"}}},
    ["assembling-machine"]={
      foundry={crafting_categories={"metallurgy"},fluid_boxes={
        {production_type="input"},{production_type="input"},
        {production_type="output"}}},
      ["electromagnetic-plant"]={crafting_categories={"electromagnetics"}}
    }
  }
  if options.hidden_bioflux then capsules.bioflux.hidden=true end
  if options.missing_magnetic_field then
    raw.planet.fulgora.surface_properties["magnetic-field"]=20
  end
  if options.late_native_unlock then
    techs["kr-electronic-components"].prerequisites={"beetlejuice-discovery"}
  end
  if options.tenebris_style_icon then
    -- Tenebris chitin-processing uses a 64px icon with no icon_size field.
    techs["kr-electronic-components"].icon=
      "__tenebris-prime__/graphics/icons/chitin.png"
    techs["kr-electronic-components"].icon_size=nil
  end
  if options.layered_native_icon then
    techs["kr-electronic-components"].icon=nil
    techs["kr-electronic-components"].icon_size=nil
    techs["kr-electronic-components"].icons={{
      icon="__base__/graphics/icons/iron-plate.png",icon_size=64
    }}
  end
  if options.unavailable_native_unlock then
    techs["kr-electronic-components"].effects={}
  end
  if options.incomplete_native_recipe then
    recipes["kr-casting-rare-metals"].results={}
  end
  if options.without_second_lab then
    raw.lab={}
  end
  if options.no_vulcanus_foundry_output then
    raw["assembling-machine"].foundry.fluid_boxes={
      {production_type="input"},{production_type="input"}}
  end
  if options.electromagnetic_machine_excluded then
    raw["assembling-machine"]["electromagnetic-plant"].surface_conditions={
      {property="magnetic-field", max=20}}
  end
  if options.electromagnetic_ingredient_limit then
    raw["assembling-machine"]["electromagnetic-plant"].ingredient_count=
      options.electromagnetic_ingredient_limit
  end
  if options.science_as_tool then
    -- Mods that still ship their packs as "tool" prototypes keep working.
    for _, name in ipairs({"automation-science-pack","logistic-science-pack",
      "chemical-science-pack","production-science-pack",
      "utility-science-pack"}) do
      raw.tool[name]=raw.item[name]; raw.item[name]=nil
    end
  end
  if options.without_science_packs then
    for _, name in ipairs({"chemical-science-pack","production-science-pack",
      "utility-science-pack"}) do raw.item[name]=nil end
  end
  rawset(_G,"data",{raw=raw,extend=function(self,prototypes)
    for _, prototype in ipairs(prototypes) do
      self.raw[prototype.type]=self.raw[prototype.type] or {}
      check(not self.raw[prototype.type][prototype.name],
        "Duplicate production exchange prototype")
      self.raw[prototype.type][prototype.name]=prototype
    end
  end})
  rawset(_G,"mods",options.no_k2 and {} or {
    ["Krastorio2-spaced-out"]="2.0.17"
  })
  package.loaded["prototypes.industry.exchanges.planet_production_exchanges"]=nil
  package.loaded["prototypes.industry.exchanges.exchange_rules"]=nil
  package.loaded["prototypes.industry.exchanges.exchange_support"]=nil
  return raw,require("prototypes.industry.exchanges.planet_production_exchanges")
end

local function ingredient(recipe, name)
  for _, item in ipairs(recipe.ingredients or {}) do
    if item.name==name then return item.amount end
  end
end

local function product(recipe, name)
  for _, item in ipairs(recipe.results or {}) do
    if item.name==name then return item.amount end
  end
end

local function has_icon(recipe, path)
  for _, icon in ipairs(recipe.icons or {}) do
    if icon.icon == path then return true end
  end
  return false
end

local full, module=setup()
-- Even with a large machine/lab catalogue, exchange checks should only
-- enumerate both catalogues once across all candidate recipes.
local machine_scans,lab_scans=0,0
setmetatable(full["assembling-machine"],{__pairs=function(t)
  machine_scans=machine_scans+1
  return next,t,nil
end})
setmetatable(full.lab,{__pairs=function(t)
  lab_scans=lab_scans+1
  return next,t,nil
end})
-- Irrelevant technologies must not change native unlock selection.
for i=1,600 do
  full.technology["unrelated-tech-"..i]={
    name="unrelated-tech-"..i,
    effects={{type="unlock-recipe",recipe="some-other-product-"..i}}
  }
end
-- A normal recipe with a lower cap than the exchange cap keeps its own.
full.recipe["kr-casting-rare-metals"].maximum_productivity=0.5
local original=clone(full.recipe)
module.data_final_fixes()
check(full.recipe["razi-bio-rare-metal-casting"].maximum_productivity==0.5,
  "An exchange went above the productivity cap of its normal recipe")
check(machine_scans==1 and lab_scans==1,
  "Manufacturing compatibility rebuilt its machine or lab catalog per recipe")
local names={
  "razi-bio-rare-metal-casting",
  "razi-electrobiological-components"
}
for _,name in ipairs(names) do
  local rule=require("prototypes.industry.exchanges.industry_portfolio")
  check(rule.keep(name),"A core cross-world exchange must be curated")
end
for _, name in ipairs(names) do
  local recipe, tech=full.recipe[name],full.technology[name]
  check(recipe and tech,"Missing integrated production exchange: "..name)
  check(recipe.enabled==false and recipe.auto_recycle==false,
    "Production exchange auto-unlocked or has recursive recycling")
  check(recipe.allow_productivity==true
    and recipe.maximum_productivity==(name=="razi-bio-rare-metal-casting" and 0.5 or 2),
    "Cross-planet recipe lost the productivity of the normal recipe or its +200% cap")
  check(#recipe.icons>=1 and tech.icon,"Recipe or technology icon missing")
  if name=="razi-bio-rare-metal-casting" then
    check(has_icon(recipe,"__space-age__/graphics/icons/bioflux.png"),
      "Bioflux capsule bonus icon is missing from the casting recipe")
  end
  check(tech.effects[1].recipe==name,"Exchange not unlocked by its research")
  for _,pack in ipairs(tech.unit.ingredients) do
    check(not pack[1]:find("tech%-card"),
      "Exchange research must not demand earlier-star tech cards")
  end
end
check(product(full.recipe[names[1]],"kr-rare-metals")==5,
  "Bioflux metallurgy should output five rare metals from four batches")
check(ingredient(full.recipe[names[1]],"kr-molten-rare-metals")==36,
  "Bio-molten casting lost its native molten rare-metal input")
check(ingredient(full.recipe[names[1]],"bioflux")==2,
  "Gleba is not providing industrial bioflux")
check(product(full.recipe[names[1]],"kr-dirty-water")==20,
  "Native casting byproduct was not preserved and scaled")
check(product(full.recipe[names[2]],"kr-electronic-components")==19,
  "Fulgora electronics must yield 19 from sixteen native components")
check(ingredient(full.recipe[names[2]],"kr-silicon")==8,
  "Electronics must retain all four native silicon batches")
check(ingredient(full.recipe[names[2]],"holmium-plate")==1
  and ingredient(full.recipe[names[2]],"bioflux")==1,
  "Missing Fulgora or Gleba import")
check(full.recipe[names[2]].surface_conditions[1].property=="magnetic-field",
  "Electromagnetic exchange escaped Fulgora's magnetic-field restriction")
local fast=full.recipe["razi-electrobiological-components"]
local native_batch=16
local output_per_second=19/fast.energy_required
local native_per_second=native_batch/(4*2)
check(output_per_second>native_per_second and
  output_per_second/native_per_second<=1.1700001,
  "Electrobiological acceleration must be worthwhile but bounded")
for _, native in ipairs({
  "kr-casting-rare-metals","kr-electronic-components"
}) do
  local before=original[native]
  local after=full.recipe[native]
  check(product(before, native=="kr-casting-rare-metals" and "kr-rare-metals"
    or native)==product(after,
      native=="kr-casting-rare-metals" and "kr-rare-metals" or native),
    "Native production recipe altered: "..native)
end
check(#full.technology[names[1]].prerequisites==3,
  "Vulcanus/Gleba/native foundry research are required")
check(#full.technology[names[2]].prerequisites==3,
  "Fulgora/Gleba/native electronics research are required")
module.data_final_fixes()
check(machine_scans==1 and lab_scans==1,
  "Repeated exchange registration scanned all machines or labs again")
for _, name in ipairs(names) do
  check(full.recipe[name] and full.technology[name],
    "Repeated integration removed or duplicated a recipe")
end

-- Science packs of the base game are "item" prototypes in 2.1; a pack that
-- exists as a "tool" (older mods) still counts, a missing one does not.
local legacy_tools, tool_engine=setup({science_as_tool=true})
tool_engine.data_final_fixes()
check(legacy_tools.recipe[names[1]] and legacy_tools.recipe[names[2]],
  "Packs shipped as tool prototypes must still be found")
local no_packs, no_packs_engine=setup({without_science_packs=true})
no_packs_engine.data_final_fixes()
check(not no_packs.recipe[names[2]] and not no_packs.technology[names[2]],
  "A missing research pack must suppress the exchange that needs it")

-- Copying a third-party technology icon must not upscale a 64px image
-- into a 256px source rectangle (e.g. Tenebris Prime's chitin.png).
local tenebris, tenebris_module=setup({tenebris_style_icon=true})
tenebris_module.data_final_fixes()
local copied_chitin=tenebris.technology["razi-electrobiological-components"]
check(copied_chitin and copied_chitin.icon==
  "__tenebris-prime__/graphics/icons/chitin.png",
  "Exchange research lost its native Tenebris icon")
check(copied_chitin.icon_size==nil,
  "Missing native icon_size must retain Factorio's 64px default")
check(tenebris.technology["kr-electronic-components"].icon_size==nil,
  "Exchange registration unexpectedly modified source technology icon size")

local layered, layered_module=setup({layered_native_icon=true})
layered_module.data_final_fixes()
local copied_layers=layered.technology["razi-electrobiological-components"]
check(copied_layers and copied_layers.icon==nil and copied_layers.icon_size==nil
  and copied_layers.icons and copied_layers.icons[1].icon_size==64,
  "Layered native technology icons must preserve their own image dimensions")
check(full.technology["razi-electrobiological-components"].icon_size==256,
  "Explicit 256px technology artwork was not preserved")

local function absent(options, expected)
  local raw, compat=setup(options)
  compat.data_final_fixes()
  for _, name in ipairs(names) do
    if expected[name] then
      check(raw.recipe[name],"Optional guard suppressed another valid exchange")
    else
      check(not raw.recipe[name] and not raw.technology[name],
        "Guard incorrectly added an exchange: "..name)
    end
  end
end
absent({no_k2=true},{})
absent({hidden_bioflux=true},{})
absent({missing_magnetic_field=true},{
  ["razi-bio-rare-metal-casting"]=true
})
absent({late_native_unlock=true},{
  ["razi-bio-rare-metal-casting"]=true
})
absent({unavailable_native_unlock=true},{
  ["razi-bio-rare-metal-casting"]=true
})
absent({incomplete_native_recipe=true},{
  ["razi-electrobiological-components"]=true
})
absent({without_second_lab=true},{})
absent({no_vulcanus_foundry_output=true},{
  ["razi-electrobiological-components"]=true
})
absent({electromagnetic_machine_excluded=true},{
  ["razi-bio-rare-metal-casting"]=true
})
-- An optional premium recipe must fit a real machine's distinct input slots.
-- The native electromagnetics recipe has three items; the freight recipe
-- adds bioflux and holmium, for five distinct ingredients.
absent({electromagnetic_ingredient_limit=4},{
  ["razi-bio-rare-metal-casting"]=true
})
local enough, enough_engine=setup({electromagnetic_ingredient_limit=5})
enough_engine.data_final_fixes()
check(enough.recipe["razi-electrobiological-components"],
  "Five-slot electromagnetic machine unexpectedly rejected a valid upgrade")

-- Supplier provenance must accept an item output and reject a fluid output
-- when both prototypes use the same name.
local provenance, provenance_engine=setup()
provenance.item["shared-cargo"]={}
provenance.fluid["shared-cargo"]={}
provenance.recipe["shared-cargo-supplier"]={
  enabled=true,ingredients={},results={{type="fluid",name="shared-cargo",amount=1}}
}
local provenance_rule={
  name="razi-frontier-castra-composite-rounds",
  source="kr-electronic-components",product="kr-electronic-components",
  planets={"planet-discovery-fulgora"},science={"solaris-tech-card"},
  category="electromagnetics",working_world="fulgora",
  additional={{type="item",name="shared-cargo",amount=1}},
  supplier_recipes={{recipe="shared-cargo-supplier",product="shared-cargo"}},
  require_supplier_provenance=true,batch=1,bonus=1,count=1,time=1
}
provenance_engine.register_additional({provenance_rule})
check(not provenance.recipe[provenance_rule.name],
  "A fluid supplier must not satisfy item supplier provenance")
provenance.recipe["shared-cargo-supplier"].results={
  {type="item",name="shared-cargo",amount=1}
}
provenance_engine.register_additional({provenance_rule})
check(provenance.recipe[provenance_rule.name],
  "An item supplier must satisfy item supplier provenance")

-- Off mode removes the exchanges but must not disturb native K2SO recipes.
local disabled_raw, disabled_module = setup()
rawset(_G, "settings", {startup={
  ["razi-planetary-interdependence"] = {value = "off"}
}})
disabled_module.data_final_fixes()
for _, name in ipairs(names) do
  check(not disabled_raw.recipe[name] and not disabled_raw.technology[name],
    "Off mode kept a K2SO exchange: " .. name)
end
check(disabled_raw.recipe["kr-casting-rare-metals"],
  "Off mode removed native K2SO manufacturing")
rawset(_G, "settings", nil)

-- Imports already used by a native recipe are merged rather than duplicated.
local merged_raw, merged_mod = setup()
local native = merged_raw.recipe["kr-casting-rare-metals"]
native.ingredients[#native.ingredients+1]={type="item",name="bioflux",amount=1}
merged_mod.data_final_fixes()
local duplicate_count=0
for _, ing in ipairs(merged_raw.recipe["razi-bio-rare-metal-casting"].ingredients) do
  if ing.name=="bioflux" then
    duplicate_count=duplicate_count+1
    check(ing.amount==6,"Native/import batch amounts failed to merge")
  end
end
check(duplicate_count==1,"Import duplicate was not eliminated")
-- The master Off mode overrides both independently enabled catalogs.
local off_raw, off_module = setup()
rawset(_G, "settings", {startup={
  ["razi-planetary-interdependence"]={value="off"}
}})
off_module.data_final_fixes()
for _, name in ipairs(names) do
  check(not off_raw.recipe[name] and not off_raw.technology[name],
    "Master Off still created an interplanetary exchange: "..name)
end
check(off_raw.recipe["kr-casting-rare-metals"],
  "Master Off must retain K2SO's original production")
rawset(_G, "settings", nil)

-- Fixture-only alternative names must be opted into the curated policy so
-- the production arithmetic can still be tested independently of the
-- shipping portfolio without enabling these names in a real modpack.
local portfolio=require("prototypes.industry.exchanges.industry_portfolio")
for _,name in ipairs({
  "razi-fixture-bulk-electronics","razi-fixture-default-energy",
  "razi-fixture-legacy-economy","razi-fixture-paced-economy",
  "razi-fixture-low-bonus-ceiling","razi-fixture-unsafe-bonus",
  "razi-fixture-ammo"
}) do
  portfolio.retained[name]=true
  portfolio.profiles[name]={kind="bulk"}
end

-- Native recipes with many outputs need proportional bonus math. A
-- fixed +1 on 16 components would be worse than the old four native runs.
local economic, economic_engine=setup()
economic["assembling-machine"].standard={crafting_categories={"crafting"}}
local rule={
  name="razi-fixture-bulk-electronics",source="kr-electronic-components",
  product="kr-electronic-components",category="crafting",
  working_world="fulgora",
  planets={"planet-discovery-fulgora","planet-discovery-gleba"},
  science={"solaris-tech-card","nyxaris-tech-card"},
  additional={{type="item",name="holmium-plate",amount=1}},
  batch=4,bonus=1,target_bonus_fraction=0.20,
  count=80,time=40,bonus_icon="holmium-plate",
  max_bonus_fraction=0.25,time_multiplier=1.12
}

economic_engine.register_k2so_balanced({rule})
local bulk=economic.recipe[rule.name]
check(bulk and product(bulk,"kr-electronic-components")==19,
  "Four native 4-item batches must gain three guarded bonus items")
check(math.abs(bulk.energy_required-8.96)<0.0001,
  "Four native 2s runs must retain the exact 12% time premium")
check(rule.bonus==1,
  "Scaled bonuses must not mutate shared author rules between registrations")
check(ingredient(bulk,"kr-silicon")==8
  and ingredient(bulk,"holmium-plate")==1,
  "Dynamic bonuses must not change native supply or imported material costs")
local excluded,ex_engine=setup()
excluded["assembling-machine"].standard={crafting_categories={"crafting"}}
local bad=clone(rule)
bad.name="razi-fixture-unsafe-bonus"
bad.target_bonus_fraction=0.40
ex_engine.register_k2so_balanced({bad})
check(not excluded.recipe[bad.name] and not excluded.technology[bad.name],
  "Unsafe >25% dynamic yield must be rejected")
local implicit,implicit_engine=setup()
implicit["assembling-machine"].standard={crafting_categories={"crafting"}}
implicit.recipe["kr-electronic-components"].energy_required=nil
local default_rule=clone(rule)
default_rule.name="razi-fixture-default-energy"
implicit_engine.register_k2so_balanced({default_rule})
check(implicit.recipe[default_rule.name]
  and math.abs(implicit.recipe[default_rule.name].energy_required-2.24)<0.0001,
  "Factorio's implicit 0.5s recipe time must not become a 1s source batch")
local legacy,legacy_engine=setup()
legacy["assembling-machine"].standard={crafting_categories={"crafting"}}
local legacy_rule=clone(rule)
legacy_rule.name="razi-fixture-legacy-economy"
legacy_rule.target_bonus_fraction=nil
legacy_rule.bonus=4
legacy_rule.time_multiplier=nil
legacy_engine.register_k2so_balanced({legacy_rule})
check(legacy.recipe[legacy_rule.name]
  and math.abs(legacy.recipe[legacy_rule.name].energy_required-9.2)<0.0001,
  "Default interplanetary batches should cost 15%, not 30%, extra time")

-- Fifth-pass integer rounding: preserve the 4% per-machine advantage.
local paced,paced_engine=setup()
paced["assembling-machine"].standard={crafting_categories={"crafting"}}
portfolio.profiles["razi-fixture-paced-economy"]={kind="accelerated"}
local paced_rule=clone(rule)
paced_rule.name="razi-fixture-paced-economy"
paced_rule.time_multiplier=1.15
paced_rule.min_throughput_ratio=1.04
paced_engine.register_k2so_balanced({paced_rule})
check(paced.recipe[paced_rule.name] and
	product(paced.recipe[paced_rule.name],"kr-electronic-components")==19,
	"Throughput validation must use the accelerated profile's effective time")
check(math.abs(paced.recipe[paced_rule.name].energy_required-8.48)<0.0001,
	"The accepted throughput check and generated recipe must share one multiplier")
check(paced_rule.bonus==1,"Bonus normalization mutated the input rule")
local constrained,constrained_engine=setup()
constrained["assembling-machine"].standard={crafting_categories={"crafting"}}
local capped=clone(paced_rule)
capped.name="razi-fixture-low-bonus-ceiling"
capped.max_bonus_fraction=0.20
constrained_engine.register_k2so_balanced({capped})
check(not constrained.recipe[capped.name],
  "Impossible throughput targets must respect the gross output ceiling")

-- Ammunition is an "ammo" prototype, not an "item": the exchange for
-- Castra's piercing magazines needs both its icon and its product found.
local ammo_raw,ammo_engine=setup()
ammo_raw["assembling-machine"].standard={crafting_categories={"crafting"}}
local ammo_rule={
  name="razi-fixture-ammo",source="piercing-rounds-magazine",
  product="piercing-rounds-magazine",category="crafting",
  working_world="vulcanus",
  planets={"planet-discovery-vulcanus","planet-discovery-gleba"},
  science={"solaris-tech-card","nyxaris-tech-card"},
  additional={{type="item",name="carbon-fiber",amount=1}},
  batch=4,bonus=1,count=80,time=40,bonus_icon="carbon-fiber",
  max_bonus_fraction=0.25,time_multiplier=1.15
}
ammo_raw.recipe["piercing-rounds-magazine"].icon=nil
ammo_raw.recipe["piercing-rounds-magazine"].icon_size=nil
ammo_engine.register_k2so_balanced({ammo_rule})
check(ammo_raw.recipe[ammo_rule.name]
  and product(ammo_raw.recipe[ammo_rule.name],"piercing-rounds-magazine")==5
  and #ammo_raw.recipe[ammo_rule.name].icons>=1,
  "A product that is an ammo prototype must be accepted and get its icon")

-- Deep must require heavier physical shipments, never a third research
-- card or extra item output. Native production must stay untouched.
-- Every import is exactly 1.5 times its Balanced amount per crafted product:
-- when that is not a whole number, the recipe is doubled first.
local balanced_raw,balanced_engine=setup()
balanced_engine.data_final_fixes()
rawset(_G,"settings",{startup={
  ["razi-planetary-interdependence"]={value="deep"}
}})
local deep_raw,deep_engine=setup()
deep_engine.data_final_fixes()
local function per_product(recipe,import_name,product_name)
  return ingredient(recipe,import_name)/product(recipe,product_name)
end
local deep_recipe=deep_raw.recipe["razi-bio-rare-metal-casting"]
local plain_recipe=balanced_raw.recipe["razi-bio-rare-metal-casting"]
check(deep_recipe and ingredient(deep_recipe,"bioflux")==3,
  "Deep trade must increase actual imported bioflux by 50%")
check(product(deep_recipe,"kr-rare-metals")==5
  and deep_recipe.energy_required==plain_recipe.energy_required
  and ingredient(deep_recipe,"kr-molten-rare-metals")==36,
  "A whole-number 1.5x import must not double the recipe")
-- 1 and 1 become 1.5: the whole recipe is doubled, imports end at 3 and 3.
local deep_fast=deep_raw.recipe["razi-electrobiological-components"]
local plain_fast=balanced_raw.recipe["razi-electrobiological-components"]
check(ingredient(deep_fast,"bioflux")==3 and ingredient(deep_fast,"holmium-plate")==3,
  "Deep imports must be doubled and then raised by 50%")
check(product(deep_fast,"kr-electronic-components")==38
  and ingredient(deep_fast,"kr-silicon")==16
  and ingredient(deep_fast,"kr-glass")==16
  and ingredient(deep_fast,"plastic-bar")==16,
  "The doubled Deep recipe must scale native inputs and products together")
check(math.abs(deep_fast.energy_required-2*plain_fast.energy_required)<0.0001,
  "The doubled Deep recipe must take twice as long")
for _,import in ipairs({"bioflux","holmium-plate"}) do
  check(math.abs(per_product(deep_fast,import,"kr-electronic-components")
    /per_product(plain_fast,import,"kr-electronic-components")-1.5)<1e-9,
    "Deep imports per product must be exactly 1.5x Balanced: "..import)
end
check(math.abs(product(deep_fast,"kr-electronic-components")
  /deep_fast.energy_required-product(plain_fast,"kr-electronic-components")
  /plain_fast.energy_required)<1e-9,
  "Deep must not change the output per second")
check(ingredient(deep_raw.recipe["kr-casting-rare-metals"],"kr-molten-rare-metals")==10,
  "Deep mode must never mutate the native factory")
for _,pack in ipairs(deep_raw.technology["razi-bio-rare-metal-casting"].unit.ingredients) do
  check(not pack[1]:find("tech%-card"),
    "Deep trade must not reintroduce old-system tech card costs")
end
-- Byproducts and their stats scale with the doubled recipe.
rawset(_G,"settings",{startup={
  ["razi-planetary-interdependence"]={value="deep"}
}})
local doubled_casting,doubled_engine=setup()
local fixture={
  name="razi-fixture-bulk-electronics",source="kr-casting-rare-metals",
  product="kr-rare-metals",category="metallurgy",working_world="vulcanus",
  planets={"planet-discovery-vulcanus","planet-discovery-gleba"},
  science={"solaris-tech-card","nyxaris-tech-card"},
  additional={{type="item",name="bioflux",amount=1}},
  batch=4,bonus=1,count=80,time=40,bonus_icon="bioflux",
  max_bonus_fraction=0.25,time_multiplier=1.15
}
doubled_engine.register_k2so_balanced({fixture})
local doubled=doubled_casting.recipe[fixture.name]
check(doubled and product(doubled,"kr-rare-metals")==10
  and product(doubled,"kr-dirty-water")==40
  and doubled.results[2].ignored_by_productivity==40
  and ingredient(doubled,"bioflux")==3,
  "A doubled recipe must scale byproducts and their productivity stats")
rawset(_G,"settings",nil)

-- Undeclared planet properties must inherit registered prototype
-- defaults. Fulgora may omit a property yet allow machinery that limits it.
local ambient,ambient_engine=setup()
ambient["surface-property"]={
  ["cerys-ambient-radiation"]={default_value=10}
}
ambient["assembling-machine"]["electromagnetic-plant"].surface_conditions={
  {property="cerys-ambient-radiation",min=0,max=20}
}
ambient_engine.data_final_fixes()
check(ambient.recipe["razi-electrobiological-components"]~=nil,
  "Absent Fulgora override must use the property default_value")
local hostile,hostile_engine=setup()
hostile["surface-property"]={
  ["cerys-ambient-radiation"]={default_value=100}
}
hostile["assembling-machine"]["electromagnetic-plant"].surface_conditions={
  {property="cerys-ambient-radiation",min=0,max=20}
}
hostile_engine.data_final_fixes()
check(not hostile.recipe["razi-electrobiological-components"],
  "Out-of-range property defaults must still reject incompatible machinery")
-- An earlier native source unlock must win over a late alphabetically-first
-- alternative, and any actual Vibrant gate must raise research unit costs.
local tier,tier_engine=setup()
tier.technology["aaa-later-electronics"]={
  name="aaa-later-electronics",enabled=true,hidden=false,
  effects={{type="unlock-recipe",recipe="kr-electronic-components"}},
  prerequisites={"vibrant-discovery"},
  icon="__base__/graphics/technology/automation.png",icon_size=256
}
tier.technology["planet-discovery-fulgora"].prerequisites={"vibrant-discovery"}
tier_engine.data_final_fixes()
local tier_tech=tier.technology["razi-electrobiological-components"]
check(tier_tech and tier_tech.unit.count>=950,
  "Post-Vibrant exchanges must not use early-Solaris research pricing")
local found_early,found_late=false,false
for _,prerequisite in ipairs(tier_tech.prerequisites or {}) do
  if prerequisite=="kr-electronic-components" then found_early=true end
  if prerequisite=="aaa-later-electronics" then found_late=true end
end
check(found_early and not found_late,
  "Duplicate unlockers must select earliest legitimate native research")

local f=assert(io.open("data-final-fixes.lua","r"))
local source=f:read("*a")
f:close()
local integration=assert(source:find(
  'require("prototypes.compatibility.Krastorio2-spaced-out.k2so_planet_integration").data_final_fixes()',1,true))
local production=assert(source:find(
  'require("prototypes.industry.exchanges.planet_production_exchanges").data_final_fixes()',1,true))
check(production>integration,
  "K2SO material reconciliation must precede production exchanges")

-- Exchange passes share their technology support module, but edits to the
-- native graph between passes must rebuild its cached unlocker and ancestor indexes.
local cache_raw,cache_engine=setup()
cache_raw["assembling-machine"].standard={crafting_categories={"crafting"}}
local first_cache_name="razi-fixture-cache-before"
local second_cache_name="razi-fixture-cache-after"
for _,name in ipairs({first_cache_name,second_cache_name}) do
  portfolio.retained[name]=true
  portfolio.profiles[name]={kind="bulk"}
end
local first_cache_rule=clone(rule)
first_cache_rule.name=first_cache_name
first_cache_rule.not_after=nil
local second_cache_rule=clone(rule)
second_cache_rule.name=second_cache_name
second_cache_rule.not_after=nil
local earlier_unlocker=cache_raw.technology.foundry
earlier_unlocker.prerequisites={"beetlejuice-discovery"}
earlier_unlocker.effects[#earlier_unlocker.effects+1]={
  type="unlock-recipe",recipe="kr-electronic-components"
}
cache_engine.register_additional({first_cache_rule})
local first_cache_prerequisites=
  cache_raw.technology[first_cache_name].prerequisites
local uses_original=false
for _,name in ipairs(first_cache_prerequisites) do
  if name=="kr-electronic-components" then uses_original=true end
end
check(uses_original,
  "First exchange must use the original native recipe unlocker")
local replacement_unlocker={
  name="razi-fixture-cache-replacement-unlocker",
  prerequisites={"beetlejuice-discovery"},
  effects={},
  icon="__base__/graphics/technology/automation.png",icon_size=256
}
cache_raw.technology[replacement_unlocker.name]=replacement_unlocker
cache_raw.technology["kr-electronic-components"].effects={}
replacement_unlocker.effects={{
  type="unlock-recipe",recipe="kr-electronic-components"
}}
replacement_unlocker.prerequisites={"planet-discovery-fulgora"}
earlier_unlocker.prerequisites={
  "beetlejuice-discovery","planet-discovery-fulgora"
}
cache_engine.register_additional({second_cache_rule})
local second_cache_prerequisites=
  cache_raw.technology[second_cache_name].prerequisites
local uses_replacement=false
for _,name in ipairs(second_cache_prerequisites) do
  if name==replacement_unlocker.name then uses_replacement=true end
end
check(uses_replacement,
  "A later exchange pass must use the recipe's new native unlocker")
print("Cross-planet K2SO industrial exchange, safety and progression passed")
