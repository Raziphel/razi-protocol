-- A location the Atlas places in a system takes the level of that system. The "black-hole" name rule is only
-- for locations without a system: Nuclear Steps' gargante-black-hole is in Nyxaris.
package.path="./?.lua;./?/init.lua;"..package.path
local function check(ok,message) if not ok then error(message,2) end end
local catalog=require("lib.galactic_catalog")
local difficulty=require("lib.difficulty.asteroids")

local function level_is(name,level)
  local got=difficulty.location_level(name)
  check(got==level,name.." should be level "..level..", got "..tostring(got))
end

check(catalog.system("gargante-black-hole")=="nyxaris","gargante-black-hole must be in Nyxaris")
level_is("gargante-black-hole",difficulty.location_level("sye-nyxaris"))
level_is("black-hole",10)
level_is("black-hole-approach",10)
check(catalog.system("unknown-black-hole")=="unassigned","unknown-black-hole must have no system")
level_is("unknown-black-hole",10)
