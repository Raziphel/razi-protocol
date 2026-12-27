---@diagnostic disable: undefined-field, need-check-nil, param-type-mismatch, unnecessary-assert
-- Journal quests that opened with technologies the installed packs do not
-- define now point at the technology that unlocks the quest's key recipe,
-- or at the world discovery for a planet.
package.path="./?.lua;./?/init.lua;"..package.path
local function check(ok,msg) if not ok then error(msg,2) end end
local data=require("scripts.journal.data")
local expected={
 ["nauvis-power"]="steam-power",
 ["nauvis-advanced-electronics"]="advanced-circuit",
 ["fragment-2"]="processing-unit",
 ["compression"]="planetaris-compression-science",
 ["alien"]="ribbonia-tech-rocket-part",
 ["biorecycling"]="craptonite-processing",
 ["galvanization"]="galvanization-science-pack",
 ["gas-manipulation"]="s1_gas_manipulation_science_pack",
 ["nuclear-science"]="cerysian-science-pack",
}
for id,tech in pairs(expected) do
 local quest=assert(data.by_id[id],id.." is missing")
 check(quest.tech==tech,id.." must open with "..tech..", not "..tostring(quest.tech))
end
local frozeta=data.by_id["frozeta"]
check(frozeta and frozeta.world=="frozeta" and frozeta.tech==nil,
 "frozeta opens with the discovery of the world")

-- Every research of ours that opens a quest must be defined in prototypes/.
-- Researches of other mods and of the base game cannot be seen without the
-- game, so only the razi- ones are checked.
local sources={}
local listing=io.popen("find prototypes -name '*.lua'")
for path in listing:lines() do
 local file=io.open(path,"r")
 check(file,"Cannot read "..path)
 sources[#sources+1]=file:read("*a")
 file:close()
end
listing:close()
check(#sources>0,"No prototype files found")
local function defined(tech)
 for _,text in ipairs(sources) do
  if text:find('"'..tech..'"',1,true) or text:find("'"..tech.."'",1,true) then
   return true
  end
 end
 return false
end
for _,quest in ipairs(data.quests) do
 local tech=quest.tech
 if tech and tech:sub(1,5)=="razi-" then
  check(defined(tech),"Quest "..quest.id.." opens with research "..tech
   .." that no prototype defines")
 end
end

-- Under Krastorio 2 the radar needs green science (kr-sentinel, 200 red + green): its milestone comes after it.
local radar=assert(data.by_id["nauvis-radar"],"nauvis-radar is missing")
check(radar.phase=="growth","nauvis-radar must be a growth milestone, not "..tostring(radar.phase))
local after_green=false
for _,id in ipairs(radar.requires) do after_green=after_green or id=="green-science" end
check(after_green,"nauvis-radar must require green-science")

local function same(actual,expected_values)
 if #actual~=#expected_values then return false end
 for index,value in ipairs(expected_values) do
  if actual[index]~=value then return false end
 end
 return true
end

local moved={"panglia-glass","panglia-dna-optics","panglia-fish-dna",
 "panglia-biter-dna","panglia-demolisher-dna","panglia-pentapod-dna",
 "panglia-dna","panglia-simulation","panglia-matrix","panglia-sentient"}
for _,id in ipairs(moved) do
 check(data.by_id[id].chapter=="vibrant",id.." must belong to Vibrant")
end
for _,id in ipairs({"panglia","panglia-panglite"}) do
 check(data.by_id[id].chapter=="nyxaris",id.." must remain in Nyxaris")
end
check(data.by_id["panglia-timewarp"].chapter=="vibrant",
 "Panglia timewarp must belong to Vibrant, after Fulgora")
check(same(data.by_id["panglia-glass"].requires,{"panglia-panglite","fulgora"}),
 "Panglia glass must wait for Panglia panglite and Fulgora")

local changed_routes={
 ["hyarion"]={"arig"},
 ["asteroid-belt"]={"vibrant-gate"},
 ["fulgora"]={"asteroid-belt"},
 ["ribbonia"]={"fulgora"},
 ["paracelsin"]={"ribbonia"},
}
for id,requires in pairs(changed_routes) do
 check(same(data.by_id[id].requires,requires),id.." has the wrong route prerequisite")
end

local briefs=require("scripts.journal.planet_briefs")
local charter_ids={"castra","arig","hyarion","tellus","fulgora","cerys","ribbonia","paracelsin"}
local charter_by_id={}
for _,id in ipairs(charter_ids) do charter_by_id[id]={id=id} end
local function related(id)
 local result={}
 for _,quest in ipairs(briefs.visible_related(charter_by_id[id],charter_by_id,function() return true end,3)) do
  result[#result+1]=quest.id
 end
 return result
end
check(same(related("castra"),{"arig"}),"Castra guidance must not repeat Hyarion")
check(same(related("fulgora"),{"cerys","ribbonia"}),"Fulgora guidance must point to its belt routes")
check(same(related("ribbonia"),{"paracelsin"}),"Ribbonia guidance must continue to Paracelsin")

local expected_requires={
 ["muluna"]={"chemical-science"},
 ["nauvis-fluid-handling"]={"steel"},
 ["platform"]={"chemical-science"},
 ["rocket-silo"]={"chemical-science"},
 ["interstellar-science"]={"muluna","fulgora"},
 ["military-2"]={"green-science"},
 ["robot-logistics"]={"chemical-science"},
 ["robots"]={"chemical-science"},
 ["nuclear-power"]={"chemical-science"},
 ["rabbasca"]={"gleba"},
 ["golden"]={"secretas"},
}
for id,requires in pairs(expected_requires) do
 check(same(data.by_id[id].requires,requires),id.." has incorrect journal prerequisites")
end

local acts=require("scripts.journal.acts")
local function assert_act(chapter,index,id,missions)
 local act=assert(acts.chapters[chapter][index],chapter.." act "..index.." is missing")
 check(act.id==id,chapter.." act "..index.." must be "..id)
 check(same(act.missions,missions),chapter.."-"..id.." has the wrong quests")
end
assert_act("nyxaris",1,"seed",{"gleba","moshine","apia"})
assert_act("nyxaris",2,"panglia",{"panglia","panglia-panglite"})
assert_act("vibrant",1,"arrival",{"vibrant-gate","asteroid-belt","fulgora","panglia-timewarp","cerys"})
assert_act("vibrant",2,"belt",{"ribbonia","paracelsin"})
assert_act("vibrant",3,"panglia-glass",{"panglia-glass","panglia-dna-optics"})
assert_act("vibrant",4,"genetics",{"panglia-fish-dna","panglia-biter-dna",
 "panglia-demolisher-dna","panglia-pentapod-dna","panglia-dna"})
assert_act("vibrant",5,"awakening",{"panglia-simulation","panglia-matrix","panglia-sentient"})
print("PASS test_journal_quest_targets")
