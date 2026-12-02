---@diagnostic disable: unnecessary-assert, param-type-mismatch, need-check-nil, inject-field
-- Every localised key the journal, Projects, Convergence and the welcome can
-- show exists in locale/en. With the story off none of them comes from the
-- authored layer and no quest shows a title that is not defined.
package.path="./?.lua;./?/init.lua;"..package.path
local function check(ok,message) if not ok then error(message,2) end end

local story=require("lib.story")
local W=require("tests.lua.journal_window")
local ctx=W.setup()
local defined,sections=W.locale_keys()

-- Names owned by the game or by other mods; only our own sections are checked.
local FOREIGN={
  ["technology-name"]=true,["space-location-name"]=true,["entity-name"]=true,
  ["item-name"]=true,["recipe-name"]=true,["fluid-name"]=true,
  ["tile-name"]=true,["nexus-bosses"]=true,["controls"]=true,["gui-menu"]=true
}
local function resolves(key)
  local section=key:match("^([^.]+)%.")
  return defined[key] or (section and FOREIGN[section]) or false
end
local function unresolved(collected)
  local missing={}
  for key in pairs(collected.singles) do
    if not resolves(key) then missing[#missing+1]=key end
  end
  for _,chain in ipairs(collected.chains) do
    local ok=false
    for _,key in ipairs(chain) do
      if resolves(key) then ok=true;break end
    end
    if not ok then missing[#missing+1]="{"..table.concat(chain,"|").."}" end
  end
  table.sort(missing)
  return missing
end

local function read(path)
  local file=assert(io.open(path,"r"))
  local text=file:read("*a")
  file:close()
  return text
end

local panel=read("scripts/convergence/panel.lua")
check(not panel:find('" carried)"',1,true)
	and panel:find('L("convergence-part-carried"',1,true),
	"Per-component carried counts must use the dedicated localized key")
for _,language in ipairs({"en","ru"}) do
	local locale=read("locale/"..language.."/galactic_operations.cfg")
	check(locale:find("convergence-part-carried=",1,true),
		language.." is missing the per-component carried-count key")
end

-- The welcome briefing, as printed to chat.
local function welcome_keys()
  local printed={singles={},chains={}}
  ctx.player.print=function(message) W.collect(message,printed) end
  ctx.player.admin=true
  ctx.player.connected=true
  rawset(_G,"settings",{get_player_settings=function() return {} end,
    global={["razi-hide-spoilers"]={value=true}}})
  local welcome=require("scripts.story.welcome")
  welcome.command{player_index=1}
  W.collect(welcome.help(),printed)
  rawset(_G,"settings",nil)
  return printed
end

-- The victory screen the Convergence sets: its keys are built from the section
-- name, so read the suffixes from the source.
local function victory_keys(section)
  local found={singles={},chains={}}
  local source=read("scripts/convergence/convergence.lua")
  for suffix in source:gmatch('section%.%.%"%.([%w%-]+)"') do
    found.singles[section.."."..suffix]=true
  end
  check(next(found.singles)~=nil,"No victory screen keys found in the source")
  return found
end

-- Literal keys in the sources: the walk cannot reach every state (a catapult
-- lane, a failed delivery), so read the keys the code names directly.
local LITERAL_PREFIX={
  ["scripts/journal/journal.lua"]="journal-ui",
  ["scripts/journal/widgets.lua"]="journal-ui",
  ["scripts/journal/quest_state.lua"]="journal-ui",
  ["scripts/journal/quest_art.lua"]="journal-ui",
  ["scripts/journal/tracker.lua"]="journal-ui",
  ["scripts/journal/archive_view.lua"]="journal-ui",
  ["scripts/journal/dossier.lua"]="journal-ui",
  ["scripts/journal/chapter_cover.lua"]="journal-ui",
  ["scripts/journal/navigator.lua"]="journal-ui",
  ["scripts/journal/window.lua"]="journal-ui",
  ["scripts/journal/reader_update.lua"]="journal-ui",
  ["scripts/journal/refresh.lua"]="journal-ui",
  ["scripts/journal/gui_events.lua"]="journal-ui",
  ["scripts/journal/projects.lua"]="journal-ui",
  ["scripts/journal/project_next.lua"]="journal-ui",
  ["scripts/journal/project_readers.lua"]="journal-ui",
  ["scripts/journal/project_views.lua"]="journal-ui",
  ["scripts/journal/systems.lua"]="journal-systems"
}
local function literal_keys()
  local found={}
  local handle=assert(io.popen("ls scripts/journal/journal.lua scripts/journal/acts.lua "
    .."scripts/journal/api.lua scripts/journal/widgets.lua scripts/journal/preferences.lua "
    .."scripts/journal/quest_state.lua scripts/journal/quest_art.lua "
    .."scripts/journal/tracker.lua scripts/journal/archive_view.lua "
    .."scripts/journal/dossier.lua scripts/journal/chapter_cover.lua "
    .."scripts/journal/navigator.lua scripts/journal/window.lua "
    .."scripts/journal/reader_update.lua scripts/journal/refresh.lua "
    .."scripts/journal/gui_events.lua "
    .."scripts/journal/button_cleanup.lua scripts/journal/data.lua scripts/journal/expansion.lua "
    .."scripts/journal/frontier.lua scripts/journal/guidance.lua scripts/journal/icons.lua "
    .."scripts/journal/industry.lua scripts/journal/marks.lua scripts/journal/objectives.lua "
    .."scripts/journal/projects.lua scripts/journal/project_api.lua scripts/journal/project_state.lua "
    .."scripts/journal/project_style.lua scripts/journal/project_next.lua scripts/journal/project_readers.lua "
    .."scripts/journal/project_views.lua scripts/journal/recipe_preview.lua scripts/journal/salvage.lua "
    .."scripts/journal/search_names.lua scripts/journal/systems.lua scripts/journal/themes.lua "
    .."scripts/story/corporate.lua scripts/story/records.lua scripts/convergence/convergence.lua "
    .."scripts/convergence/api.lua scripts/convergence/panel.lua scripts/convergence/audit.lua scripts/story/welcome.lua lib/story.lua "
    .."scripts/story/dispatch.lua scripts/story/slots.lua"))
  for path in handle:lines() do
    local source=read(path)
    for section,key in source:gmatch('{"([%w%-]+)%.([%w%-]+)"') do
      -- A key ending in a dash is a prefix completed at run time.
      if sections[section] and not FOREIGN[section] and not key:match("%-$") then
        found[#found+1]=section.."."..key
      end
    end
    local prefix=LITERAL_PREFIX[path]
    if prefix then
      -- The first argument of L(...) may hold several literals, e.g.
      -- L(a and "key-one" or "key-two"): read up to its first top-level comma.
      for start in source:gmatch('[^%w_]L%(()') do
        local depth,stop=0,start
        while stop<=#source do
          local char=source:sub(stop,stop)
          if char=="(" then depth=depth+1
          elseif char==")" then
            if depth==0 then break end
            depth=depth-1
          elseif char=="," and depth==0 then break end
          stop=stop+1
        end
        local argument=source:sub(start,stop-1)
        for position,key in argument:gmatch('()"([%w%-]+)"') do
          local before=argument:sub(1,position-1)
          -- The key itself, or an `and`/`or` branch; not a compared value.
          -- A piece that starts or ends with a dash is joined at run time.
          if (before:match("^%s*$") or before:match("%f[%w]and%s*$")
            or before:match("%f[%w]or%s*$"))
            and not key:match("^%-") and not key:match("%-$") then
            found[#found+1]=prefix.."."..key
          end
        end
      end
    end
  end
  handle:close()
  return found
end
for _,key in ipairs(literal_keys()) do
  check(defined[key],"Key named in the scripts is not in locale/en: "..key)
end

local function merge(into,from)
  for key in pairs(from.singles) do into.singles[key]=true end
  for _,chain in ipairs(from.chains) do into.chains[#into.chains+1]=chain end
end

local function everything(section)
  local all=ctx.open_everything()
  merge(all,welcome_keys())
  merge(all,victory_keys(section))
  return all
end

-- Story off.
story.configure(false)
local off=everything("razi-story-off")
local missing=unresolved(off)
check(#missing==0,"Keys shown with the story off are not in locale/en: "
  ..W.brief(missing))
local flat=W.flat(off)
local leaked=W.authored(flat)
check(#leaked==0,"Authored keys shown with the story off: "..W.brief(leaked))
-- Every quest title resolves to a technology name or a plain-title key.
local plain_count=0
for _,quest in ipairs(ctx.defs.quests) do
  local title=W.collect(ctx.defs.quest_title(quest))
  local chain_ok=#unresolved(title)==0
  check(chain_ok,"Quest title not defined with the story off: "..quest.id)
  for key in pairs(W.flat(title)) do
    if key:match("^journal%-plain%-title%.") then plain_count=plain_count+1 end
  end
end
check(plain_count>0,"No quest uses journal-plain-title")
-- A technology the quest names is the title; a quest without one has a plain key.
for _,quest in ipairs(ctx.defs.quests) do
  local plain=defined["journal-plain-title."..quest.id]
  local owns=quest.tech and not quest.boss and not quest.convergence
  check(owns~=plain,"journal-plain-title must exist exactly for quests with no "
    .."technology of their own: "..quest.id)
end

-- Story on.
story.configure(true)
local on=everything("razi-ops")
-- Authored text that does not exist yet; it needs a writer, not a key.
local STORY_GAPS={["journal-mood.salvage"]=true}
missing=unresolved(on)
for index=#missing,1,-1 do
  for gap in pairs(STORY_GAPS) do
    if missing[index]:find(gap,1,true) then table.remove(missing,index);break end
  end
end
check(#missing==0,"Keys shown with the story on are not in locale/en: "
  ..W.brief(missing))
check(W.flat(on)["journal-story.first-signal"],"The story walk showed no story text")
check(W.flat(on)["journal-ui.project-array-record-1"],
  "The Archive Array shows no recovered fragment with the story on")
story.configure(false)
print("Journal locale: every key shown resolves; none is authored while the story is off")
