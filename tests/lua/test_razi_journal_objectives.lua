---@diagnostic disable: need-check-nil
-- Truthful, fully source-derived Mission Plan regression.
package.path="./?.lua;./?/init.lua;"..package.path
local function check(value,message) if not value then error(message,2) end end
local plans=require("scripts.journal.objectives")
local widgets=require("scripts.journal.widgets")
local required={
  {name="stone",localised_name="Stone science",researched=true},
  {name="steel",localised_name="Steel processing",researched=false},
}
local native={name="space-platform",localised_name="Space Platform",
  researched=false,enabled=true,prerequisites=required}
local state={first=true,second=false,secret=false}
local callbacks={
  available=function(id)return id~="gone" end,
  visible=function(id)return id~="secret" end,
  complete=function(id)return state[id] end,
  tech_for_quest=function(id)return id=="first" and "stone" or nil end,
  quest_for_tech=function(id)return id=="steel" and "steel" or nil end,
  current_research={name="space-platform"},research_progress=.38
}
local quest={id="platform",tech="space-platform",
  requires={"first","second","gone","secret"}}
local snapshot=plans.snapshot(quest,native,"active",callbacks)
check(snapshot.requirements==3 and snapshot.satisfied==1,
  "Installed campaign goals replace duplicate native research requirements")
check(#snapshot.rows==4 and snapshot.rows[#snapshot.rows].kind=="goal",
  "Final completion criterion must appear after all source requirements")
check(snapshot.rows[1].done and not snapshot.rows[2].done,
  "Real campaign prerequisite status should be carried through")
check(plans.caption(snapshot,snapshot.rows[3],widgets.L)[1]
  =="journal-ui.mission-step-research",
  "Native research prerequisites must keep their prerequisite wording")
check(plans.caption(snapshot,snapshot.rows[#snapshot.rows],widgets.L)[1]
  =="journal-ui.objective-discovery",
  "A research goal must be named separately from its prerequisites")
check(snapshot.next_step.id=="second",
  "The very next missing milestone must come first")
check(snapshot.research_percent==38,
  "Actual ongoing research progress should be shown")
local short=plans.visible_rows(snapshot,false,2)
check(#short==2 and not short[1].done and not short[2].done,
  "Collapsed checklists show unmet blockers rather than arbitrary achievements")
check(#plans.visible_rows(snapshot,true)==4,
  "Expanded checklist must not silently truncate required milestones")
local done=plans.snapshot(quest,
  {name="space-platform",researched=true,enabled=true,
   prerequisites={{name="steel",researched=true}}},
  "complete",callbacks)
check(done.finished and done.next_step~=nil,
  "Inconsistent fixture can still have unmet source campaign prerequisites")
check(done.research_percent==nil,
  "Completed technologies should not show a fictitious research countdown")
local boss=plans.snapshot({id="nexus-queen",boss="queen"},
  {name="boss-unlock",researched=true,prerequisites={}}, "active",{})
check(boss.kind=="boss" and boss.requirements==0 and
  boss.rows[#boss.rows].name[1]=="nexus-bosses.boss-queen",
  "Native Nexus victories must be the boss completion condition")
local cargo=plans.snapshot({id="stage-3",convergence="third"},
  {name="razi-convergence",researched=false,
   prerequisites={{name="unlocked",researched=false}},
   prototype={research_trigger={type="build-entity",entity="receiver"}}},"active",{})
check(cargo.kind=="delivery" and cargo.requirements==0,
  "Convergence mandates must not masquerade as technology research")
local cargo_text=plans.caption(cargo,cargo.rows[#cargo.rows],widgets.L)
check(cargo.goal_caption==nil and cargo_text[1]=="journal-ui.mission-step-delivery",
  "A delivery goal must not show the borrowed unlock technology's research trigger")
local final=plans.snapshot({id="victory",convergence="victory"},
 nil,"complete",{})
check(final.kind=="transmission" and final.finished,
  "Final transmission must be sourced from the real Convergence victory")
local world=plans.snapshot({id="sea",world="maraxsis"},native,"active",{})
check(world.kind=="discovery",
  "World discovery objectives must name research access, not fake travel")

local function trigger_plan(trigger)
  local technology={name="trigger-tech",localised_name="Trigger technology",
    researched=false,enabled=true,prerequisites={},prototype={research_trigger=trigger}}
  return plans.snapshot({id="trigger-quest",tech="trigger-tech"},technology,
    "active",{})
end
local craft=trigger_plan({type="craft-item",item={name="iron-gear-wheel"},count=10})
local craft_text=plans.caption(craft,craft.rows[#craft.rows],widgets.L)
check(craft_text[1]=="journal-ui.mission-trigger-craft-item"
  and craft_text[2]==10 and craft_text[3]=="[item=iron-gear-wheel]",
  "Craft triggers must show their required count and item icon")
local mined=trigger_plan({type="mine-entity",entities={"iron-ore"}})
local mine_text=plans.caption(mined,mined.rows[#mined.rows],widgets.L)
check(mine_text[1]=="journal-ui.mission-trigger-mine-entity"
  and mine_text[2]=="[entity=iron-ore]",
  "Mine triggers must name the mined entity")
local unnamed_mine=trigger_plan({type="mine-entity"})
local unnamed_mine_text=plans.caption(unnamed_mine,unnamed_mine.rows[#unnamed_mine.rows],widgets.L)
check(unnamed_mine_text[1]=="journal-ui.objective-discovery",
  "Mine triggers without an entity must use clear research goal wording")
local plain=trigger_plan(nil)
local plain_text=plans.caption(plain,plain.rows[#plain.rows],widgets.L)
check(plain_text[1]=="journal-ui.objective-discovery"
  and plain_text[2]=="Trigger technology",
  "Technologies without a trigger must use clear research goal wording")
local unknown=trigger_plan({type="future-trigger"})
local unknown_text=plans.caption(unknown,unknown.rows[#unknown.rows],widgets.L)
check(unknown_text[1]=="journal-ui.objective-discovery"
  and unknown_text[2]=="Trigger technology",
  "Unknown research triggers must use clear research goal wording")
local boss_goal=plans.snapshot({id="nexus-watcher",boss="watcher"},
  {name="nexus-whisper",researched=true,prerequisites={},
   prototype={research_trigger={type="build-entity",entity="shield-stabilizer-1"}}},"active",{})
local boss_goal_text=plans.caption(boss_goal,boss_goal.rows[#boss_goal.rows],widgets.L)
check(boss_goal_text[1]=="journal-ui.mission-step-boss"
  and boss_goal_text[2][1]=="nexus-bosses.boss-watcher",
  "A boss goal must name the boss, not the trigger of the technology that opens its circle")
print("Mission Plan snapshots, visibility, progress and native sources: OK")
