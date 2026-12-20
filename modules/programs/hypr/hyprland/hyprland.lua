----------------
-- Programs
----------------
---@diagnostic disable-next-line: undefined-global
local hl = hl

require("custom.rules")

local terminal = "uwsm app -- ghostty"
local fileManager = "uwsm app -- dolphin"
local brightnessctl = "@brightnessctl@"
local mainMod = "SUPER"

----------------
-- Monitors
----------------
hl.monitor({
  output = "",
  mode = "preferred",
  position = "auto",
  scale = 1,
})

----------------
-- Autostart
----------------
hl.on("hyprland.start", function()
  hl.exec_cmd("hyprctl setcursor Bibata-Modern-Ice 24")
end)

----------------
-- Config
----------------
hl.config({
  input = {
    kb_layout = "us",
    kb_options = "korean:ralt_hangul",
  },

  decoration = {
    rounding = 12,
    blur = {
      enabled = true,
      size = 6,
      passes = 3,
    },
  },

  misc = {
    allow_session_lock_restore = true,
  },
})

----------------
-- Keybinds
----------------
hl.bind(mainMod .. " + Return", hl.dsp.exec_cmd(terminal))
hl.bind(mainMod .. " + Q", hl.dsp.window.close())
hl.bind(mainMod .. " + M", hl.dsp.exec_cmd("uwsm stop"))
hl.bind(mainMod .. " + Space", hl.dsp.exec_cmd("caelestia shell drawers toggle launcher"))
hl.bind(mainMod .. " + E", hl.dsp.exec_cmd(fileManager))
hl.bind(mainMod .. " + D", hl.dsp.exec_cmd("uwsm app -- ghostty -e yazi"))
hl.bind(mainMod .. " + V", hl.dsp.window.float({ action = "toggle" }))
hl.bind(
  mainMod .. " + L",
  hl.dsp.exec_cmd("uwsm app -- wlogout --buttons-per-row 3 --column-spacing 24 --row-spacing 24 --margin 260")
)
hl.bind(mainMod .. " + F", hl.dsp.window.fullscreen({ mode = "fullscreen", action = "toggle" }))
hl.bind(mainMod .. " + C", hl.dsp.window.move({ workspace = "special" }))
hl.bind(mainMod .. " + X", hl.dsp.workspace.toggle_special(""))
hl.bind(mainMod .. " + P", hl.dsp.window.pin())
hl.bind(mainMod .. " + A", hl.dsp.window.center())

-- Screenshot
hl.bind("Print", hl.dsp.exec_cmd("~/.local/bin/screenshot-area.sh"))
hl.bind("SHIFT + Print", hl.dsp.exec_cmd("~/.local/bin/screenshot-screen.sh"))
hl.bind(mainMod .. " + SHIFT + S", hl.dsp.exec_cmd("~/.local/bin/screenshot-area.sh"))
hl.bind(mainMod .. " + SHIFT + F", hl.dsp.exec_cmd("~/.local/bin/screenshot-screen.sh"))

-- Color picker
hl.bind(mainMod .. " + SHIFT + C", hl.dsp.exec_cmd("hyprpicker --autocopy"))

-- Switch workspace
for i = 1, 10 do
  local key = i % 10
  hl.bind(mainMod .. " + " .. key, hl.dsp.focus({ workspace = i }))
  hl.bind(mainMod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }))
end

hl.bind(mainMod .. " + Tab", hl.dsp.focus({ last = true }))

-- Scroll through existing workspaces
hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mainMod .. " + mouse_up", hl.dsp.focus({ workspace = "e-1" }))

-- Mouse binds
hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

----------------
-- Media / Brightness
----------------
hl.bind(
  "XF86AudioRaiseVolume",
  hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"),
  { locked = true, repeating = true }
)
hl.bind(
  "XF86AudioLowerVolume",
  hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),
  { locked = true, repeating = true }
)
hl.bind(
  "XF86AudioMute",
  hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),
  { locked = true, repeating = true }
)
hl.bind(
  "XF86AudioMicMute",
  hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"),
  { locked = true, repeating = true }
)
hl.bind(
  "XF86MonBrightnessUp",
  hl.dsp.exec_cmd(brightnessctl .. " -c backlight -e4 -n2 set +4320"),
  { locked = true, repeating = true }
)
hl.bind(
  "XF86MonBrightnessDown",
  hl.dsp.exec_cmd(brightnessctl .. " -c backlight -e4 -n2 set 4320-"),
  { locked = true, repeating = true }
)

hl.bind("XF86AudioNext", hl.dsp.exec_cmd("playerctl next"), { locked = true })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPlay", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPrev", hl.dsp.exec_cmd("playerctl previous"), { locked = true })

----------------
-- Window Rules
----------------
-- clawd-on-desk is a transparent Electron/XWayland window; keep it out of blur effects.
hl.window_rule({
  match = { class = "^(clawd-on-desk)$" },
  no_blur = true,
  border_size = 0,
})

hl.window_rule({
  name = "suppress-maximize-events",
  match = { class = ".*" },
  suppress_event = "maximize",
})

hl.window_rule({
  name = "fix-xwayland-drags",
  match = {
    class = "^$",
    title = "^$",
    xwayland = true,
    float = true,
    fullscreen = false,
    pin = false,
  },
  no_focus = true,
})

-- Dolphin
hl.window_rule({
  match = { class = "^(org.kde.dolphin)$" },
  opacity = "0.92 0.88",
})

hl.window_rule({
  match = { class = "^(org.kde.dolphin)$" },
  float = true,
  center = true,
})

hl.window_rule({
  name = "kakaotalk-float",
  match = { initial_class = "^steam_proton$", initial_title = "^KakaoTalk$" },
  float = true,
})

-- Chat windows share the main window's process, but their titles vary by chat.
local function isKakaoTalkWindow(window)
  if not window or window.initial_class ~= "steam_proton" or window.pid <= 0 then
    return false
  end

  for _, main in ipairs(hl.get_windows({ class = "steam_proton" })) do
    if main.initial_title == "KakaoTalk" and main.pid == window.pid then
      return true
    end
  end

  return false
end

hl.on("window.open", function(window)
  if window.initial_title ~= "KakaoTalk" and isKakaoTalkWindow(window) then
    hl.dispatch(hl.dsp.window.float({ window = window, action = "set" }))
  end
end)

hl.bind("Hangul", function()
  if not isKakaoTalkWindow(hl.get_active_window()) then
    return { ok = false }
  end

  hl.dispatch(hl.dsp.exec_cmd("fcitx5-remote -t"))
  return { ok = true }
end, { auto_consuming = true, description = "Toggle Korean input in KakaoTalk" })

-- Spotify
hl.window_rule({
  match = { class = "^(spotify)$" },
  opacity = "0.90 0.85",
})
