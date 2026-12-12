-- Guard the intentionally removed Journal implementation exports.
package.path="./?.lua;./?/init.lua;"..package.path
local function check(ok,message) if not ok then error(message,2) end end
local journal=require("scripts.journal.journal")
local briefs=require("scripts.journal.planet_briefs")

for _,name in ipairs({"chapter_theme","chapter_icon","TOP","TRACKER",
  "render_tracker"}) do
  check(journal[name]==nil,"Journal still exports implementation detail: "..name)
end
check(rawget(briefs,"charter_for_site")==nil,
  "Planet briefs still exports unused charter_for_site")
check(rawget(briefs,"related")==nil,
  "Planet briefs still exports unused related")
check(rawget(briefs,"charter_paths")==nil,
  "Planet briefs still exports unused charter_paths")
check(rawget(briefs,"charter_projects")==nil,
  "Planet briefs still exports unused charter_projects")
