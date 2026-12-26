-- Hiding spoilers while a chapter is open removes the quests that are hidden now from the open window.
---@diagnostic disable: need-check-nil
package.path="./?.lua;./?/init.lua;"..package.path
local function check(ok,message) if not ok then error(message,2) end end

local W=require("tests.lua.journal_window")
local ctx=W.setup()
local journal=ctx.journal
rawset(_G,"settings",{global={["razi-hide-spoilers"]={value=false}}})
rawset(_G,"defines",{controllers={remote=9},events=setmetatable({},{__index=function(_,name) return name end})})
prototypes.custom_event={}

local handlers={}
require("scripts.events.journal").register({
  on_nth_tick=function() end,
  on_event=function(_,id,handler) if type(id)=="string" then handlers[id]=handler end end
})

-- Everything is researched in the mock: a quest of the open chapter waits for its research again.
local first,later
for _,quest in ipairs(ctx.defs.quests) do
  if quest.chapter=="calidus" and quest.tech then
    if not first then first=quest
    elseif quest.tech~=first.tech then later=quest end
  end
end
check(first and later,"The chapter must have two quests with research")
local waiting=ctx.force.technologies[later.tech]
waiting.researched=false
waiting.prerequisites={{researched=false,name="x",localised_name={"x"}}}

local p=journal.preferences(1)
p.view="quests";p.selected=first.id;p.chapter="calidus";p.chapter_cover=false
journal.draw(ctx.player)

local function rows()
  local found={}
  local function visit(parent)
    for _,child in ipairs(parent.children) do
      local id=child.name and child.name:match("^razi_journal_item_(.+)$")
      if id and child.visible~=false then found[id]=true end
      visit(child)
    end
  end
  visit(ctx.root)
  return found
end
check(rows()[first.id] and rows()[later.id],"Without hidden spoilers the chapter lists both quests")

settings.global["razi-hide-spoilers"].value=true
check(not journal.journal_visible(ctx.force,later,journal.context(ctx.force,ctx.player)),
  "The waiting quest must count as a spoiler")
handlers.on_runtime_mod_setting_changed({setting="razi-hide-spoilers"})
check(rows()[first.id],"The finished quest must stay in the open chapter")
check(not rows()[later.id],"The hidden quest must leave the open chapter")
print("test_journal_hide_spoilers_open: ok")
