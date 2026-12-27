---@diagnostic disable: unnecessary-assert, param-type-mismatch, need-check-nil, inject-field, missing-fields, assign-type-mismatch, redundant-parameter
-- The Convergence page at the last shipment: every gate is met except the
-- Dyson receiver, so the hint names the receiver. The page never mentions an
-- Array Core or final subassemblies, which the finale does not use.
package.path="./?.lua;./?/init.lua;"..package.path
local function check(ok,message) if not ok then error(message,2) end end

local story=require("lib.story")
local W=require("tests.lua.journal_window")
local defs=require("prototypes.technology.endgame.convergence")
local convergence=require("scripts.convergence.convergence")
local ctx=W.setup()
local force,player=ctx.force,ctx.player
story.configure(false)

local function tech() return {researched=true,enabled=true,prerequisites={},
  localised_name={"technology-name.x"},prototype={hidden=false,effects={}}} end
force.technologies[defs.commission]=tech()
force.technologies[defs.authorization]=tech()
force.technologies[defs.ignition]=tech()
force.technologies["razi-convergence-witness-network"]=tech()

-- Four shipments delivered; the fifth is current.
local delivered={}
for index=1,4 do delivered[convergence.stages[index].id]=convergence.stages[index].count end
storage.razi_convergence={[1]={delivered=delivered,victory=false}}
-- All nine Nexus bosses are defeated.
local defeated={}
for _,id in ipairs(require("scripts.compatibility.nexus-bosses.trials").order) do defeated[id]=true end
rawset(_G,"remote",{interfaces={["nexus-bosses"]={get_state=true}},
  call=function() return {defeated={[force.name]=defeated}} end})
-- A powered radar in each of the seven star systems.
local radar_surface=function(world)
  return {valid=true,planet={name=world},
    count_entities_filtered=function(filter)
      check(filter.type=="radar" and filter.force==force and filter.limit==1,
        "The Convergence page should count radars by type")
      return 1
    end,
    find_entities_filtered=function(filter)
      check(filter.type=="radar" and filter.force==force and filter.limit==nil,
        "The Convergence page should search radars by type")
      return {{valid=true,energy=1}}
    end}
