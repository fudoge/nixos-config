{
  config,
  lib,
  pkgs,
  ...
}: let
  stateHome = config.xdg.stateHome;
  zedThemeName = "Rosé Pine Moon (Caelestia)";
  rosePineMoon = pkgs.fetchurl {
    name = "zed-rose-pine-moon.json";
    url = "https://raw.githubusercontent.com/rose-pine/zed/1446d31a2eec6bee627883d523ec63ef5c78ec9b/themes/rose-pine-moon.json";
    hash = "sha256-97UMyOW3Dcjcru/Zvl7QfpKT+e0gT1gMllIMlYKRIEA=";
  };
  hyprAccent = ''dofile("${./thinkpad-caelestia-hypr.lua}")'';
  updateAccent = pkgs.writeShellApplication {
    name = "caelestia-desktop-accent";
    runtimeInputs = [pkgs.coreutils pkgs.hyprland pkgs.jq pkgs.systemd];
    text = ''
      state_home="''${XDG_STATE_HOME:-$HOME/.local/state}"
      config_home="''${XDG_CONFIG_HOME:-$HOME/.config}"
      scheme="$state_home/caelestia/scheme.json"

      write_if_changed() {
        local target="$1" content="$2" temporary
        changed=false
        if [[ -f "$target" && $(<"$target") == "$content" ]]; then
          return
        fi

        mkdir -p -- "$(dirname -- "$target")"
        temporary=$(mktemp -- "$target.XXXXXXXX")
        if ! printf '%s\n' "$content" > "$temporary" || ! mv -fT -- "$temporary" "$target"; then
          rm -f -- "$temporary"
          return 1
        fi
        changed=true
      }

      primary=""
      if [[ -f "$scheme" ]]; then
        primary=$(jq -er '
          if .name == "dynamic" then .colours.primary | strings | select(test("^[0-9a-fA-F]{6}$"))
          else "" end
        ' "$scheme") || exit 0
      fi

      setting=""
      if [[ -n "$primary" ]]; then
        setting="split-divider-color = #$primary"
      fi
      write_if_changed "$state_home/ghostty/caelestia-accent.conf" "$setting"
      divider_changed="$changed"

      tabs_css=$(cat <<EOF
      tabbar { background-color: #191724; }
      tabbar tabbox tab {
        background: transparent;
        box-shadow: none;
        color: #908caa;
        border-radius: 4px;
      }
      tabbar tabbox tab:hover { background-color: #26233a; }
      tabbar tabbox tab:selected {
        background-color: #26233a;
        box-shadow: inset 0 -2px #''${primary:-c4a7e7};
        color: #e0def4;
      }
      EOF
      )
      write_if_changed "$state_home/ghostty/caelestia-tabs.css" "$tabs_css"
      if [[ "$divider_changed" == true || "$changed" == true ]]; then
        # Reload the existing GTK instance without starting a new one.
        busctl --user --auto-start=no --timeout=3s call \
          com.mitchellh.ghostty /com/mitchellh/ghostty org.gtk.Actions Activate \
          'sava{sv}' reload-config 0 0 2>/dev/null || true
      fi

      write_if_changed "$state_home/hypr/caelestia-accent" "''${primary:-ffffff}"
      if [[ "$changed" == true ]]; then
        hyprctl --quiet eval ${lib.escapeShellArg hyprAccent} 2>/dev/null || true
      fi

      zed_theme=$(jq --arg name ${lib.escapeShellArg zedThemeName} --arg primary "$primary" '
        .name = $name
        | .themes = [.themes[] | select(.name == "Rosé Pine Moon") | .name = $name]
        | if $primary == "" then . else
            ("#" + $primary) as $accent
            | .themes[0].style |= (
                .["border.focused"] = $accent
                | .["border.selected"] = $accent
                | .["tab.active_background"] = ($accent + "45")
                | .["element.selected"] = ($accent + "3d")
                | .["panel.focused_border"] = ($accent + "b3")
                | .["pane.focused_border"] = ($accent + "b3")
                | .["status_bar.background"] = ($accent + "1f")
                | .players[0].selection = ($accent + "38")
              )
          end
      ' ${rosePineMoon})
      write_if_changed "$config_home/zed/themes/rose-pine-moon-caelestia.json" "$zed_theme"
    '';
  };
in {
  programs.ghostty.settings = {
    config-file = "?${stateHome}/ghostty/caelestia-accent.conf";
    app-notifications = "no-config-reload";
    gtk-custom-css = "?${stateHome}/ghostty/caelestia-tabs.css";
    gtk-toolbar-style = "flat";
    gtk-wide-tabs = false;
    window-theme = "ghostty";
  };

  programs.zed-editor.userSettings.theme.dark = lib.mkForce zedThemeName;
  wayland.windowManager.hyprland.extraConfig = lib.mkAfter hyprAccent;

  systemd.user.paths.caelestia-desktop-accent = {
    Unit.Description = "Watch the Caelestia palette for desktop accents";
    Path.PathChanged = "${stateHome}/caelestia/scheme.json";
    Install.WantedBy = ["default.target"];
  };

  systemd.user.services.caelestia-desktop-accent = {
    Unit = {
      Description = "Update Ghostty, Hyprland and Zed accents from Caelestia";
      After = ["caelestia-desktop-accent.path"];
    };
    Service = {
      Type = "oneshot";
      Environment = ["XDG_STATE_HOME=${stateHome}" "XDG_CONFIG_HOME=${config.xdg.configHome}"];
      ExecStart = "${updateAccent}/bin/caelestia-desktop-accent";
    };
    Install.WantedBy = ["default.target"];
  };

  xdg.configFile."nvf/after/plugin/caelestia-accent.lua".source = ./thinkpad-caelestia-accent.lua;
}
