-- The route list of the Freight Desk picks the row the player sees, also when a new corridor opened meanwhile.
---@diagnostic disable: need-check-nil, assign-type-mismatch, redundant-parameter
package.path="./?.lua;./?/init.lua;"..package.path
local function check(ok,message) if not ok then error(message,2) end end
local network
package.loaded["scripts.compatibility.orbital-cannon.catapult_network"]={
  snapshot=function() return network end,
  researched=function(force,world) return force.technologies[world]==true end
}
package.loaded["scripts.journal.preferences"]=function(_index) return {view="projects",project="cargo"} end
package.loaded["scripts.journal.widgets"]={FRAME="frame"}
package.loaded["scripts.journal.project_style"]={L=function(key,...) return {"journal-ui."..key,...} end,HUES={}}
prototypes={item={["iron-plate"]={stack_size=100}}}
storage={}
local function corridor(target) return {id="nauvis-"..target,source="nauvis",target=target,state="researched"} end
local vulcanus,gleba=corridor("vulcanus"),corridor("gleba")
network={installed=true,enabled=true,entries={vulcanus}}
local player={valid=true,index=1,force={technologies={nauvis=true,vulcanus=true,gleba=true}},
  gui={screen={frame={valid=true}}},get_item_count=function() return 0 end}

local picker
local function node()
  local element={style={}}
  function element.add(spec)
    local child=node()
    for key,value in pairs(spec) do child[key]=value end
    child.valid=true
    if spec.name=="razi_cargo_route_picker" then picker=child end
    return child
  end
  return element
end
require("scripts.cargo.desk_view").render(node(),player,400,network)
check(picker and #picker.items==2,"The list must show both directions of the open corridor")

local gui=require("scripts.cargo.gui")
local draft=require("scripts.cargo.orders").store(1).draft
picker.selected_index=1
check(gui.selection_changed(player,picker) and draft.route=="nauvis>vulcanus","The first row is Nauvis to Vulcanus")

network={installed=true,enabled=true,entries={gleba,vulcanus}}
picker.selected_index=2
check(gui.selection_changed(player,picker),"The old list must stay usable")
check(draft.route=="vulcanus>nauvis","The second row must stay Vulcanus to Nauvis, got "..tostring(draft.route))

network={installed=true,enabled=true,entries={gleba}}
picker.selected_index=1
check(not gui.selection_changed(player,picker) and draft.route=="vulcanus>nauvis","A closed corridor must be refused")
picker.selected_index=0
check(gui.selection_changed(player,picker) and draft.route==nil,"No row clears the route")

picker.tags={razi_journal_action="cargo-route"}
picker.selected_index=2
check(gui.selection_changed(player,picker) and draft.route=="gleba>nauvis","A list left open by 3.8.3 must work after the update")
print("cargo route rows ok")
