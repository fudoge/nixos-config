local state_home = vim.env.XDG_STATE_HOME or vim.fs.joinpath(vim.env.HOME, ".local", "state")
local scheme_dir = vim.fs.joinpath(state_home, "caelestia")
local scheme_path = vim.fs.joinpath(scheme_dir, "scheme.json")
local groups = {
  WinSeparator = { "fg" },
  BufferLineBufferSelected = { "fg", "sp" },
  BufferLineIndicatorSelected = { "fg", "sp" },
  BufferLineTabSelected = { "fg", "sp" },
}
local original, resolved = {}, {}

local function update_accents()
  local accent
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
      accent = tonumber(primary, 16)
    end
  end

  for group, base in pairs(original) do
    local highlight = vim.deepcopy(accent and resolved[group] or base)
    -- Bufferline can define these as defaults when a colorscheme is loaded.
    highlight.default = nil
    if accent then
      for _, attribute in ipairs(groups[group]) do
        highlight[attribute] = accent
      end
    end
    vim.api.nvim_set_hl(0, group, highlight)
  end
  vim.cmd.redrawtabline()
end

local function capture_colorscheme()
  for group in pairs(groups) do
    local highlight = vim.api.nvim_get_hl(0, { name = group, create = false })
    original[group] = next(highlight) and highlight or nil
    resolved[group] = vim.api.nvim_get_hl(0, { name = group, link = false, create = false })
  end
  update_accents()
end

local augroup = vim.api.nvim_create_augroup("CaelestiaAccent", { clear = true })
vim.api.nvim_create_autocmd("ColorScheme", {
  group = augroup,
  callback = vim.schedule_wrap(capture_colorscheme),
})
capture_colorscheme()

-- Caelestia replaces scheme.json atomically, so watch its parent directory.
vim.fn.mkdir(scheme_dir, "p")
local watcher = assert(vim.uv.new_fs_event())
local started = watcher:start(scheme_dir, {}, vim.schedule_wrap(function(err, filename)
  if not err and (not filename or filename == "scheme.json") then
    update_accents()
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
