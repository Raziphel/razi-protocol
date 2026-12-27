---@diagnostic disable: missing-fields, need-check-nil, assign-type-mismatch
package.path="./?.lua;./?/init.lua;"..package.path
local function check(ok,msg) if not ok then error(msg,2) end end
local mods=require("prototypes.technology.endgame.convergence")
local m=require("scripts.convergence.convergence")
rawset(_G,"storage",{})
rawset(_G,"prototypes",{quality={normal={level=0},rare={level=2}},item={
 ["ds-energy-loader-mk1"]={place_result={name="test-dyson-receiver"}}
},entity={["test-dyson-receiver"]={}},
space_location={
 ["solar-system-edge"]={localised_name="Solar System Edge"},
 ["nexus"]={localised_name="Nexus"},
 ["shattered-planet"]={localised_name="Shattered Planet"},
 ["oort-cloud"]={localised_name="Oort Cloud"},
 ["sol"]={localised_name="Sol"}
},space_connection={
 edge_nexus={from="solar-system-edge",to="nexus"},
 edge_shattered={from="solar-system-edge",to="shattered-planet"},
 nexus_oort={from="nexus",to="oort-cloud"},
 oort_sol={from="oort-cloud",to="sol"}
}})
local done=0
rawset(_G,"defines",{controllers={remote=9},inventory={hub_main=1}})
rawset(_G,"game",{
 tick=42,finished=false,finished_but_continuing=false,
 forces={},surfaces={},
 set_win_ending_info=function(data) check(data.title~=nil,"victory title") end,
 set_game_state=function(data) check(data.player_won and data.can_continue,
   "real Factorio victory state missing") done=done+1 end,
 print=function() end
})
local function fixture(index)
 local force={index=index,name="Test Force "..index,
  receiver_count=0,transmissions={},technologies={
  ["razi-convergence-witness-network"]={researched=false},
  [mods.commission]={researched=true},
  [mods.authorization]={researched=true},
  [mods.ignition]={researched=false}
 }}
 function force.get_entity_count(name)
  if name=="test-dyson-receiver" then return force.receiver_count end
  if name=="radar" then
   return #(game.surfaces or {})
  end
  return 0
 end
 function force.print(message)
  force.transmissions[#force.transmissions+1]=message
 end
 game.forces[index]=force
 local inventory={valid=true,items={}}
 function inventory.get_item_count(name)
  return inventory.items[name] or 0
 end
 inventory.rare={}
 function inventory.get_contents()
  local stacks={}
  for quality,items in pairs{rare=inventory.rare,normal=inventory.items} do
   for name,count in pairs(items) do
    if count>0 then stacks[#stacks+1]={name=name,count=count,quality=quality} end
   end
  end
  return stacks
 end
 -- As in the game, a filter without a quality means normal quality.
 function inventory.remove(spec)
  local items=spec.quality=="rare" and inventory.rare or inventory.items
  local current=items[spec.name] or 0
  local removed=math.min(current,spec.count)
  items[spec.name]=current-removed
  return removed
 end
 local character={valid=true,surface={
  platform={valid=true,force=force,hub={valid=true},
   completed_trips=2,space_location={name="solar-system-edge"}},
  find_entities_filtered=function() return {} end}}
 local player={force=force,character=character,name="Engineer",
  valid=true,controller_type=1,
  get_main_inventory=function() return inventory end}
 return force,player,inventory
end
-- What the game reports for a player who travels in the hub: remote controller,
-- no main inventory, the hub entity.
local function board(player,inventory)
 local platform=player.character.surface.platform
 player.controller_type=defines.controllers.remote
 player.get_main_inventory=function() return nil end
 player.hub={valid=true,surface={platform=platform},
  get_inventory=function(id) return id==defines.inventory.hub_main and inventory or nil end}
 player.character=nil
 return platform
end
local function stock_supplies(inventory,rule)
 for _,part in ipairs(rule.supplies or {}) do
  inventory.items[part[1]]=part[2]
 end
end
local force,player,inventory=fixture(1)
player.character.surface.platform.space_location.name="razi-deep-space-edge"
check(m.location(player)==nil,
 "A location key without a real prototype cannot accept Convergence cargo")
player.character.surface.platform.space_location.name="solar-system-edge"
-- An absent or incompatible receiver prototype must not create
-- an unfinishable endgame in a reduced modpack.
local source_registry=prototypes
rawset(_G,"prototypes",{item={},entity={}})
local allowed,unknown_count=m.dyson_readiness(force)
check(allowed and unknown_count==nil,
 "Missing source receiver should gracefully use research-only fallback")
rawset(_G,"prototypes",source_registry)
check(not m.completed(force,"victory"),"Fresh world prewon")
check(m.current(force)==1,"Start at first delivery")
check(m.blackbox(force)==0,"Do not reveal the Board's hidden order before real shipments")
inventory.items[m.stages[1].item]=3
local message,used=m.deliver(player,"stellar")
check(message=="convergence-delivered" and used==3,
 "Cargo must be removed and partially credited")
check(m.record(force).delivered.stellar==nil
 and m.record(force).materials.stellar[m.stages[1].item]==3
 and inventory.items[m.stages[1].item]==0,
 "Partial freight must credit only the items actually carried")
check(math.abs(m.assembly_fraction(force)-3/24/7/5)<.00001,
 "A real partial shipment must advance the visible array proportionally")
message,used=m.deliver(player,"industry")
check(message=="convergence-wrong-stage" and used==0,
 "Later stages cannot be donated early")
inventory.items[m.stages[1].item]=m.stages[1].count-3
stock_supplies(inventory,m.stages[1])
m.deliver(player,"stellar")
check(m.completed(force,"stellar"),"Stellar stage completes")
check(m.current(force)==2,"Industrial phase next")
inventory.items[m.stages[2].item]=m.stages[2].count
stock_supplies(inventory,m.stages[2])
m.deliver(player,"industry")
check(m.current(force)==3,"Deep phase next")
force.technologies[mods.authorization].researched=false
inventory.items[m.stages[3].item]=m.stages[3].count
stock_supplies(inventory,m.stages[3])
message=m.deliver(player,"deep-space")
check(message=="convergence-need-synchronization",
 "No victory before deep-space authorization")
force.technologies[mods.authorization].researched=true
player.character.surface.platform.space_location.name="nauvis"
message=m.deliver(player,"deep-space")
check(message=="convergence-need-platform",
 "Deliveries must happen in REAL deep space, not at home")
player.character.surface.platform.space_location.name="solar-system-edge"
player.controller_type=9
message=m.deliver(player,"deep-space")
check(message=="convergence-need-platform",
 "Remote View must never submit from the physical platform")
player.controller_type=1
m.deliver(player,"deep-space")
check(m.current(force)==4 and done==0,
 "Deep Space should lead to Pulsar Resonance, not an early win")
check(m.blackbox(force)==1,
 "Completed Deep-Space freight must reveal the signed BLACKOUT-SEVEN order")
inventory.items[m.stages[4].item]=m.stages[4].count
stock_supplies(inventory,m.stages[4])
message,used=m.deliver(player,"resonance")
check(message=="convergence-delivered" and used>0
 and m.current(force)==5 and done==0,
 "Pulsar Resonance should lead to final ignition")
check(m.blackbox(force)==2,
 "Completed resonance cargo must expose the executive reclamation trap")
inventory.items[m.stages[5].item]=m.stages[5].count
stock_supplies(inventory,m.stages[5])
message=m.deliver(player,"ignition")
check(message=="convergence-need-ignition" and done==0,
 "Final accord cannot skip Ignition research")
force.technologies[mods.ignition].researched=true
message,used=m.deliver(player,"ignition")
check(message=="convergence-need-witness-research" and used==0,
 "Final accord needs the separately researched Independent Witness Accord")
force.technologies["razi-convergence-witness-network"].researched=true
local boss_defeats={}
rawset(_G,"remote",{
 interfaces={["nexus-bosses"]={get_state=true}},
 call=function(interface,method)
  check(interface=="nexus-bosses" and method=="get_state",
    "Razi must only read source boss victories")
  return {defeated={[force.name]=boss_defeats}}
 end
})
message,used=m.deliver(player,"ignition")
check(message=="convergence-need-nexus-trials" and used==0,
 "Nexus Silence research or warp keys cannot substitute for nine boss victories")
local boss_bridge=require("scripts.compatibility.nexus-bosses.trials")
for _,boss in ipairs(boss_bridge.order) do boss_defeats[boss]=true end
check(boss_bridge.snapshot(force).count==9,
 "All nine authentic source boss defeat flags satisfy the victory requirement")
message,used=m.deliver(player,"ignition")
check(message=="convergence-need-witnesses" and used==0,
 "Seven true, powered systems must physically countersign the Accord")
local worlds={
 {"nauvis","calidus"},{"vulcanus","solaris"},{"gleba","nyxaris"},
 {"fulgora","vibrant"},{"aquilo","vespera"},{"cubium","beetlejuice"},
 {"tenebris","umbra"}
}
for _,world in ipairs(worlds) do
 game.surfaces[#game.surfaces+1]={
  planet={name=world[1]},
  count_entities_filtered=function(spec)
   check(spec.type=="radar" and spec.force==force and spec.limit==1,
    "Witness census should count radar prototypes by type")
   return 1
  end,
  find_entities_filtered=function(spec)
   if spec.type=="radar" and spec.force==force and spec.limit==nil then
    return {{valid=true,energy=1500000}}
   end
   return {}
  end}
end
local original_tick=game.tick
game.tick=642 -- Expire the empty-world snapshot from the earlier gate check.
check(select(1,m.witness_status(force))==7,
 "Seven independent real planet systems must supply live anchors")
game.tick=original_tick
message,used=m.deliver(player,"ignition")
check(message=="convergence-need-deep-expedition" and used==0,
 "The final Mandate cannot be submitted without in-person travel to every reachable deep-space stop")
local expedition=require("scripts.convergence.deep_space_expedition")
local _,required,stops,chart_ready=expedition.status(force)
check(chart_ready and required==3,
 "Connected mandatory destinations exclude optional Oort and Sol routes")
for _,stop in ipairs(stops) do
 player.character.surface.platform.space_location.name=stop.id
 check(expedition.observe(player),
   "A real crew member physically arriving must register each required stop")
end
player.character.surface.platform.space_location.name="solar-system-edge"
check(select(1,expedition.status(force))==required,
	"All required physical expedition arrivals must persist")
message,used=m.deliver(player,"ignition")
check(message=="convergence-need-receiver" and used==0
 and inventory.items[m.stages[5].item]==m.stages[5].count,
 "Missing native Dyson receivers cannot consume final cargo")
force.receiver_count=1
message,used=m.deliver(player,"ignition")
check(message=="convergence-transmission-started" and used>0
 and not m.completed(force,"victory") and done==0,
 "Final physical accord must begin a saved transmission, not instant victory")
local before=inventory.items[m.stages[5].item]
message=m.deliver(player,"ignition")
check(message=="convergence-wrong-stage" and done==0
 and inventory.items[m.stages[5].item]==before,
 "Double click during transmission cannot consume extra freight")
check(m.record(force).transmission.beat==1,"First beat must be recorded")
storage.razi_convergence_pending=nil
m.restore_pending()
check(storage.razi_convergence_pending[1],
 "A reload must rediscover the active transmission")
game.tick=1842
m.advance(game.tick)
check(m.record(force).transmission.beat==2 and done==0,
 "Dyson sequence should advance after thirty seconds")
game.tick=3642
m.advance(game.tick)
game.tick=5442
m.advance(game.tick)
check(m.record(force).transmission.beat==4 and #force.transmissions==4
 and done==0,"All four announcements must precede victory")
game.tick=7242
m.advance(game.tick)
check(m.completed(force,"victory") and done==1
 and not storage.razi_convergence_pending[1]
 and m.record(force).completed_site=="solar-system-edge",
 "Native victory must fire once and archive the original transmission site")
check(m.blackbox(force)==3,"The final refusal is revealed only after real victory")
m.advance(game.tick+60)
check(done==1,"Completed transmissions must not replay the win")
local new_force,new_player,other=fixture(2)
check(not m.completed(new_force,"victory"),
 "Different forces must not inherit victory")
other.items[m.stages[1].item]=m.stages[1].count
stock_supplies(other,m.stages[1])
m.deliver(new_player,"stellar")
m.forces_merged({source_index=2,destination_index=1})
check(not storage.razi_convergence[2] and
 m.completed(force,"stellar"),"Merging forces retains real progress")
local legacy_force=fixture(3)
storage.razi_convergence[3]={
 delivered={stellar=8,industry=10,["deep-space"]=6},victory=true,
 victory_tick=10,completed_by="Legacy Engineer"
}
check(m.current(legacy_force)==#m.stages+1
 and m.completed(legacy_force,"resonance")
 and m.completed(legacy_force,"ignition"),
 "2.1.57 winner must remain fully credited after adding two phases")
local progress,total,won=m.progress(legacy_force)
check(won and progress==5 and total==5 and done==1
 and m.assembly_fraction(legacy_force)==1,
 "Loading an old victory must preserve a fully assembled array")
-- Two simultaneous force transmissions merged during the finale must
-- retain the earlier accepted accord, archive its origin, and win once.
local donor=fixture(5) -- luacheck: ignore 211
local recipient=fixture(6)
storage.razi_convergence[5]={
 delivered={stellar=24,industry=30,["deep-space"]=18,
  resonance=12,ignition=1},victory=false,
 transmission={started=1000,beat=1,
  operator="Earlier Engineer",site="nexus"}
}
storage.razi_convergence[6]={
 delivered={stellar=24,industry=30,["deep-space"]=18,
  resonance=12,ignition=1},victory=false,
 transmission={started=1050,beat=1,
  operator="Later Engineer",site="shattered-planet"}
}
storage.razi_convergence_pending[5]=true
storage.razi_convergence_pending[6]=true
m.forces_merged({source_index=5,destination_index=6})
check(storage.razi_convergence[5]==nil
 and storage.razi_convergence[6].transmission.started==1000
 and storage.razi_convergence_pending[5]==nil
 and storage.razi_convergence_pending[6],
 "Merged forces must preserve exactly one earliest transmission")
game.tick=8200
m.advance(game.tick)
check(m.completed(recipient,"victory") and done==2
 and m.record(recipient).completed_by=="Earlier Engineer"
 and m.record(recipient).completed_site=="nexus"
 and not storage.razi_convergence_pending[6],
 "Merged force must win once with the actual earlier contributor")
m.advance(game.tick+60)
check(done==2,"Merged transmission must not replay another victory")
print("Convergence: partial freight, receiver gates, restored signals, force merges and legacy wins passed")

-- A passenger of the hub delivers from the hub.
do
 local crew,passenger,hub=fixture(31)
 local first=m.stages[1]
 check(select(1,m.deliver(passenger,first.id))=="convergence-no-cargo-carried",
  "On the deck the answer must name the player's own inventory")
 local platform=board(passenger,hub)
 check(m.location(passenger)=="solar-system-edge","A hub passenger must count as aboard")
 local answer,count=m.deliver(passenger,first.id)
 check(answer=="convergence-no-cargo" and count==0,
  "In the hub the answer must name the hub")
 hub.items[first.item]=1
 answer,count=m.deliver(passenger,first.id)
 check(answer=="convergence-delivered" and count==1 and not m.completed(crew,first.id),
  "A single item must be accepted as a part of the shipment")
 hub.items[first.item]=first.count-1+5
 stock_supplies(hub,first)
 local text=m.deliver(passenger,first.id)
 check(text=="convergence-delivered" and m.completed(crew,first.id),
  "A hub passenger must be able to deliver a shipment")
 check(hub.items[first.item]==5,"No more than required may leave the hub")
 passenger.hub.get_inventory=function() return nil end
 answer,count=m.deliver(passenger,m.stages[2].id)
 check(answer=="convergence-no-cargo" and count==0,"A hub without an inventory has no cargo")
 platform.space_location=nil
 check(m.location(passenger)==nil,"A platform in transit is not a stop")
 platform.space_location={name="solar-system-edge"}
 platform.force={index=99}
 check(m.location(passenger)==nil,"A platform of another force must not accept cargo")
end
print("Convergence: hub passenger passed")

-- Two forces that each paid for a part of a stage, then become one.
do
 local first=m.stages[1]
 local left=fixture(41)
 fixture(42)
 local half=math.floor(first.count/2)
 storage.razi_convergence[41]={delivered={},victory=false,materials={[first.id]={[first.item]=half}}}
 storage.razi_convergence[42]={delivered={},victory=false,materials={[first.id]={[first.item]=half}}}
 m.forces_merged({source_index=42,destination_index=41})
 check(m.record(left).materials[first.id][first.item]==half*2,
  "Both forces paid, so both shares must count")
 local supply=first.supplies[1]
 local supply_half=math.floor(supply[2]/2)
 fixture(48)
 fixture(49)
 storage.razi_convergence[48]={delivered={},victory=false,
  materials={[first.id]={[supply[1]]=supply_half}}}
 storage.razi_convergence[49]={delivered={},victory=false,
  materials={[first.id]={[supply[1]]=supply_half}}}
 m.forces_merged({source_index=49,destination_index=48})
 check(storage.razi_convergence[48].materials[first.id][supply[1]]==supply_half*2,
  "Both forces' partial sub-supply contributions must survive their merge")
 fixture(46)
 fixture(47)
 storage.razi_convergence[46]={delivered={[first.id]=4},victory=false}
 storage.razi_convergence[47]={delivered={},victory=false,materials={[first.id]={[first.item]=3}}}
 m.forces_merged({source_index=47,destination_index=46})
 check(storage.razi_convergence[46].materials[first.id][first.item]==7,
  "The share of an old save and the share of a new one must both count")
 local rest={}
 for _,part in ipairs(first.supplies) do rest[part[1]]=part[2] end
 rest[first.item]=first.count
 fixture(43)
 storage.razi_convergence[43]={delivered={},victory=false,materials={[first.id]=rest}}
 m.forces_merged({source_index=43,destination_index=41})
 check(m.record(left).materials[first.id][first.item]==first.count,"No more than the stage takes")
 check(m.completed(left,first.id),"A stage paid in full by both forces must be complete")
 local wins=done
 local winner=fixture(44)
 fixture(45)
 local one,two={},{}
 for index,rule in ipairs(m.stages) do
  local parts={[rule.item]=rule.count}
  for _,part in ipairs(rule.supplies or {}) do parts[part[1]]=part[2] end
  if index==#m.stages then two[rule.id]=parts else one[rule.id]=parts end
 end
 storage.razi_convergence[44]={delivered={},victory=false,materials=one}
 storage.razi_convergence[45]={delivered={},victory=false,materials=two}
 storage.razi_convergence_pending=nil
 local said=0
 winner.print=function() said=said+1 end
 m.forces_merged({source_index=45,destination_index=44})
 check(said==1,"The transmission must open with its first line")
 check(m.record(winner).transmission and storage.razi_convergence_pending[44],
  "With nothing left to deliver the transmission must start by itself")
 m.advance(game.tick+m.transmission_duration)
 check(done==wins+1 and m.completed(winner,"victory"),"The merged force must win once")
end
print("Convergence: merged shares passed")

-- Items of every quality count, the lowest quality goes first.
do
 local crew,carrier,hold=fixture(32)
 local first=m.stages[1]
 stock_supplies(hold,first)
 hold.items[first.item]=first.count-2
 hold.rare[first.item]=5
 local answer=m.deliver(carrier,first.id)
 check(answer=="convergence-delivered" and m.completed(crew,first.id),
  "A shipment of mixed quality must be accepted")
 check(hold.items[first.item]==0 and hold.rare[first.item]==3,
  "Normal items must be spent before rare ones, and no more than required")
end
print("Convergence: cargo quality passed")
