package.path="./?.lua;./?/init.lua;"..package.path

local function check(ok,message)
 if not ok then error(message,2) end
end

local function run(modifier)
 local logs={}
 local map_settings={difficulty_settings={}}
 if modifier~=nil then
  map_settings.difficulty_settings.spoil_time_modifier=modifier
 end
 local raw={
  ["map-settings"]={ ["map-settings"]=map_settings },
  item={
   short={spoil_ticks=3600},
   five_minutes={spoil_ticks=5*60*60},
   long={spoil_ticks=216000},
   zero={spoil_ticks=0},
   negative={spoil_ticks=-1},
  },
  recipe={other_type={spoil_ticks=7200}},
 }
 rawset(_G,"data",{raw=raw})
 rawset(_G,"log",function(message) logs[#logs+1]=message end)
 package.loaded["prototypes.difficulty.short_spoilage"]=nil
 require("prototypes.difficulty.short_spoilage").data_final_fixes()
 return raw,logs
end

local raw,logs=run(.65)
check(raw.item.short.spoil_ticks==5538,
 "A 3600-tick item must divide by the spoilage modifier and round to 5538")
check(raw.recipe.other_type.spoil_ticks==11077,
 "Short spoilage must cover prototypes of every type in data.raw")
check(raw.item.five_minutes.spoil_ticks==5*60*60,
 "An item at the five-minute threshold must stay unchanged")
check(raw.item.long.spoil_ticks==216000,
 "An item longer than five minutes must stay unchanged")
check(raw.item.zero.spoil_ticks==0 and raw.item.negative.spoil_ticks==-1,
 "Non-positive spoil times must stay unchanged")
check(#logs==1 and logs[1]:find("2 prototypes",1,true)
 and logs[1]:find("modifier 0.65",1,true),
 "The pass must log its count and modifier once")

raw,logs=run(1)
check(raw.item.short.spoil_ticks==3600 and #logs==0,
 "A modifier of one must leave prototypes and logs unchanged")

raw,logs=run(nil)
check(raw.item.short.spoil_ticks==3600 and #logs==0,
 "A missing modifier must leave prototypes and logs unchanged")

print("Short spoilage passed")
