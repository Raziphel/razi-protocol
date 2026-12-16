-- Exotic Space Industries opens its own research branch after Electronics, in
-- prototypes/compatibility/exotic-space-industries-razi/chapter_gates.lua. The chapters do not need it.
local M={}
M.quest="nauvis-electronics"

---@param quest table?
function M.for_quest(quest)
  if quest and quest.id==M.quest and script and script.active_mods
    and script.active_mods["exotic-space-industries-razi"]~=nil then
    return true
  end
  return false
end

return M
