-- Read-only bridge to the source-owned Nexus Bosses progression.
-- Its remote snapshot is provided by the boss mod. One call per Journal view,
-- no polling, no boss entity scanning, and no mutation of the source's state.
local M={}
local failed_once={}

---@param method string
---@param err any
local function log_remote_failure_once(method,err)
  if failed_once[method] then return end
  failed_once[method]=true
  if type(log)=="function" then
    log("razi-protocol: nexus-bosses "..method.." failed: "..tostring(err))
  end
end

M.circles={
  {id="whisper",bosses={"arachnid-queen","watcher","rogue-spidertron"}},
  {id="chorus",bosses={"twin-maws","colossus","plague-hulk"}},
  {id="convergence",bosses={"storm-guardian","devourer","last-commander"}}
}
M.order={}
for _,circle in ipairs(M.circles) do
  for _,id in ipairs(circle.bosses) do
    M.order[#M.order+1]=id
  end
end
function M.snapshot(force)
  if not (force and remote and remote.interfaces
    and remote.interfaces["nexus-bosses"]
    and remote.interfaces["nexus-bosses"].get_state) then return nil end
  ---@diagnostic disable-next-line: param-type-mismatch
  local ok,snapshot=pcall(remote.call,"nexus-bosses","get_state")
  if not ok then log_remote_failure_once("get_state",snapshot) end
  if not ok or type(snapshot)~="table"
    or type(snapshot.defeated)~="table" then return nil end
  local defeated=snapshot.defeated[force.name] or {}
  if type(defeated)~="table" then return nil end
  local count=0
  for _,id in ipairs(M.order) do
    if defeated[id]==true then count=count+1 end
  end
  return {defeated=defeated,count=count,total=#M.order}
end
function M.defeated(snapshot,id)
  return snapshot and snapshot.defeated and snapshot.defeated[id]==true or false
end
function M.open_codex(player,id)
  if not (player and remote and remote.interfaces
    and remote.interfaces["nexus-bosses"]
    and remote.interfaces["nexus-bosses"].open_codex) then return false end
  -- Explicit player interaction only; the source mod renders its own Codex.
  ---@diagnostic disable-next-line: param-type-mismatch
  local ok,err=pcall(remote.call,"nexus-bosses","open_codex",player.index,id)
  if not ok then log_remote_failure_once("open_codex",err) end
  return ok
end
return M
