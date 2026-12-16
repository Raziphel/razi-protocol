-- Parts sharing a public M table must agree on its member names.
package.path="./?.lua;./?/init.lua;"..package.path
local function check(ok,message) if not ok then error(message,2) end end

local groups={
  journal={
    "scripts/journal/journal.lua",
    "scripts/journal/archive_view.lua",
    "scripts/journal/chapter_cover.lua",
    "scripts/journal/dossier.lua",
    "scripts/journal/gui_events.lua",
    "scripts/journal/navigator.lua",
    "scripts/journal/preferences.lua",
    "scripts/journal/quest_state.lua",
    "scripts/journal/reader_update.lua",
    "scripts/journal/refresh.lua",
    "scripts/journal/tracker.lua",
    "scripts/journal/window.lua"
  },
  projects={
    "scripts/journal/project_next.lua",
    "scripts/journal/project_state.lua",
    "scripts/journal/project_views.lua",
    "scripts/journal/projects.lua"
  },
  convergence={
    "scripts/convergence/convergence.lua",
    "scripts/convergence/panel.lua"
  }
}

local function validate(sources)
  local defined,referenced={},{}
  for _,source in ipairs(sources) do
    for name in source:gmatch("function%s+M%.([%a_][%w_]*)%s*%(") do
      defined[name]=true
    end
    for name in source:gmatch("M%.([%a_][%w_]*)%s*=%s*[^=]") do
      defined[name]=true
    end
    for name in source:gmatch("M%.([%a_][%w_]*)") do
      referenced[name]=true
    end
  end
  local missing={}
  for name in pairs(referenced) do
    if not defined[name] then missing[#missing+1]=name end
  end
  table.sort(missing)
  return missing
end

local broken=validate({"function M.public_name() end", "M.public_nam()"})
check(#broken==1 and broken[1]=="public_nam",
  "The shared API validator must detect an undefined member")

for group,files in pairs(groups) do
  local sources={}
  for _,path in ipairs(files) do
    local file=assert(io.open(path,"r"))
    sources[#sources+1]=file:read("*a")
    file:close()
  end
  local missing=validate(sources)
  check(#missing==0,group.." API references undefined member(s): "
    ..table.concat(missing,", "))
end
