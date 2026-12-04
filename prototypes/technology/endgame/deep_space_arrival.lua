-- The transceiver is the gateway INTO Deep Space, not victory.
-- The final challenge belongs to the post-edge campaign.
local M={}
local TechnologyGraph=require("__razi_lib__/lib/technology_graph")
local function note(message)
 if log then log("razi-protocol: transceiver: "..message) end
end
local chain={
 {"razi-singularity-theory",900,1},
 {"razi-singularity-test-fire",1400,2},
 {"razi-stable-intergalactic-singularity",2100,3}
}
local cards={"calidus-tech-card","solaris-tech-card","nyxaris-tech-card",
 "vibrant-tech-card","vespera-tech-card","beetlejuice-tech-card",
 "umbra-tech-card"}
local function tech(name) return (data.raw.technology or {})[name] end
local function reachable(start,wanted,visited)
 if start==wanted then return true end
 local node=tech(start)
 if not node then return false end
 visited=visited or {}
 if visited[start] then return false end
 visited[start]=true
 for _,parent in ipairs(node.prerequisites or {}) do
  if reachable(parent,wanted,visited) then return true end
 end
 return false
end
local function pre_edge_science(multi)
 local packs={}
 for _,name in ipairs(cards) do
  if (data.raw.tool or {})[name] then
   packs[#packs+1]={name,(name=="beetlejuice-tech-card"
    or name=="umbra-tech-card") and multi or 1}
  end
 end
 return packs
end
local function ingredient_item(ingredient)
 if not ingredient then return nil end
 local kind=ingredient.type
 local name=ingredient.name
 if not kind and (ingredient[1]=="item" or ingredient[1]=="fluid") then
  kind=ingredient[1]
  name=name or ingredient[2]
 else
  name=name or ingredient[1]
 end
 if kind and kind~="item" then return nil end
 return type(name)=="string" and name or nil
end
local function result_item(result)
 if not result then return nil end
 local kind=result.type
 local name=result.name
 if not kind and (result[1]=="item" or result[1]=="fluid") then
  kind=result[1]
  name=name or result[2]
 else
  name=name or result[1]
 end
 if kind and kind~="item" then return nil end
 return type(name)=="string" and name or nil
end
local function recipe_produces(recipe,item)
 local function variant_produces(variant)
  if not variant then return false end
  if variant.result==item then return true end
  for _,result in ipairs(variant.results or {}) do
   if result_item(result)==item then return true end
  end
  return false
 end
 return recipe and (variant_produces(recipe)
  or variant_produces(recipe.normal)
  or variant_produces(recipe.expensive)) or false