end
game.surfaces={}
for _,world in ipairs({"nauvis","vulcanus","gleba","fulgora","muria","cubium",
  "tenebris"}) do game.surfaces[#game.surfaces+1]=radar_surface(world) end
-- Every Deep Space destination visited.
prototypes.space_location={
  ["solar-system-edge"]={localised_name="Edge"},nexus={localised_name="Nexus"}}
prototypes.space_connection={edge_nexus={from="solar-system-edge",to="nexus"}}
storage.razi_deep_space_visits={[1]={["solar-system-edge"]={by="Tester"},
  nexus={by="Tester"}}}
-- A Dyson receiver prototype exists, but none is placed yet.
prototypes.item["ds-energy-loader-mk1"]={place_result={name="test-receiver"}}
prototypes.entity={["test-receiver"]={}}
local receivers=0
force.get_entity_count=function(name)
  if name=="radar" then return 7 end
  if name=="test-receiver" then return receivers end
  return 0
end
force.recipes={[convergence.stages[5].item]={enabled=true}}
player.character={valid=true,surface={platform={valid=true,force=force,
  space_location={name="solar-system-edge"}}}}

local function convergence_page()
  local p=ctx.journal.preferences(1)
  p.view="projects";p.project="convergence"
  ctx.journal.draw(player)
  return W.flat(ctx.shown())
end
local FORBIDDEN={"razi-ops.convergence-core-ready","razi-ops.convergence-core-missing",
  "razi-ops.convergence-next-action-core","razi-ops.convergence-component-heading",
  "journal-ui.project-next-convergence-core"}
local function check_clean(keys,label)
  for _,key in ipairs(FORBIDDEN) do
    check(not keys[key],label..": removed text is shown: "..key)
  end
end

local keys=convergence_page()
check(keys["razi-ops.convergence-next-action-receiver"],
  "Without a receiver the page must name the receiver")
check(keys["journal-ui.project-next-convergence-receiver"],
  "Without a receiver the project step must name the receiver")
check_clean(keys,"no receiver")

receivers=1
keys=convergence_page()
check(not keys["razi-ops.convergence-next-action-receiver"],
  "A placed receiver must clear the receiver hint")
check(keys["razi-ops.convergence-next-action-freight"],
  "With every gate met the page asks for the final cargo")
check(keys["journal-ui.project-next-convergence-deliver"],
  "With every gate met the project step is the final delivery")
check_clean(keys,"receiver placed")

-- The submit button of the current shipment is grey only while its research or
-- the receiver is missing. The click checks the cargo and the place, because
-- the open page is not redrawn when the hub fills up or the platform arrives.
local function submit_buttons()
  local enabled={}
  local function visit(parent)
    for _,child in ipairs(parent.children) do
      local tags=child.tags
      if tags and tags.razi_ops_action=="convergence-deliver" then
        enabled[#enabled+1]=(child.enabled and "+" or "-")..tags.value
      end
      visit(child)
    end
  end
  convergence_page()
  visit(ctx.root)
  return table.concat(enabled," ")
end
local function check_buttons(expected,label)
  local shown=submit_buttons()
  check(shown==expected,label..": expected "..expected..", got "..shown)
end
local LAST="-stellar -industry -deep-space -resonance +ignition"
local NONE="-stellar -industry -deep-space -resonance -ignition"
check_buttons(LAST,"every gate is met, no cargo aboard")
local platform=player.character.surface.platform
platform.space_location=nil
check_buttons(LAST,"every gate is met, between two stops")
platform.space_location={name="solar-system-edge"}
receivers=0
check_buttons(NONE,"no receiver")
receivers=1
force.technologies[defs.ignition].researched=false
check_buttons(NONE,"no Ignition research")
force.technologies[defs.ignition].researched=true
for index,expected in ipairs({"+stellar -industry -deep-space -resonance -ignition",
  "-stellar +industry -deep-space -resonance -ignition",
  "-stellar -industry +deep-space -resonance -ignition"}) do
  local done={}
  for i=1,index-1 do done[convergence.stages[i].id]=convergence.stages[i].count end
  storage.razi_convergence[1].delivered=done
  check_buttons(expected,"shipment "..index.." is current")
end
force.technologies[defs.authorization].researched=false
check_buttons(NONE,"no Synchronization research")
force.technologies[defs.authorization].researched=true
storage.razi_convergence[1].delivered={}
force.technologies[defs.commission].researched=false
check_buttons(NONE,"no Commission research")
force.technologies[defs.commission].researched=true

-- Only the cargo aboard is counted: the hub of a passenger, the pockets on the
-- deck, nothing on a planet.
local function stock(count)
  local stacks={}
  for _,rule in ipairs(convergence.stages) do
    stacks[#stacks+1]={name=rule.item,quality="normal",count=count-1}
    stacks[#stacks+1]={name=rule.item,quality="rare",count=1}
  end
  return {valid=true,get_contents=function() return stacks end}
end
local function counts()
  local found={}
  local function visit(parent)
    for _,child in ipairs(parent.children) do
      local caption=child.caption
      if type(caption)=="table" and caption[1]=="razi-ops.convergence-carried" then
        found[#found+1]=caption[2]
      end
      visit(child)
    end
  end
  local shown=convergence_page()
  visit(ctx.root)
  check((#found>0)==(shown["razi-ops.convergence-part-carried"]==true),
    "The counts of the parts and of the main item must appear together")
  return table.concat(found," ")
end
player.get_main_inventory=function()
  return stock(7)
end
check(counts()=="7 7 7 7 7","On the deck the page must count the own inventory")
local deck=player.character.surface
player.character.surface={planet={name="nauvis"}}
check(counts()=="","On a planet the page must not count the own inventory")
defines.inventory={hub_main=1}
player.controller_type=defines.controllers.remote
player.hub={valid=true,surface=deck,get_inventory=function(id)
  return id==defines.inventory.hub_main
    and stock(12) or nil
end}
check(counts()=="12 12 12 12 12","A passenger must see the cargo of the hub")
player.hub.surface.platform.force={index=99}
check(counts()=="","The finale must hide freight from another force's platform")
player.hub.surface.platform.force=force

-- Part of the main item is in, the other supplies are not.
local first=convergence.stages[1]
storage.razi_convergence[1].delivered={}
storage.razi_convergence[1].materials={[first.id]={[first.item]=5}}
local function progress()
  local found={}
  local bars={}
  local function visit(parent)
    for _,child in ipairs(parent.children) do
      local caption=child.caption
      if type(caption)=="table" and caption[1]=="razi-ops.convergence-stage-progress" then
        found[#found+1]=caption[2]
      end
      if child.type=="progressbar" and child.style.height==7 then bars[#bars+1]=child.value end
      visit(child)
    end
  end
  convergence_page()
  visit(ctx.root)
  return table.concat(found," "),bars
end
local _,bars=progress()
check(#bars==5 and bars[1]==5/first.count and bars[2]==0,"The tile above must show the same part, got "..tostring(bars[1]))
check(progress()=="5 0 0 0 0","The card must show the accepted part of the main item: "..progress())
print("Convergence finale page: receiver hint, no Array Core, no subassemblies, submit buttons, cargo aboard")
