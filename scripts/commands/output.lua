-- Replies for player commands and server-console commands.
local M={}

---@param player LuaPlayer|nil
---@param message LocalisedString
function M.print(player,message)
  if player then
    player.print(message)
    return
  end
  if rcon and rcon.print then rcon.print(message) end
  log(message)
end

return M
