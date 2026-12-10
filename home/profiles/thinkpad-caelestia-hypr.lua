local state_home = os.getenv("XDG_STATE_HOME") or os.getenv("HOME") .. "/.local/state"
local file = io.open(state_home .. "/hypr/caelestia-accent", "r")
if file then
  local accent = file:read("*l")
  file:close()
  if accent and accent:match("^%x%x%x%x%x%x$") then
    hl.config({ ["general.col.active_border"] = "rgb(" .. accent .. ")" })
  end
end
