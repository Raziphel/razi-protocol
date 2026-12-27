---@diagnostic disable: need-check-nil, undefined-field, assign-type-mismatch
-- Native Journal GUI regression without running Factorio or changing game state.
-- The mock tests column widths, wrapped captions, hidden scrollbar chrome
-- and navigation callbacks. Full visual rendering still needs a game test.
package.path="./?.lua;./?/init.lua;"..package.path
local function check(ok,message) if not ok then error(message,2) end end
local journal=require("scripts.journal.journal")
local render_tracker=require("scripts.journal.tracker")
local widgets=require("scripts.journal.widgets")
local defs=require("scripts.journal.data")
local themes=require("scripts.journal.themes")
local created={}
-- The real Factorio GUI throws if a FrameStyle receives FlowStyle spacing.
-- Keep the mock strict enough to catch this regression before game startup.
local function gui_style(kind)
  local style={}
  if kind=="frame" then
    setmetatable(style,{__newindex=function(target,key,value)
      check(key~="horizontal_spacing" and key~="vertical_spacing",
        "Flow-only spacing applied to a Factorio frame: "..key)
      rawset(target,key,value)
    end})
  end
  return style
end
local function node(spec)
  ---@type any[]
  local children={}
  local element={valid=true,type=spec.type,name=spec.name,tags=spec.tags,
    caption=spec.caption,tooltip=spec.tooltip,
    selected_index=spec.selected_index,items=spec.items,
    sprite=spec.sprite,resize_to_sprite=spec.resize_to_sprite,
    text=spec.text,
    horizontal_scroll_policy=spec.horizontal_scroll_policy,
    vertical_scroll_policy=spec.vertical_scroll_policy,
    style=gui_style(spec.type),children=children}
  created[#created+1]=element
  function element.add(child)
    local item=node(child)
    element.children[#element.children+1]=item
    if item.name then element[item.name]=item end
    return item
  end
  function element.clear()
    element.children={}
    for _,child in ipairs(created) do
      if child.name then element[child.name]=nil end
    end
  end
  function element.destroy() element.valid=false end
  function element.scroll_to_element(target)
    check(target.valid,"Cannot scroll to destroyed quest")
    element.scrolled_to=target
  end
  -- LuaGuiElement has no scroll offset to read or write.
  return setmetatable(element,{
    __index=function(_,key)
      check(key~="vertical_scroll_position",
        "LuaGuiElement has no vertical_scroll_position")
    end,
    __newindex=function(target,key,value)
      check(key~="vertical_scroll_position",
        "LuaGuiElement has no vertical_scroll_position")
      rawset(target,key,value)
    end
  })
end
local force={name="player",index=1,technologies={}}
rawset(_G,"helpers",{is_valid_sprite_path=function() return true end})
local unique_icons,unique_colors={},{}
local count=0
for _,chapter in ipairs(defs.chapters) do
  local theme=themes.get(chapter.id)
  local image=themes.icon(chapter.id)
  check(theme and theme.primary and theme.soft,
    "Missing chapter palette for "..chapter.id)
  check(image and not unique_icons[image],
    "Chapter sigil is absent or duplicated: "..chapter.id)
  unique_icons[image]=true
  local key=theme.primary.r.."/"..theme.primary.g.."/"..theme.primary.b
  check(not unique_colors[key],
    "Chapter color is duplicated: "..chapter.id)
  unique_colors[key]=true
  count=count+1
end
check(count==19,"Every campaign chapter needs unique color and artwork")
local original_sprite_check=helpers.is_valid_sprite_path
helpers.is_valid_sprite_path=function() return false end -- luacheck: ignore 122
check(themes.icon("solaris")=="razi-journal-book-icon",
  "Removed mod artwork must fall back to the Codex emblem")
helpers.is_valid_sprite_path=original_sprite_check -- luacheck: ignore 122
rawset(_G,"prototypes",{
 entity={},
 item={
   bioflux={localised_name="Bioflux"},
   ["kr-rare-metals"]={localised_name="Rare metals"},
   ["automation-science-pack"]={localised_name="Automation science"},
   ["assembling-machine-1"]={localised_name="Assembler",
     place_result={name="assembling-machine-1",localised_name="Assembler"}}},
 recipe={
   ["razi-bio-rare-metal-casting"]={localised_name="Imported rare metals",
     ingredients={{type="item",name="bioflux",amount=2}},
     products={{type="item",name="kr-rare-metals",amount=4}}},
   ["assembling-machine-1"]={localised_name="Assembler",
     products={{type="item",name="assembling-machine-1"}}}}
})
for _,quest in ipairs(defs.quests) do
  if quest.tech then
    force.technologies[quest.tech]={
      name=quest.tech,researched=false,enabled=true,
      localised_name=quest.tech,prerequisites={},
      prototype={hidden=false,effects={}}
    }
  end
end
force.technologies.automation.prototype.effects={
  {type="unlock-recipe",recipe="assembling-machine-1"}}
force.technologies["razi-bio-rare-metal-casting"].prototype.effects={
  {type="unlock-recipe",recipe="razi-bio-rare-metal-casting"}}
force.technologies.automation.research_unit_ingredients={
  {name="automation-science-pack",amount=1}}
local player={valid=true,index=1,force=force,
  display_resolution={width=1920,height=1080},
  display_scale=1.25,
  gui={screen={},left={},top={}}}
local root=node{type="frame",name=journal.FRAME}
player.gui.screen[journal.FRAME]=root
rawset(_G,"storage",{})
rawset(_G,"game",{
  connected_players={player},forces={player=force},
  get_player=function(id) if id==1 then return player end end
})
-- Persistent GUI updates must be inspected through the live widget tree,
-- not only the latest allocation batch. Old tests assumed frame.clear()
-- recreated every widget and therefore missed valid retained controls.
local function live_elements()
  local found={}
  local function visit(parent)
    for _,child in ipairs(parent.children) do
      found[#found+1]=child
      visit(child)
    end
  end
  visit(root)
  return found
end
local function assert_panes()
  local count=0 -- luacheck: ignore 431
  for _,element in ipairs(live_elements()) do
    if element.type=="scroll-pane" then
      count=count+1
      check(element.horizontal_scroll_policy=="never",
        "One of the reader's scroll panes still has a horizontal bar")
      check(element.vertical_scroll_policy==(element.name=="razi_journal_navigation"
        and "auto" or "dont-show-but-allow-scrolling"),
        "Only the chapter index should display native scrollbar chrome")
      check(element.style.width and element.style.width>100,
        "Scroll pane missing explicit width")
    end
  end
  return count
end
-- The fixture has no prerequisite links, so guidance would rank a far
-- frontier quest first. Start on the Nauvis opening the assertions describe.
storage.razi_expedition_journal={[1]={selected="first-signal",chapter="calidus"}}
journal.draw(player)
local wide=journal.layout(player.display_resolution,player.display_scale)
check(wide.width>960,"The redesigned window was not enlarged")
check(root.style.width==wide.width,"Frame width ignores resolution")
check(assert_panes()==2,"Quest view needs only navigator and reader panes")
local sprites={}
for _,entry in ipairs(live_elements()) do
  if entry.sprite then sprites[entry.sprite]=true end
end
check(sprites["technology/automation"],"Native research art is missing")
check(sprites[themes.icon("calidus")],
  "Navigator must show the chapter insignia")
local nauvis_acts={}
for _,entry in ipairs(live_elements()) do
  local phase=entry.name and entry.name:match("^razi_journal_act_calidus_(.+)$")
  if phase then nauvis_acts[phase]=entry end
end
for _,phase in ipairs({"machines","growth","chemistry","departure"}) do
  check(nauvis_acts[phase],
    "The Nauvis chapter rail lost its act divider: "..phase)
end
-- Native sprite art can be larger than the requested GUI box. All Codex
-- widgets must ignore intrinsic dimensions, even on heavily modded packs.
local roles=require("scripts.journal.icons")
local icon_count=0
for _,entry in ipairs(live_elements()) do
  if entry.sprite then
    local width=entry.style.size or entry.style.width
    local height=entry.style.size or entry.style.height
    check(type(width)=="number" and type(height)=="number"
      and width==height and width<=36,
      "Oversized or unbounded Codex sprite: "..tostring(entry.sprite))
    if entry.type=="sprite" then
      check(entry.resize_to_sprite==false,
        "Natural-size sprite expansion was not disabled")
      check(entry.style.stretch_image_to_widget_size==true,
        "Source image not fitted to the icon box")
    end
    icon_count=icon_count+1
  end
end
check(icon_count>=4 and roles.size("quest_hero")==36
  and roles.size("quest_row")==20 and roles.size("gallery")==28,
  "Codex icon sizing policy is missing")
local top_priority,parallel=0,0
for _,entry in ipairs(live_elements()) do
  if entry.tags and entry.tags.razi_journal_action=="guidance-select" then
    local q=defs.by_id[entry.tags.id]
    check(q and entry.type=="label",
      "Recommended missions must be clickable real Codex objectives")
    top_priority=top_priority+1
    if q.chapter~="calidus" then parallel=parallel+1 end
  end
end
check(top_priority>=1,
  "Navigator must show at least one genuine research-ready priority")
local selected_quest_paper,readiness_bar=0,0
for _,entry in ipairs(live_elements()) do
  if entry.type=="flow"
    and entry.name=="razi_journal_item_"..(journal.preferences(1).selected or "") then
    selected_quest_paper=selected_quest_paper+1
  end
  if entry.type=="progressbar" and entry.style.height==5 then
    readiness_bar=readiness_bar+1
  end
end
check(selected_quest_paper==1,
  "Selected objective must exist once in the persistent chapter index")
local tinted=0
for _,entry in ipairs(live_elements()) do
  if entry.type=="progressbar" and entry.style.color then
    tinted=tinted+1
  end
end
check(tinted>=2,"Chapter and progress meters should be color themed")
check(journal.matches_query(defs.by_id["first-signal"],"automation"),
  "Search must match native technology")
check(not journal.matches_query(defs.by_id["first-signal"],"maraxsis"),
  "Search must exclude unrelated technologies")
local search_field
for _,entry in ipairs(live_elements()) do
  if entry.name=="razi_journal_search" then search_field=entry end
end
check(search_field,"Live search input is missing")
search_field.text="automation"
journal.text_changed({player_index=1,element=search_field})
check(journal.preferences(1).query=="automation",
  "Typed search should persist in existing player preferences")
local selected_before_empty=journal.preferences(1).selected
search_field.text="no-such-technology"
journal.text_changed({player_index=1,element=search_field})
local function has_no_results(parent)
  if parent.caption and parent.caption[1]=="journal-ui.nothing-found" then
    return true
  end
  for _,child in ipairs(parent.children or {}) do
    if has_no_results(child) then return true end
  end
  return false
end
local empty_reader=has_no_results(
  root["razi_journal_content"]["razi_journal_reader_host"])
check(empty_reader,"An empty search must replace the stale reader with no-results text")
check(journal.preferences(1).selected==selected_before_empty,
  "An empty search must preserve the saved selection")
journal.draw(player)
check(has_no_results(root["razi_journal_content"]["razi_journal_reader_host"]),
  "A full redraw must keep the empty-search reader instead of showing the old quest")
search_field.text="automation"
journal.text_changed({player_index=1,element=search_field})
check(journal.preferences(1).selected==selected_before_empty,
  "Fixing the search must select the same milestone again")
check(not has_no_results(root["razi_journal_content"]["razi_journal_reader_host"]),
  "Fixing the search must replace the no-results text with the milestone")
journal.preferences(1).query=""
created={}
journal.draw(player)
-- A real chapter briefing must open in the same reader, keep two hidden
-- wheel-scrolling panes, and let a player continue to source milestones.
local cover_link
for _,element in ipairs(live_elements()) do
  if element.tags and element.tags.razi_journal_action=="chapter-dossier"
    and element.tags.id=="calidus" then cover_link=element;break end
end
check(cover_link,"Chapter index is missing the briefing navigation")
created={}
journal.gui_click({player_index=1,element=cover_link})
check(journal.preferences(1).chapter_cover==true,
  "Opening a chapter briefing must be saved as a UI-only preference")
check(assert_panes()==2,
  "Chapter briefing should reuse one navigator and one scrollable reader")
local chapter_reading,cover_title,open_milestone
for _,element in ipairs(live_elements()) do
  if element.name=="razi_journal_chapter_reading" then
    chapter_reading=element
  elseif type(element.caption)=="table"
    and element.caption[1]=="journal-chapter.calidus" then
    cover_title=element
  end
  if element.tags and element.tags.razi_journal_action=="chapter-continue" then
    open_milestone=element
  end
end
check(chapter_reading and cover_title and open_milestone,
  "Chapter briefing needs the actual chapter, scrollable story and next entry")
created={}
journal.gui_click({player_index=1,element=open_milestone})
check(not journal.preferences(1).chapter_cover
  and journal.preferences(1).selected==open_milestone.tags.id,
  "Continue must open an actual source-backed milestone dossier")
-- The actionable ready count switches to Quests and the genuine Ready
-- filter, rather than showing an inert cosmetic number.
local ready_jump
for _,element in ipairs(live_elements()) do
  if element.tags and element.tags.razi_journal_action=="filter-ready" then
    ready_jump=element;break
  end
end
check(ready_jump~=nil,"Ready progress should be directly actionable")
local ready_preferences=journal.preferences(1)
local hidden_active
for _,quest in ipairs(defs.quests) do
  if quest.id~="first-signal" and journal.state(force,quest)=="active" then
    hidden_active=quest
    break
  end
end
check(hidden_active,"Fixture needs an active objective beyond onboarding")
local original_next_quest=journal.next_quest
local original_journal_visible=journal.journal_visible
journal.next_quest=function() return hidden_active end
journal.journal_visible=function(current_force,quest,context,known_state)
  if quest==hidden_active then return false end
  return original_journal_visible(current_force,quest,context,known_state)
end
ready_preferences.view="projects"
ready_preferences.selected="first-signal"
ready_preferences.chapter_cover=true
journal.gui_click({player_index=1,element=ready_jump})
journal.next_quest=original_next_quest
journal.journal_visible=original_journal_visible
check(ready_preferences.view=="quests"
  and ready_preferences.filter=="ready"
  and ready_preferences.selected
  and journal.state(force,defs.by_id[ready_preferences.selected])=="active",
  "Header Ready count must open a real ready quest")
check(not ready_preferences.chapter_cover,
  "Header Ready count must close a chapter briefing")
check(ready_preferences.selected~=hidden_active.id,
  "Header Ready count must not select an objective hidden from the Journal")
journal.preferences(1).filter="all"
journal.preferences(1).selected="alliance-bio-metals"
journal.preferences(1).chapter="alliances"
created={}
journal.draw(player)
local industry_sprites={}
for _,entry in ipairs(live_elements()) do
  if entry.sprite then industry_sprites[entry.sprite]=true end
end
check(industry_sprites[themes.icon("alliances")],
  "Industrial chapter must display its own identity")
check(industry_sprites["item/bioflux"] and industry_sprites["item/kr-rare-metals"],
  "Factory research should illustrate real recipe imports and outputs")
check(journal.matches_query(defs.by_id["alliance-bio-metals"],"vulcanus"),
  "Search should find suggested production worlds")
-- Recommendation actions are visible even when an old save had a stale
-- search and completion filter selected. Jumping clears only UI filters.
journal.preferences(1).filter="done"
journal.preferences(1).query="no-such-technology"
created={}
journal.draw(player)
local recommendation
for _,entry in ipairs(live_elements()) do
  if entry.tags and entry.tags.razi_journal_action=="guidance-select" then
    recommendation=entry
    break
  end
end
check(recommendation,"Recommendations must remain visible with stale filters")
local chosen_id=recommendation.tags.id
journal.gui_click({player_index=1,element=recommendation})
check(journal.preferences(1).selected==chosen_id
  and journal.preferences(1).chapter==defs.by_id[chosen_id].chapter
  and journal.preferences(1).filter=="all"
  and journal.preferences(1).query=="",
  "Selecting a recommendation must open its genuine chapter and quest")
journal.preferences(1).selected="first-signal"
journal.preferences(1).chapter="calidus"
created={}
journal.draw(player)
local picker
local selector
for _,element in ipairs(live_elements()) do
  if element.name=="razi_journal_chapter_picker" then picker=element end
  if element.tags and element.tags.razi_journal_action=="select"
    and (element.type=="button" or element.type=="sprite-button") then selector=element end
end
check(picker and picker.items and #picker.items==#defs.chapters and picker.selected_index,
  "The chapter jump dropdown is absent")
check(selector and selector.tags.id,
  "Wrapped quest rows require a guaranteed clickable button")
picker.selected_index=3
created={}
journal.selection_changed({player_index=1,element=picker})
check(journal.preferences(1).chapter=="nyxaris",
  "Jumping to a chapter did not navigate the index")
check(journal.preferences(1).selected~=nil,
  "Chapter jump must select a visible objective")
created={}
-- The Archive tab belongs to the story; test it with the story on.
require("lib.story").configure(true)
journal.preferences(1).view="archive"
force.technologies.automation.researched=true
journal.draw(player)
check(assert_panes()==2,
  "Archive navigation and reading should also hide both scrollbars")
require("lib.story").configure(false)
journal.preferences(1).view="quests"
for _,size in ipairs({
  {width=1920,height=1080,scale=1},
  {width=1920,height=1080,scale=1.25},
  {width=1600,height=900,scale=1.5},
  {width=1280,height=720,scale=1},
  {width=1024,height=768,scale=1}
}) do
  local d=journal.layout(size,size.scale)
  check(d.reader+d.rail+43==d.width,
    "Columns must fit within their window at every UI scale")
  check(d.reader>=190,"Story pane too narrow for readable content")
  check(d.body<d.height,"Reader must leave space for toolbar and header")
end
-- Cross-navigation selects an existing quest without changing researched
-- technologies or rebuilding the saved campaign milestone IDs.
check(not journal.open_quest(player,"quest-does-not-exist"),
  "Unknown Codex milestones must be rejected")
created={}
check(journal.open_quest(player,"precision-matrix"),
  "Existing industrial milestones should open by exact quest ID")
check(journal.preferences(1).selected=="precision-matrix"
  and journal.preferences(1).chapter=="network"
  and journal.preferences(1).view=="quests"
  and journal.preferences(1).query=="",
  "Quest link must select the exact milestone and clear stale filters")
for _,entry in ipairs(live_elements()) do
  check(not (entry.tags and entry.tags.razi_journal_action=="open-cargo"),
    "The Journal has no Cargo Network link")
end
local linked,mission,finish=0,false,false
for _,entry in ipairs(live_elements()) do
  if entry.tags and entry.tags.razi_journal_action=="guidance-select"
    and (entry.tags.id=="fulgora" or entry.tags.id=="moshine")
    and entry.tooltip and entry.tooltip[1]=="journal-ui.open-prerequisite" then
    linked=linked+1
  end
  if entry.name=="razi_journal_mission_plan" then mission=true end
  if entry.caption and type(entry.caption)=="table"
    and entry.caption[1]=="journal-ui.mission-finish-line" then
    finish=true
  end
end
check(linked>=1 and mission and finish,
  "Quest dossier needs a source-backed mission and clickable next blockers")

-- A narrow effective GUI must NOT show two unreadably compressed
-- columns. Returning to the Index should bring the selected row into view,
-- and selecting a milestone should reopen the full-width dossier.
player.display_resolution={width=1024,height=768}
player.display_scale=1.5
journal.preferences(1).view="quests"
journal.preferences(1).selected="first-signal"
journal.preferences(1).chapter="calidus"
journal.preferences(1).compact_index_open=false
journal.draw(player)
local narrow=journal.layout(player.display_resolution,player.display_scale)
check(narrow.single_column and narrow.width<740,
  "Small effective screens must use the single-column reader")
local function panels()
  local body=root["razi_journal_content"]
  check(body,"Narrow Journal must retain its live body")
  return body["razi_journal_navigation_panel"],
    body["razi_journal_reader_host"]
end
local nav,reader=panels()
check(nav.visible==false and reader.visible==true,
  "Reader should be full width by default on a narrow screen")
check(reader.style.width==narrow.width-43,
  "The narrow dossier should get the actual available width")
local switch
for _,element in ipairs(live_elements()) do
  if element.tags and element.tags.razi_journal_action=="compact-index" then
    switch=element;break
  end
end
check(switch,"Narrow screens must have a usable Index / Read switch")
journal.gui_click({player_index=1,element=switch})
nav,reader=panels()
check(nav.visible==true and reader.visible==false,
  "Index mode must hide the dossier, not squeeze it beside the rail")
local scroller=nav["razi_journal_navigation"]
check(scroller,"The same scrollable chapter index should still be available")
journal.gui_click({player_index=1,element=switch})
nav,reader=panels()
check(not nav.visible and reader.visible,
  "Leaving Index must reopen the reading page")
journal.gui_click({player_index=1,element=switch})
nav,reader=panels()
check(nav.visible and not reader.visible
  and nav["razi_journal_navigation"].scrolled_to,
  "Returning to Index must scroll the selected row into view")
local chosen
for _,element in ipairs(live_elements()) do
  if element.tags and element.tags.razi_journal_action=="select"
    and element.tags.id=="first-signal" then chosen=element;break end
end
check(chosen,"The compact index must retain real selectable milestones")
journal.gui_click({player_index=1,element=chosen})
nav,reader=panels()
check(not nav.visible and reader.visible
  and journal.preferences(1).compact_index_open==false,
  "Selecting a milestone should immediately reopen the full-width dossier")
check(reader.children[1] and reader.children[1].style.width==narrow.width-43,
  "After an in-place selection, the full-width dossier must stay responsive")
-- A rich-text sprite in a button caption keeps the font's line height, and a button under tool_button's 28 px clips
-- it (fac-bug-reports 13.11.2026). The status marks of quest rows and chapter heads are sprite-buttons.
local mark_buttons=0
for _,element in ipairs(live_elements()) do
  if element.type=="button" and type(element.caption)=="string" and element.caption:find("[img=",1,true) then
    check((element.style.width or 28)>=28 and (element.style.height or 28)>=28,
      "A status mark in the caption of a button under 28 px is clipped: "..tostring(element.name))
  end
  if element.name=="razi_journal_item_control" or element.name=="razi_journal_chapter_toggle" then
    check(element.type=="sprite-button" and type(element.sprite)=="string"
      and not element.sprite:find("[",1,true),
      "A small status mark must be the sprite of a sprite-button: "..element.name)
    mark_buttons=mark_buttons+1
  end
end
check(mark_buttons>0,"No quest row or chapter head status button was drawn: the check tests nothing")
local tracker_preferences=journal.preferences(1)
tracker_preferences.tracker=true
tracker_preferences.pinned="first-signal"
force.technologies.automation.researched=false
player.gui.left=node{type="flow",name="player-left"}
render_tracker(player)
local tracker=player.gui.left[widgets.TRACKER]
local tracker_percent=tracker
  and tracker["razi_journal_tracker_research_percent"]
check(tracker_percent and not tracker_percent.visible,
  "The tracker must allocate a hidden research label before research starts")
force.current_research=force.technologies.automation
force.research_progress=.12
journal.refresh_research_visible()
check(tracker_percent.visible and tracker_percent.caption[1]
  =="journal-ui.mission-research-progress"
  and tracker_percent.caption[2]=="12",
  "The tracker must show progress when its goal research starts")
force.research_progress=.61
journal.refresh_research_visible()
check(tracker_percent.caption[2]=="61",
  "The tracker research percentage must stay current")
force.current_research=nil
journal.refresh_research_visible()
check(not tracker_percent.visible,
  "The tracker research label must hide when its goal research ends")
force.technologies.automation.researched=true
journal.on_research({research={name="automation",force=force}})
check(storage.razi_journal_pending_forces.player,
  "Finishing a journal goal must queue the existing debounced refresh")
journal.flush_research_refreshes()
local live_tracker=player.gui.left[widgets.TRACKER]
---@type any[]
local tracker_children=live_tracker.children
local tracker_done=false
for _,element in ipairs(tracker_children) do
  if element.caption and element.caption[1]=="journal-ui.tracker-done" then
    tracker_done=true
  end
end
check(tracker_done,"Research completion must refresh the pinned tracker")
local reader_done=false
for _,element in ipairs(live_elements()) do
  if element.caption and element.caption[1]=="journal-ui.mission-complete" then
    reader_done=true
  end
end
check(reader_done,"Research completion must refresh the open Journal reader")
tracker_preferences.view="projects"
tracker_preferences.chapter="umbra"
tracker_preferences.chapter_cover=true
tracker_preferences.filter="done"
tracker_preferences.query="stale filter"
local tracker_heading
for _,element in ipairs(tracker_children) do
  for _,child in ipairs(element.children or {}) do
    if child.tags and child.tags.razi_journal_action=="tracker-open" then
      tracker_heading=child
    end
  end
end
check(tracker_heading,"The pinned tracker must expose its clickable heading")
journal.gui_click({player_index=1,element=tracker_heading})
check(tracker_preferences.view=="quests"
  and tracker_preferences.selected=="first-signal"
  and tracker_preferences.chapter=="calidus"
  and not tracker_preferences.chapter_cover
  and tracker_preferences.filter=="all" and tracker_preferences.query=="",
  "The tracker heading must open its pinned quest with navigation filters cleared")
print("Journal GUI: adaptive single-column mission reader, selected row in view and source-linked actions passed")

-- The window opens in the middle of the screen at every interface scale: its
-- location is in screen pixels, its size is not.
for _,case in ipairs({{1920,1080,1},{2560,1440,1.5},{3840,2160,2}}) do
  local screen={}
  local spot={valid=true,index=2,force=force,display_scale=case[3],
    display_resolution={width=case[1],height=case[2]},gui={screen=screen,left={},top={}}}
  function screen.add(spec)
    local frame=node(spec)
    screen[spec.name]=frame
    return frame
  end
  journal.open(spot)
  local frame=screen[journal.FRAME]
  local size=journal.layout(spot.display_resolution,spot.display_scale)
  local right=case[1]-frame.location.x-size.width*case[3]
  local bottom=case[2]-frame.location.y-size.height*case[3]
  check(math.abs(right-frame.location.x)<=1,"The journal is off the middle at scale "..case[3])
  check(math.abs(bottom-frame.location.y)<=1,"The journal is too high at scale "..case[3])
end

-- The buttons under a quest follow the list, also after the chapter is folded.
do
  local pref=journal.preferences(1)
  local context=journal.context(force,player)
  local listed
  for _,chapter in ipairs(defs.chapters) do
    local quests=journal.view_status(force,context).chapters[chapter.id].quests
    if #quests>=3 then listed=quests;break end
  end
  local function press(action)
    journal.gui_click({player_index=1,element={valid=true,
      tags={razi_journal_action=action}}})
  end
  pref.view="quests"
  pref.filter="all"
  pref.query=""
  pref.selected=listed[1].id
  pref.chapter=false
  press("next-in-chapter")
  check(pref.selected==listed[2].id,"Next must work while the chapter is folded")
  press("next-in-chapter")
  check(pref.selected==listed[3].id,"Next must follow the order of the list")
  press("previous-in-chapter")
  check(pref.selected==listed[2].id,"Previous must follow the order of the list")
  pref.query=listed[2].id
  press("next-in-chapter")
  local names=require("scripts.journal.search_names").names(1)
  for _,quest in ipairs(listed or {}) do
    if quest.id==pref.selected then
      check(require("scripts.journal.quest_state").matches_query(quest,pref.query,names),
        "Next must stay among the quests that the search found")
    end
  end
  pref.query=""
end
