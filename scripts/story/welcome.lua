-- One compact, localized welcome per player. Optional new-map console
-- cleanup is a one-shot: Factorio does NOT let us selectively delete
-- another mod's messages. Never clear console on an existing save.
local story=require("lib.story")
local M={}
local WAIT=180
local NEW_MAP_LIMIT=600
local function state()
  storage.razi_welcome=storage.razi_welcome or {seen={},pending={}}
  local s=storage.razi_welcome
  s.seen=s.seen or {}
  s.pending=s.pending or {}
  return s
end
local function option(player,name)
  local per=settings and settings.get_player_settings
    and settings.get_player_settings(player)
  local value=per and per[name]
  return value and value.value~=false or not value
end
-- The briefing never previews a future system. Every status line is
-- derived from research that the player's force has already completed.
local function researched(player,name)
  local force=player and player.force
  local tech=force and force.technologies and force.technologies[name]
  return tech and tech.researched==true or false
end
-- The stages of the briefing, the latest first: the research that starts a
-- stage and the key of its status line. The priority line has the same stage.
M.stages={
  {research="razi-convergence-commission",status="status-commission"},
  {research="interplanetary-trade-logistics",status="status-network"},
  {research="space-platform",status="status-flight"},
  {research="automation",status="status-local"},
  {status="status-initial"}
}
function M.signal(player)
  for _,stage in ipairs(M.stages) do
    if not stage.research or researched(player,stage.research) then
      return stage.status
    end
  end
  return "status-initial"
end
-- Render the actual current map spoiler option. Never claim the
-- research tree is hidden after the player turns it off.
function M.spoiler_status()
  local setting=settings and settings.global
    and settings.global["razi-hide-spoilers"]
  return setting and setting.value==false and "spoilers-off"
    or "spoilers-on"
end
-- Immediate assignment follows existing force research. None of the
-- priority lines name an undiscovered world or expose finale answers.
function M.priority(player)
  return (M.signal(player):gsub("^status%-","priority-"))
end
local function unread_count(index)
  local state=storage.razi_expedition_journal -- luacheck: ignore 431
    and storage.razi_expedition_journal[index]
  local count=0
  for _ in pairs(state and state.story_unread or {}) do
    count=count+1
  end
  return count
end
-- Text version of the briefing. `seen` stores the version a player has read,
-- so a player who only saw the plain text still gets the story briefing
-- once it is switched on. Older saves hold `true`, which was the story text.
local PLAIN_VERSION=1
local STORY_VERSION=2
local function version(index)
  return story.visible(index) and STORY_VERSION or PLAIN_VERSION
end
local function has_seen(s,index)
  local seen=s.seen[index]
  if seen==true then seen=STORY_VERSION end
  return type(seen)=="number" and seen>=version(index)
end
function M.help()
  return story.enabled() and {"razi-welcome.command-help"}
    or {"razi-welcome-plain.command-help"}
end
local function plain_briefing(player)
  player.print({"razi-welcome-plain.header"})
  player.print({"razi-welcome-plain.journal",
    {"razi-welcome-plain."..M.spoiler_status()}})
  player.print({"razi-welcome-plain.links"})
  if player.admin then player.print({"razi-welcome-plain.admin"}) end
end
local function briefing(player)
  if not story.visible(player) then return plain_briefing(player) end
  -- One slot per line; the status and priority lines are named by their key.
  local function say(id,...)
    player.print(story.text(player,"welcome",id,{"razi-welcome."..id,...}))
  end
  say("header")
  say("identification")
  say(M.signal(player))
  say("intro")
  say(M.priority(player))
  -- The writer's own line gets the plain spoiler wording, not the story one.
  player.print(story.text(player,"welcome","journal",
    {"razi-welcome.journal",tostring(unread_count(player.index)),
      {"razi-welcome."..M.spoiler_status()}},
    tostring(unread_count(player.index)),
    {"razi-welcome-plain."..M.spoiler_status()}))
  say("links")
  if player.admin then say("admin") end
end
function M.deliver(player,early,skip_clean)
  if not (player and player.valid) then return end
  local s=state()
  if has_seen(s,player.index) then return end
  s.seen[player.index]=version(player.index)
  s.pending[player.index]=nil
  -- This API clears all chat lines, not only third-party startup banners.
  -- Never use it after the first ten seconds of a newly created map.
  -- Cleanup also erases hints printed by other mods at the end of the intro.
  -- Once the intro ends, leave the console intact regardless of handler order.
  if early and not skip_clean and game.tick<=NEW_MAP_LIMIT
    and option(player,"razi-clean-startup-chat")
    and player.clear_console then
    player.clear_console()
  end
  if not option(player,"razi-show-welcome") then return end
  briefing(player)
end
local function greet(player)
  if not (player and player.valid) then return end
  local s=state()
  if has_seen(s,player.index) or s.pending[player.index] then return end
  if game.tick<=NEW_MAP_LIMIT then
    s.pending[player.index]={tick=game.tick+WAIT,early=true}
  else
    M.deliver(player,false)
  end
end
M.on_player_created=greet
M.on_player_joined=greet
function M.on_cutscene_ended(player)
  if not player then return end
  local s=storage.razi_welcome
  local job=s and s.pending and s.pending[player.index]
  if job and job.early then job.skip_clean=true end
end
function M.flush()
  if not storage.razi_welcome then return end
  local s=state()
  for index,job in pairs(s.pending) do
    if game.tick>=job.tick then
      local player=game.get_player(index)
      if player and player.valid and player.connected~=false then
        M.deliver(player,job.early,job.skip_clean)
      elseif not player or not player.valid then
        s.pending[index]=nil
      end
    end
  end
end
function M.on_player_removed(index)
  if not storage.razi_welcome then return end
  local s=state()
  s.seen[index]=nil
  s.pending[index]=nil
end
function M.command(event)
  if not (event and event.player_index) then return end
  local player=game.get_player(event.player_index)
  if not (player and player.valid) then return end
  -- Explicit opt-in for existing saves: the automatic startup-only cleanup
  -- can never be replayed after the first ten seconds. Players may clear
  -- their own current chat by typing /razi-welcome clear.
  local parameter=(event.parameter or ""):match("^%s*(.-)%s*$"):lower()
  if parameter=="clear" and player.clear_console then
    player.clear_console()
  end
  briefing(player)
end
return M
