local state_home = vim.env.XDG_STATE_HOME or vim.fs.joinpath(vim.env.HOME, ".local", "state")
local scheme_dir = vim.fs.joinpath(state_home, "caelestia")
local scheme_path = vim.fs.joinpath(scheme_dir, "scheme.json")
local group = "WinSeparator"
local original, resolved

local function update_separator()
  local highlight = original
  local file = io.open(scheme_path, "r")
  if file then
    local ok, scheme = pcall(vim.json.decode, file:read("*a"))
    file:close()
    if not ok or type(scheme) ~= "table" then
      return
    end

    if scheme.name == "dynamic" then
      local primary = type(scheme.colours) == "table" and scheme.colours.primary
      if type(primary) ~= "string" or not primary:match("^%x%x%x%x%x%x$") then
        return
      end
      highlight = vim.deepcopy(resolved)
      highlight.fg = tonumber(primary, 16)
    end
  end
  vim.api.nvim_set_hl(0, group, highlight)
end

local function capture_colorscheme()
  original = vim.api.nvim_get_hl(0, { name = group })
  resolved = vim.api.nvim_get_hl(0, { name = group, link = false })
  update_separator()
end

local augroup = vim.api.nvim_create_augroup("CaelestiaAccent", { clear = true })
vim.api.nvim_create_autocmd("ColorScheme", { group = augroup, callback = capture_colorscheme })
capture_colorscheme()

-- Caelestia replaces scheme.json atomically, so watch its parent directory.
vim.fn.mkdir(scheme_dir, "p")
local watcher = assert(vim.uv.new_fs_event())
local started = watcher:start(scheme_dir, {}, vim.schedule_wrap(function(err, filename)
  if not err and (not filename or filename == "scheme.json") then
    update_separator()
  end
end))
if started then
  vim.api.nvim_create_autocmd("VimLeavePre", {
    group = augroup,
    once = true,
    callback = function()
      watcher:close()
    end,
  })
else
  watcher:close()
end
