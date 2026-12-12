-- Late-stage route ownership fixtures. No Factorio process needed.
package.path="./?.lua;./?/init.lua;"..package.path
local function check(value,message)
  if not value then error(message,2) end
end
local function key(a,b)
  if a>b then a,b=b,a end
  return a.."|"..b
end
local members={
  nauvis="calidus",muluna="calidus",["sye-calidus"]="calidus",
  ["sye-solaris"]="solaris",vulcanus="solaris",castra="solaris",
  ["sye-vespera"]="vespera",fulgora="vibrant",aquilo="vespera",
  muria="vespera",athos="vespera",paracelsin="vibrant",
  shchierbin="vibrant",vesta="umbra",obsidiax="umbra",
  ["sye-vibrant"]="vibrant",
  ["asteroid-belt-inner-edge"]="mid-outer-belt",
  ["asteroid-belt-outer-edge"]="mid-outer-belt",
  ["crucible-orbit"]="umbra",crucible="umbra",
  ["sye-umbra"]="umbra",tenebris="umbra",
  gleba="nyxaris"
}
local approved={}
for _,two in ipairs({
  {"nauvis","sye-calidus"},{"sye-calidus","sye-solaris"},
  {"sye-solaris","vulcanus"},{"vulcanus","castra"}
}) do approved[key(two[1],two[2])]=true end
package.loaded["prototypes.world.routes.route_reconcile"]={
  membership=members,pair_key=key,allowed_pairs=approved,
  specifications={
    {"nauvis","sye-calidus",25000,"starter"},
    {"sye-calidus","sye-solaris",60000,"first_crossing"},
    {"sye-solaris","vulcanus",18000,"industrial"},
    {"vulcanus","castra",17500,"industrial"},
    {"muluna","sye-calidus",14000,"starter"}
  },
  regional_origin=function() return nil end
}
local profiles={
  create=function(profile)
    return {{asteroid="sample-"..profile,probability=.01}}
  end,
  preserve_custom=function(keep,removed)
    keep.asteroid_spawn_definitions=keep.asteroid_spawn_definitions or {}
    for _,entry in ipairs(removed.asteroid_spawn_definitions or {}) do
      local found=false
      for _,existing in ipairs(keep.asteroid_spawn_definitions) do
        if existing.asteroid==entry.asteroid then found=true end
      end
      if not found then
        keep.asteroid_spawn_definitions[#keep.asteroid_spawn_definitions+1]=entry
      end
    end
  end
}
package.loaded["prototypes.world.asteroids.asteroid_profiles"]=profiles
package.loaded["prototypes.world.routes.route_icons"]={
  assign=function(route) return route end
}
local planets={}
for _,name in ipairs({"nauvis","muluna","vulcanus","castra","Gaia",
  "fulgora","aquilo","ferrum","tenebris","carna","arcanyx","vesta","obsidiax","athos",
  "muria","paracelsin","shchierbin","abacayba","crucible","eneas",
  "child-moon","remote-nexus","gleba","asteroid-0","asteroid-1"}) do
  planets[name]={name=name}
end
planets["child-moon"].orbit={parent={type="planet",name="nauvis"}}
planets.abacayba.orbit={parent={type="planet",name="vesta"},
  distance=9.5,orientation=0.85}
local spaces={}
for _,name in ipairs({"sye-calidus","sye-solaris","sye-vespera",
  "sye-umbra","sye-vibrant","sye-beetlejuice",
  "asteroid-belt-inner-edge","asteroid-belt-outer-edge",
  "crucible-orbit","close-sun-orbit","sun-orbit"}) do
  spaces[name]={name=name}
end
local function route(name,a,b,length,asteroids)
  return {type="space-connection",name=name,from=a,to=b,length=length,
    asteroid_spawn_definitions=asteroids or {}}
end
local ore={{asteroid="rare-native-belt-chunk",probability=.4}}
local belt=route("native-belt","asteroid-belt-inner-edge",
  "asteroid-belt-outer-edge",5000,ore)
local moon=route("native-moon","nauvis","muluna",12000)
local dyson=route("dyson-lane","sye-calidus","close-sun-orbit",9000)
local internal=route("external-internal","remote-nexus","remote-nexus-inner",5000)
local roads={
  ["curated-home"]=route("curated-home","nauvis","sye-calidus",24000),
  ["curated-frontier"]=route("curated-frontier","sye-calidus","sye-solaris",60000),
  ["native-solaris"]=route("native-solaris","sye-solaris","vulcanus",17000),
  ["razi-solaris"]=route("razi-solaris","vulcanus","sye-solaris",18000,
    {{asteroid="modded-special-ore",probability=.3}}),
  ["rogue-nauvis-vulcanus"]=route("rogue-nauvis-vulcanus","nauvis","vulcanus",1000),
  ["rogue-solar-orbit-vulcanus"]=route("rogue-solar-orbit-vulcanus","sun-orbit","vulcanus",1000),
  ["rogue-close-orbit-vulcanus"]=route("rogue-close-orbit-vulcanus","close-sun-orbit","vulcanus",1000),
  ["rogue-solaris-castra"]=route("rogue-solaris-castra","sye-solaris","castra",9000),
  ["rogue-extra"]=route("rogue-extra","sye-vespera","aquilo",14000),
  ["native-belt"]=belt,
  ["native-moon"]=moon,
  ["dyson-lane"]=dyson,
  ["nauvis-eneas"]=route("nauvis-eneas","nauvis","eneas",8000),
  ["nauvis-gaia"]=route("nauvis-gaia","nauvis","Gaia",100000),
  ["native-crucible"]=route("native-crucible","crucible-orbit","crucible",5000),
  ["source-moon"]=route("source-moon","nauvis","child-moon",5000),
  ["nexus-calidus"]=route("nexus-calidus","nauvis","remote-nexus",3000),
  ["ferrum-old-source"]=route("ferrum-old-source","ferrum","vulcanus",15000,
    {{asteroid="ferrum-native-crystal",probability=.26}}),
  ["ferrum-original-inner"]=route("ferrum-original-inner","ferrum","fulgora",14000,
    {{asteroid="ferrum-inner-debris",probability=.17}}),
  ["abacayba-source-aquilo"]=route("abacayba-source-aquilo",
    "abacayba","aquilo",14500,
    {{asteroid="source-itaverax",probability=.18}}),
  ["abacayba-source-nauvis"]=route("abacayba-source-nauvis",
    "abacayba","nauvis",10000),
  ["athos-source-vulcanus"]=route("athos-source-vulcanus",
    "athos","vulcanus",13000,{{asteroid="athos-source-diamond",probability=.19}}),
  ["nexus-solaris"]=route("nexus-solaris","sye-solaris","remote-nexus",25000),
  ["external-internal"]=internal,
  -- Nuclear Steps: one native entry from Gleba, a route inside its system, a stray shortcut
  ["gleba-to-asteroid-0"]=route("gleba-to-asteroid-0","gleba","asteroid-0",15000,
    {{asteroid="oxide-asteroid-chunk",probability=.04}}),
  ["asteroid-0-to-asteroid-1"]=route("asteroid-0-to-asteroid-1","asteroid-0","asteroid-1",5000),
  ["nauvis-to-asteroid-0"]=route("nauvis-to-asteroid-0","nauvis","asteroid-0",3000)
}
rawset(_G,"data",{raw={
  planet=planets,["space-location"]=spaces,
  ["space-connection"]=roads,
  technology={
    ["planet-discovery-sunorbit"]={effects={
      {type="unlock-space-location",space_location="close-sun-orbit"}}},
    ["slp-solar-system-sun2"]={effects={
      {type="unlock-space-location",space_location="sun-orbit"}}}
  }
},extend=function(self,prototypes)
  for _,p in ipairs(prototypes) do
    self.raw[p.type][p.name]=p
  end
end})
rawset(_G,"mods",{Abacayba_Moon_of_Nauvis="0.0.42"})
rawset(_G,"settings",{startup={
  ["razi-curated-space-routes"]={value=true}
}})
local manager=require("prototypes.world.routes.route_authority")
local removed=manager.data_final_fixes()
check(removed>=5,"Unmanaged routes and duplicates were not removed")
for _,id in ipairs({"rogue-nauvis-vulcanus","rogue-solar-orbit-vulcanus",
  "rogue-close-orbit-vulcanus","rogue-solaris-castra",
  "rogue-extra","razi-solaris","nexus-calidus","ferrum-old-source","ferrum-original-inner",
  "athos-source-vulcanus","abacayba-source-aquilo",
  "abacayba-source-nauvis"}) do
  check(roads[id]==nil,"Source shortcut survived final authority: "..id)
end
check(roads["native-solaris"]~=nil,
  "Prefer source native route ID on an approved pair")
check(roads["razi-curated-vulcanus-castra"]~=nil
  and roads["razi-curated-vulcanus-castra"].shape=="line",
  "Late catalog route missing or not centered on actual Solaris endpoints")
local has_ore=false
for _,item in ipairs(roads["native-solaris"].asteroid_spawn_definitions) do
  if item.asteroid=="modded-special-ore" then has_ore=true end
end
check(has_ore,"Deduplication lost custom asteroid resources")
check(roads["native-moon"]==moon,"Nauvis native moon route was lost")
check(roads["razi-curated-muluna-sye-calidus"]==nil,
  "Native moon already exists; must not add another Calidus hub chord")
check(roads["native-belt"]==belt and roads["native-belt"].length==5000,
  "Native belt crossing or loot was modified")
check(roads["dyson-lane"]==dyson,"Dyson station connection was lost")
check(roads["source-moon"]~=nil,"Child moon cannot be stranded")
check(roads["native-crucible"]~=nil,"Crucible access was lost")
check(roads["nauvis-eneas"]~=nil,"Eneas must stay connected to Nauvis")
check(roads["razi-curated-Gaia-fulgora"]
  and roads["razi-curated-Gaia-fulgora"].length==20000,
  "Gaia must use its planned side route from Fulgora")
check(roads["nauvis-gaia"]==nil,"Gaia must not keep its source shortcut from Nauvis")
check(members.Gaia=="vibrant",
  "Gaia belongs to Vibrant, its route starts at Fulgora")
check(roads["nexus-solaris"]~=nil,"External boss world lost its lifeline")
check(roads["external-internal"]==internal,
  "Source-only special network was destroyed")
check(roads["razi-curated-ferrum-sye-beetlejuice"]~=nil,
  "Ferrum must have a Beetlejuice supply connection")
check(roads["razi-curated-abacayba-vesta"]~=nil
  and roads["razi-curated-abacayba-vesta"].shape=="line",
  "Abacayba needs one Vesta moon connection")
local moonCustom=false
for _,entry in ipairs(roads["razi-curated-abacayba-vesta"].asteroid_spawn_definitions) do
  if entry.asteroid=="source-itaverax" then moonCustom=true end
end
check(moonCustom,"Source-specific Abacayba asteroids were lost")
check(roads["abacayba-source-aquilo"]==nil
  and roads["abacayba-source-nauvis"]==nil,
  "Abacayba cannot reconnect to Aquilo or Nauvis")
check(roads["razi-curated-obsidiax-vesta"]~=nil,
  "Obsidiax needs its outer Umbra connection to Vesta")
check(roads["razi-curated-athos-muria"]~=nil,
  "Athos must be a side expedition from Muria in Vespera")
check(roads["razi-curated-shchierbin-paracelsin"]~=nil,
  "Shchierbin should use its compact outer Vibrant route")
local athosOre=false
for _,entry in ipairs(roads["razi-curated-athos-muria"].asteroid_spawn_definitions) do
  if entry.asteroid=="athos-source-diamond" then athosOre=true end
end
check(athosOre,"Athos source asteroid resources were lost during relocation")
check(not roads["razi-curated-ferrum-fulgora"] and
  not roads["razi-curated-ferrum-sye-vibrant"],
  "Ferrum should not bypass back into Vibrant")
for _,name in ipairs({"razi-curated-carna-crucible-orbit",
  "razi-curated-arcanyx-tenebris"}) do
  check(roads[name] and roads[name].shape=="line",
    "Optional Umbra neighbor loop missing: "..name)
end
local ferrumResource=false
local ferrumDebris=false
for _,entry in ipairs(roads["razi-curated-ferrum-sye-beetlejuice"].asteroid_spawn_definitions) do
  if entry.asteroid=="ferrum-native-crystal" then ferrumResource=true end
  if entry.asteroid=="ferrum-inner-debris" then ferrumDebris=true end
end
check(ferrumResource and ferrumDebris,
  "Ferrum migration lost a native modded asteroid resource")
-- Nuclear Steps: the source entry from Gleba stays as it is, the system inside stays, no other way in
local entry=roads["gleba-to-asteroid-0"]
check(entry and entry.length==15000 and #entry.asteroid_spawn_definitions==1
  and entry.asteroid_spawn_definitions[1].asteroid=="oxide-asteroid-chunk",
  "Nuclear Steps lost its source entry from Gleba")
check(roads["asteroid-0-to-asteroid-1"]~=nil,"Nuclear Steps lost a route inside its system")
check(roads["nauvis-to-asteroid-0"]==nil,"Nuclear Steps kept a second way in")
check(roads["razi-curated-asteroid-0-gleba"]==nil,"Nuclear Steps got a second route from Gleba")
-- without the source entry Gleba still leads there
roads["gleba-to-asteroid-0"]=nil
manager.data_final_fixes()
local lane=roads["razi-curated-asteroid-0-gleba"]
check(lane and lane.length==15000,"Nuclear Steps lost its way in from Gleba")
local count=0
for _ in pairs(roads) do count=count+1 end
check(manager.data_final_fixes()==0,
  "Running route authority twice removed more routes")
local again=0
for _ in pairs(roads) do again=again+1 end
check(count==again,"Idempotency produced duplicate routes")
settings.startup["razi-curated-space-routes"].value=false -- luacheck: ignore 122 (the fixture switches the setting off)
spaces["calidus-bellicos-stargate-calidus"]={name="calidus-bellicos-stargate-calidus"}
roads["rogue-disabled"]=route("rogue-disabled","nauvis","castra",1000)
roads["rogue-stellar-disabled"]=route("rogue-stellar-disabled",
  "sun-orbit","vulcanus",1000)
check(manager.data_final_fixes()==1 and roads["rogue-disabled"]~=nil
  and roads["rogue-stellar-disabled"]==nil,
  "Disabling general authority must still remove the unwanted sun route")
local solar_approach=roads["razi-curated-sye-solaris-calidus-bellicos-stargate-calidus"]
check(solar_approach and solar_approach.length==112000
  and solar_approach.asteroid_spawn_definitions[1].asteroid=="sample-aegis_approach",
  "The Solaris approach to Aegis should still exist with curated routes disabled")
check(roads["razi-curated-sye-nyxaris-calidus-bellicos-stargate-calidus"]==nil,
  "An Aegis approach should wait until both endpoints exist")
spaces["sye-nyxaris"]={name="sye-nyxaris"}
manager.data_final_fixes()
local nyxaris_approach=roads["razi-curated-sye-nyxaris-calidus-bellicos-stargate-calidus"]
check(nyxaris_approach and nyxaris_approach.length==118000,
  "The Nyxaris approach should be added when its endpoint exists")
check(roads["razi-curated-nauvis-sye-calidus"]==nil,
  "Disabling route authority must not create unrelated curated routes")
print("Razi-only route authority, native lifelines and safety fixtures passed")
