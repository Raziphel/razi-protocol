local M={}
local SHORT_SPOILAGE_THRESHOLD=5*60*60

function M.data_final_fixes()
 local raw=data and data.raw
 local map_settings=raw and raw["map-settings"]
 local settings=map_settings and map_settings["map-settings"]
 local difficulty=settings and settings.difficulty_settings
 local modifier=difficulty and difficulty.spoil_time_modifier
 if type(modifier)~="number" or modifier==1 then return end

 -- The map-wide modifier is applied in razi_map_preset.lua:336-341.
 local count=0
 for _,prototypes in pairs(raw) do
  if type(prototypes)=="table" then
   for _,prototype in pairs(prototypes) do
    if type(prototype)=="table" then
     local spoil_ticks=prototype.spoil_ticks
     if type(spoil_ticks)=="number" and spoil_ticks>0
       and spoil_ticks<SHORT_SPOILAGE_THRESHOLD then
      prototype.spoil_ticks=math.max(1,
        math.floor(spoil_ticks/modifier+0.5))
      count=count+1
     end
    end
   end
  end
 end
 log("razi-protocol: short spoilage compensated "..count
  .." prototypes (modifier "..modifier..")")
end

return M