end
-- Recycling gives back parts of what was built (Cerys' nuclear scrap recycling returns promethium chunks): it is no
-- way to make a part before the edge.
local function is_recycling(recipe)
 if recipe.category=="recycling" then return true end
 for _,category in ipairs(recipe.categories or {}) do
  if category=="recycling" then return true end
 end
 return false
end
-- A recipe that takes the part to make it (Foliax arcane infusion raises the quality of the same item, foliax
-- prototypes/upcycling.lua:36-50, and is enabled from the start) cannot make the first part.
local function consumes(recipe,item)
 for _,variant in ipairs({recipe,recipe.normal or {},recipe.expensive or {}}) do
  for _,ingredient in ipairs(variant.ingredients or {}) do
   if ingredient_item(ingredient)==item then return true end
  end
 end
 return false
end
local function part_recipes(recipes,item)
 local names={}
 if recipe_produces(recipes[item],item) and not consumes(recipes[item],item) then names[#names+1]=item end
 local alternatives={}
 for name,recipe in pairs(recipes) do
  if name~=item and not is_recycling(recipe) and not consumes(recipe,item) and recipe_produces(recipe,item) then
   alternatives[#alternatives+1]=name
  end
 end
 table.sort(alternatives)
 for _,name in ipairs(alternatives) do names[#names+1]=name end
 return names
end
local function add_transceiver_part_prerequisites(signal_name,edge_name)
 local recipes=data.raw.recipe or {}
 local technologies=data.raw.technology or {}
 -- K2SO's component list is in Krastorio2-spaced-out/prototypes/recipes/buildings.lua:63.
 local recipe=recipes["kr-intergalactic-transceiver"]
 if not recipe then return end
 local unlocks=TechnologyGraph.unlock_index(technologies)
 local parts={}
 for _,ingredient in ipairs(recipe.ingredients or {}) do
  local name=ingredient_item(ingredient)
  if name then parts[name]=true end
 end
 local items={}
 for name in pairs(parts) do items[#items+1]=name end
 table.sort(items)
 for _,item in ipairs(items) do
  local sources=part_recipes(recipes,item)
  local linked=false
  -- A part that the signal can already make through any of its recipes needs no new link.
  for _,recipe_name in ipairs(sources) do
   if recipes[recipe_name].enabled~=false then linked=true break end
   for _,prerequisite in ipairs(unlocks[recipe_name] or {}) do
    if TechnologyGraph.reaches(technologies,signal_name,prerequisite) then linked=true break end
   end
   if linked then break end
  end
  for _,recipe_name in ipairs(sources) do
   if linked then break end
   for _,prerequisite in ipairs(unlocks[recipe_name] or {}) do
    local parent=technologies[prerequisite]
    if parent and parent.hidden~=true and parent.enabled~=false then
     if TechnologyGraph.reaches(technologies,prerequisite,edge_name) then
      note("skipped "..prerequisite.." for "..item..": it depends on the system edge")
     elseif TechnologyGraph.reaches(technologies,prerequisite,signal_name) then
      note("skipped "..prerequisite.." for "..item..": it would create a cycle")
     elseif TechnologyGraph.add_prerequisite(technologies,signal_name,prerequisite) then
      note(signal_name.." requires "..prerequisite.." to build "..item)
      linked=true
      break
     end
    end
   end
  end
 end
end
function M.data_final_fixes()
 local edge=tech("stellar-discovery-solar-system-edge")
 local signal=tech("razi-intergalactic-transceiver-signal")
 local stable=tech("razi-stable-intergalactic-singularity")
 if not (edge and signal and stable
  and tech("razi-outer-frontier-mastery")) then return end
 -- The old final research used Promethium and singularity science that
 -- may come from beyond the edge. Use all SEVEN pre-edge system cards,
 -- retaining outer card multipliers and the real K2SO transceiver build.
 -- Never alter the source transceiver entity or recipe.
 for _,entry in ipairs(chain) do
  local node=tech(entry[1])
  if node then
   node.research_trigger=nil
   node.unit={count=entry[2],time=60,
    ingredients=pre_edge_science(entry[3])}
  end
 end
 local theory=tech("razi-singularity-theory")
 if theory then
  local filtered={}
  for _,parent in ipairs(theory.prerequisites or {}) do
   -- The original K2SO transceiver research is an endgame research
   -- whose unlock recipe Razi already moved to Stable Singularity.
   -- Keeping it as a prerequisite can deadlock the earlier gate.
   if parent~="kr-intergalactic-transceiver"
     and not reachable(parent,"stellar-discovery-solar-system-edge") then
    filtered[#filtered+1]=parent
   end
  end
  local owns=false
  for _,parent in ipairs(filtered) do
   if parent=="razi-outer-frontier-mastery" then owns=true end
  end
  if not owns then
   filtered[#filtered+1]="razi-outer-frontier-mastery"
  end
  theory.prerequisites=filtered
 end
 -- Check the complete, modified chain before creating the one-way edge.
 -- If another mod moves it behind the edge, preserving the old entry
 -- requirement is preferable to a technology cycle.
 if reachable("razi-intergalactic-transceiver-signal",
    "stellar-discovery-solar-system-edge") then
  if log then log("Razi: transceiver cannot gate Deep Space; source research already depends on the edge") end
  return
 end
 add_transceiver_part_prerequisites(
  "razi-intergalactic-transceiver-signal","stellar-discovery-solar-system-edge")
 edge.prerequisites=edge.prerequisites or {}
 local found=false
 for _,name in ipairs(edge.prerequisites) do
  if name=="razi-intergalactic-transceiver-signal" then
   found=true break
  end
 end
 if not found then
  edge.prerequisites[#edge.prerequisites+1]=
   "razi-intergalactic-transceiver-signal"
  note("stellar-discovery-solar-system-edge requires razi-intergalactic-transceiver-signal")
 end
end
return M
