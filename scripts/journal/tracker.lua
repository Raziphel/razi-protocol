-- The pinned-objective tracker on the left of the screen.
local M=require("scripts.journal.api")
local defs=require("scripts.journal.data")
local objectives=require("scripts.journal.objectives")
local themes=require("scripts.journal.themes")
local icons=require("scripts.journal.icons")
local widgets=require("scripts.journal.widgets")
local TRACKER=widgets.TRACKER
local L=widgets.L
local COLOR=widgets.COLOR
local wrap=widgets.wrap
local accent_rule=widgets.accent_rule
local show_player_option=widgets.show_player_option
local pref=require("scripts.journal.preferences")
local quest_state=require("scripts.journal.quest_state")
local technology=quest_state.technology
local art=require("scripts.journal.quest_art")
local quest_art=art.quest_art

---@param player LuaPlayer
---@param quest RaziJournalQuest
---@param context RaziJournalContext?
local function objective_snapshot(player,quest,context)
  local tech=technology(player.force,quest,context)
  return objectives.snapshot(quest,tech,
    M.state(player.force,quest,context),{
      ---@param id string
      available=function(id)
        local required=defs.by_id[id]
        return required and M.available(player.force,required,context) or false
      end,
      ---@param id string
      visible=function(id)
        local required=defs.by_id[id]
        return required and M.journal_visible(player.force,required,context) or false
      end,
      ---@param id string
      complete=function(id)
        local required=defs.by_id[id]
        return required and M.complete(player.force,required,context) or false
      end,
      current_research=player.force.current_research,
      research_progress=player.force.research_progress
    })
end

local function render_tracker(player)
  local area=player.gui.left
  local old=area[TRACKER]
  if old and old.valid then old.destroy() end
  local p=pref(player.index)
  if not p.tracker or not show_player_option(player,"razi-journal-show-tracker") then return end
  local context=M.context(player.force,player)
  local quest=p.pinned and defs.by_id[p.pinned]
  if not quest or not M.journal_visible(player.force,quest,context) then
    quest=M.next_quest(player.force,context)
    p.pinned=quest and quest.id or nil
  end
  if not quest then return end
  local theme=themes.get(quest.chapter)
  local frame=area.add{type="frame",name=TRACKER,direction="vertical",
    caption=L("tracker-title")}
  frame.style.maximal_width=286
  frame.style.padding=9
  local chapter=frame.add{type="flow",direction="horizontal"}
  chapter.style.horizontal_spacing=7
  icons.sprite(chapter,themes.icon(quest.chapter),"tracker_chapter")
  local chapter_text=wrap(chapter,{"journal-chapter."..quest.chapter},225)
  chapter_text.style.font="default-bold"
  chapter_text.style.font_color=theme.primary
  accent_rule(frame,theme,108,2)
  local line=frame.add{type="flow",direction="horizontal"}
  line.style.horizontal_spacing=7
  icons.sprite(line,quest_art(player.force,quest,context),"tracker_quest")
  local heading=line.add{type="label",style="clickable_label",
    caption=defs.quest_title(quest,player),
    tags={razi_journal_action="tracker-open"}}
  heading.style.single_line=false
  heading.style.maximal_width=195
  heading.style.font="default-bold"
  local done=M.complete(player.force,quest,context)
  local signal=wrap(frame,L(quest.boss
    and (done and "tracker-boss-done" or "tracker-boss-pending")
    or (done and "tracker-done" or "tracker-pending")),245)
  signal.style.font_color=done and COLOR.green or COLOR.muted
  -- A pinned goal should say what is actually blocking it, not just
  -- "pending". Use the same source-backed checklist as the dossier.
  if not done then
    local live=objective_snapshot(player,quest,context)
    if live.next_step then
      local step=live.next_step
      local next_action=wrap(frame,L("tracker-next",
        objectives.caption(live,step,L)),253)
      next_action.style.font_color=theme.soft
    end
    local research=frame.add{type="label",
      name="razi_journal_tracker_research_percent",
      caption=L("mission-research-progress",
        tostring(live.research_percent or 0)),
      visible=live.research_percent~=nil}
    research.style.font_color=COLOR.teal
  end
end

-- Whether the force researches the technology of the quest now: its own technology, or the research that discovers
-- its world.
---@param force LuaForce
---@param quest RaziJournalQuest
local function researching(force,quest)
  local current=force and force.current_research
  if not current then return false end
  if quest.tech and current.name==quest.tech then return true end
  if quest.world then
    for _,effect in pairs(current.prototype and current.prototype.effects or {}) do
      if effect.type=="unlock-space-location" and effect.space_location==quest.world then return true end
    end
  end
  return false
end

---@param player LuaPlayer?
function M.refresh_tracker_research(player)
  if not (player and player.valid and player.gui and player.gui.left) then
    return
  end
  local area=player.gui.left
  local frame=area[TRACKER]
  local text=frame and frame.valid
    and frame["razi_journal_tracker_research_percent"]
  if not (text and text.valid) then return end
  local p=pref(player.index)
  local quest=p.pinned and defs.by_id[p.pinned]
  -- The percentage is shown only while the pinned quest's research runs, so the full context (discovery index and the
  -- Nexus Bosses state) is built only then.
  if not (quest and researching(player.force --[[@as LuaForce]],quest)) then
    text.visible=false
    return
  end
  local context=M.context(player.force,player)
  if not (quest and M.journal_visible(player.force,quest,context)) then
    text.visible=false
    return
  end
  local percent=objective_snapshot(player,quest,context).research_percent
  text.visible=percent~=nil
  if percent~=nil then
    text.caption=L("mission-research-progress",tostring(percent))
  end
end
return render_tracker
