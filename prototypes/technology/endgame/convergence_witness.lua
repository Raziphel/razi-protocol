-- Native-only witness milestone: no manufactured anchors or array core.
local M = {}
function M.data_final_fixes()
  local techs=data.raw.technology or {}
  local sync=techs["razi-convergence-synchronization"]
  local ignition=techs["razi-convergence-ignition"]
  if not (sync and ignition and sync.unit and sync.unit.ingredients)
    or techs["razi-convergence-witness-network"] then return false end
  local source=(data.raw.technology or {})["radar"] or sync
  local use_star_mapping = mods and mods["space-exploration-graphics"]
  local node={
    type="technology",name="razi-convergence-witness-network",
    localised_name={"technology-name.razi-convergence-witness-network"},
    localised_description={"technology-description.razi-convergence-witness-network"},
    prerequisites={"razi-convergence-synchronization"},
    unit=table.deepcopy(sync.unit),effects={},essential=true,
    order="zz[razi-convergence]-witness"
  }
  if use_star_mapping then
    node.icons = {
      {icon = "__space-exploration-graphics__/graphics/technology/long-range-star-mapping.png", icon_size = 128},
      {icon = "__base__/graphics/icons/radar.png", icon_size = 64, scale = 0.75, shift = {36, -36}},
    }
  else
    node.icon = source.icon or "__base__/graphics/technology/radar.png"
    node.icons = source.icons and table.deepcopy(source.icons) or nil
    node.icon_size = source.icon and (source.icon_size or 64) or 256
  end
  node.unit.count=3200
  node.unit.count_formula=nil
  data:extend({node})
  local dyson=require("prototypes.compatibility.slp-dyson-sphere-reworked-fork.calidus_dyson")
  dyson.safe_link("razi-convergence-ignition",node.name)
  return true
end
return M
