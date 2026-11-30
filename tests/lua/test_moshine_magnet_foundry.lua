---@diagnostic disable: missing-fields, need-check-nil, inject-field
package.path="./?.lua;./?/init.lua;"..package.path
local function check(ok,message) if not ok then error(message,2) end end

local logs={}
rawset(_G,"log",function(line) logs[#logs+1]=line end)
local fix=require("prototypes.compatibility.Moshine.magnet_foundry")

local function world(options)
 options=options or {}
 logs={}
 rawset(_G,"mods",options.mods or {Moshine="1.0"})
 local technologies={
  foundry={prerequisites={}},
  ["moshine-tech-magnet"]={prerequisites=options.magnet_prerequisites or {}},
 }
 if options.foundry_prerequisites then
  technologies.foundry.prerequisites=options.foundry_prerequisites
 end
 if options.ancestor_prerequisites then
  technologies["moshine-magnet-base"]={prerequisites=options.ancestor_prerequisites}
  technologies["moshine-tech-magnet"].prerequisites={"moshine-magnet-base"}
 end
 rawset(_G,"data",{raw={
  recipe={magnet={categories=options.categories or {"electromagnetics"}}},
  technology=technologies,
 }})
 return data.raw
end

local function same(actual,expected)
 if #actual~=#expected then return false end
 for index,value in ipairs(expected) do
  if actual[index]~=value then return false end
 end
 return true
end

local raw=world()
fix.data_final_fixes()
check(same(raw.recipe.magnet.categories,{"metallurgy"}),
 "Moshine's magnet must move from electromagnetics to metallurgy")
check(same(raw.technology["moshine-tech-magnet"].prerequisites,{"foundry"}),
 "Moshine magnet technology must require the foundry")
check(#logs==2,"Each Moshine change must be logged")
fix.data_final_fixes()
check(#logs==2,"The fix must be idempotent")

raw=world({categories={"electromagnetics","ferrum-fabrication"}})
fix.data_final_fixes()
check(same(raw.recipe.magnet.categories,{"metallurgy","ferrum-fabrication"}),
 "Ferrum's additional category must remain on the magnet")

raw=world({categories={"crafting"},magnet_prerequisites={"foundry"}})
fix.data_final_fixes()
check(same(raw.recipe.magnet.categories,{"crafting"}),
 "A recipe without electromagnetics must remain unchanged")
check(#logs==0,"An unchanged recipe and existing foundry prerequisite need no log")

raw=world({ancestor_prerequisites={"foundry"}})
fix.data_final_fixes()
check(same(raw.technology["moshine-tech-magnet"].prerequisites,{"moshine-magnet-base"}),
 "An inherited foundry prerequisite must not be duplicated")
check(#logs==1,"Only the magnet category change should be logged")

raw=world({mods={}})
local categories={table.unpack(raw.recipe.magnet.categories)}
fix.data_final_fixes()
check(same(raw.recipe.magnet.categories,categories),"Without Moshine the recipe is untouched")
check(#logs==0,"Without Moshine nothing is logged")

print("PASS test_moshine_magnet_foundry")
