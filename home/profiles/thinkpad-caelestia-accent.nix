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
  kvantum = "${pkgs.rose-pine-kvantum}/share/Kvantum/themes/rose-pine-iris";
  kdeScheme = ../../modules/programs/kde/RosePine.colors;
  dolphinConfig = builtins.readFile ../../modules/programs/kde/dolphinrc;
  ghosttyShader = ../../modules/programs/terminals/ghostty/shaders/cursor_frozen.glsl;
  ghosttyShaderVersion = builtins.substring 0 8 (builtins.hashFile "sha256" ghosttyShader);
  spotifyAccent = "${stateHome}/caelestia/spotify-accent.json";
  wlogoutButtons = ["lock" "logout" "suspend" "hibernate" "reboot" "shutdown"];
  wlogoutIcons = pkgs.runCommand "wlogout-symbolic-icons" {nativeBuildInputs = [pkgs.imagemagick];} ''
    mkdir -p "$out"
    for icon in ${lib.concatStringsSep " " wlogoutButtons}; do
      magick "${config.programs.wlogout.package}/share/wlogout/icons/$icon.png" \
        -channel RGB -evaluate set 0 +channel "PNG32:$out/$icon.symbolic.png"
    done
  '';
  wlogoutIconCss =
    lib.concatMapStringsSep "\n" (name: ''
      window button#${name} {
        background-image: -gtk-recolor(url("${wlogoutIcons}/${name}.symbolic.png"));
      }
    '')
    wlogoutButtons;
  hyprAccent = ''dofile("${./thinkpad-caelestia-hypr.lua}")'';
  updateAccent = pkgs.writeShellApplication {
    name = "caelestia-desktop-accent";
    runtimeInputs = [pkgs.coreutils pkgs.gnugrep pkgs.gnused pkgs.hyprland pkgs.jq pkgs.systemd];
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

      rgb_csv() {
        local hex="$1"
        printf '%d,%d,%d' "$((16#''${hex:0:2}))" "$((16#''${hex:2:2}))" "$((16#''${hex:4:2}))"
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
        # Ghostty reloads a custom shader only when its path changes.
        shader="$state_home/ghostty/shaders/${ghosttyShaderVersion}-$primary.glsl"
        red=$((16#''${primary:0:2}))
        green=$((16#''${primary:2:2}))
        blue=$((16#''${primary:4:2}))
        shader_source=$(sed \
          -e "s/^const vec4 TRAIL_COLOR = .*/const vec4 TRAIL_COLOR = vec4(vec3($red.0, $green.0, $blue.0) \/ 255.0, 1.0);/" \
          -e 's/^const vec4 TRAIL_COLOR_ACCENT = .*/const vec4 TRAIL_COLOR_ACCENT = vec4(TRAIL_COLOR.rgb * 0.65, 1.0);/' \
          ${ghosttyShader})
        write_if_changed "$shader" "$shader_source"
        setting="split-divider-color = #$primary
      custom-shader =
      custom-shader = $shader"
      fi
      write_if_changed "$state_home/ghostty/caelestia-accent.conf" "$setting"
      ghostty_changed="$changed"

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
      if [[ "$ghostty_changed" == true || "$changed" == true ]]; then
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

      accent="#''${primary:-c4a7e7}"
      on_accent="#191724"
      spotify_palette=null
      if [[ -n "$primary" ]]; then
        on_primary=$(jq -er '.colours.onPrimary | strings | select(test("^[0-9a-fA-F]{6}$"))' "$scheme")
        on_accent="#$on_primary"
        # Match the Caelestia Spicetify surface roles. Ziro uses button-disabled
        # for backgrounds, so use a surface tone for that role.
        spotify_palette=$(jq -c '
          .colours as $c | (.mode == "light") as $light
          | {
              text: $c.onSurface,
              subtext: $c.onSurfaceVariant,
              main: (if $light then $c.surface else $c.surfaceContainer end),
              sidebar: (if $light then $c.surfaceContainer else $c.surface end),
              card: (if $light then $c.surfaceContainer else $c.surfaceContainerHigh end),
              player: $c.secondaryContainer,
              shadow: $c.shadow,
              highlight: $c.primary,
              misc: $c.primary,
              button: $c.primary,
              "button-active": $c.primary,
              "button-disabled": $c.surfaceContainerHigh,
              "on-button": $c.onPrimary,
              "highlight-elevated": $c.surfaceContainerHighest,
              "main-elevated": $c.surfaceContainerHigh,
              "notification-error": $c.error,
              notification: $c.outline,
              "selected-row": $c.onSurface,
              "on-selected-row": $c.surface,
              "tab-active": (if $light then $c.surfaceContainer else $c.surfaceContainerHigh end)
            }
          | if all(.[]; type == "string" and test("^[0-9a-fA-F]{6}$"))
            then {accent: ("#" + $c.primary), colors: map_values("#" + .)}
            else null end
        ' "$scheme")
      fi
      write_if_changed "$state_home/caelestia/spotify-accent.json" "$spotify_palette"

      wlogout_css=""
      if [[ -n "$primary" ]] && wlogout_colors=$(jq -er '
        .colours | [.surface, .surfaceContainerHigh, .onSurface, .outlineVariant, .primaryContainer, .onPrimaryContainer]
        | select(all(.[]; type == "string" and test("^[0-9a-fA-F]{6}$")))
        | map("#" + .) | join(" ")
      ' "$scheme"); then
        read -r surface card text_color outline selected selected_text <<< "$wlogout_colors"
        wlogout_css=$(cat <<EOF
      window.background {
        background-color: alpha(mix($surface, $accent, 0.07), 0.85);
      }
      window button {
        color: $accent;
        background-color: alpha(mix($card, $accent, 0.14), 0.96);
        border-color: $outline;
      }
      window button label { color: $text_color; }
      window button:hover, window button:focus {
        color: $selected_text;
        background-color: $selected;
        border-color: $accent;
        box-shadow: inset 0 0 0 1px $accent;
      }
      window button:active {
        background-color: mix($selected, $surface, 0.16);
      }
      ${wlogoutIconCss}
      EOF
        )
      fi
      write_if_changed "$state_home/caelestia/wlogout-accent.css" "$wlogout_css"

      gtk_colors=$(cat <<EOF
      @define-color theme_selected_bg_color $accent;
      @define-color theme_selected_fg_color $on_accent;
      @define-color accent_color $accent;
      @define-color accent_bg_color $accent;
      @define-color accent_fg_color $on_accent;
      EOF
      )
      # Rosé Pine GTK3 uses literal colors on selected view items.
      write_if_changed "$state_home/caelestia/gtk3-accent.css" "$gtk_colors
      treeview.view:selected, iconview.view:selected, .sidebar row:selected {
        background-color: @theme_selected_bg_color;
        background-image: none;
        color: @theme_selected_fg_color;
      }"
      write_if_changed "$state_home/caelestia/gtk4-accent.css" "$gtk_colors
      :root {
        --accent-color: $accent;
        --accent-bg-color: $accent;
        --accent-fg-color: $on_accent;
      }"

      qt_dir="$config_home/Kvantum/rose-pine-caelestia"
      qt_theme=$(sed -E -e "s/#c4a7e7/$accent/gI" -e "s/^(highlight\.text\.color=).*/\1$on_accent/" \
        -e '/^\[ItemView\]$/,/^$/s/^(text\.toggle\.color=).*/\1#e0def4/' \
        ${kvantum}/rose-pine-iris.kvconfig)
      write_if_changed "$qt_dir/rose-pine-caelestia.kvconfig" "$qt_theme"
      qt_svg=$(sed "s/#c4a7e7/$accent/gI" ${kvantum}/rose-pine-iris.svg)
      write_if_changed "$qt_dir/rose-pine-caelestia.svg" "$qt_svg"

      kde_accent=$(rgb_csv "''${accent#\#}")
      kde_on_accent=$(rgb_csv "''${on_accent#\#}")
      kde_palette=$(sed -E \
        -e "s/^DecorationFocus=.*/DecorationFocus=$kde_accent/" \
        -e "/^\[Colors:Selection\]$/,/^$/s/^Background(Normal|Alternate)=.*/Background\1=$kde_accent/" \
        -e "/^\[Colors:Selection\]$/,/^$/s/^Foreground(Normal|Inactive)=.*/Foreground\1=$kde_on_accent/" \
        -e 's/^Name=Rose Pine$/Name=Rosé Pine (Caelestia)/' \
        -e 's/^ColorScheme=RosePine$/ColorScheme=RosePineCaelestia/' \
        ${kdeScheme})
      write_if_changed "$state_home/caelestia/RosePineCaelestia.colors" "$kde_palette"

      obsidian_dir="$HOME/GitVault/.obsidian"
      obsidian_snippet="$obsidian_dir/snippets/caelestia-accent.css"
      obsidian_marker="/* Managed by the ThinkPad Caelestia palette. */"
      if [[ -d "$obsidian_dir" && ! -L "$obsidian_snippet" ]] && { [[ ! -e "$obsidian_snippet" ]] || grep -Fxq "$obsidian_marker" "$obsidian_snippet"; }; then
        write_if_changed "$obsidian_snippet" "$obsidian_marker
      body.theme-dark {
        --color-accent: $accent;
        --color-accent-1: color-mix(in srgb, $accent 86%, white);
        --color-accent-2: color-mix(in srgb, $accent 72%, white);
        --interactive-accent: var(--color-accent);
        --interactive-accent-hover: var(--color-accent-1);
        --text-accent: var(--color-accent);
        --text-accent-hover: var(--color-accent-1);
        --text-on-accent: $on_accent;
      }"
      fi

      write_if_changed "$state_home/caelestia/slack-colors.txt" "System navigation: #232136
      Selected items: $accent
      Presence indication: #9ccfb4
      Notifications: #eb6f92"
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

  gtk = {
    gtk3.extraCss = ''@import url("file://${stateHome}/caelestia/gtk3-accent.css");'';
    gtk4.extraCss = ''@import url("file://${stateHome}/caelestia/gtk4-accent.css");'';
  };

  programs.wlogout.style = lib.mkForce (lib.mkBefore ''
    @import url("file://${stateHome}/caelestia/wlogout-accent.css");
  '');

  xdg.configFile."Kvantum/kvantum.kvconfig".source = lib.mkForce (pkgs.writeText "kvantum-caelestia.kvconfig" ''
    [General]
    theme=rose-pine-caelestia
  '');
  xdg.configFile."dolphinrc".source = lib.mkForce (pkgs.writeText "dolphinrc-caelestia" (dolphinConfig
    + ''

      [UiSettings]
      ColorScheme=RosePineCaelestia
    ''));
  xdg.dataFile."color-schemes/RosePineCaelestia.colors".source =
    config.lib.file.mkOutOfStoreSymlink "${stateHome}/caelestia/RosePineCaelestia.colors";

  programs.spicetify = {
    spotifyPackage = pkgs.spotify.overrideAttrs (old: {
      postFixup =
        (old.postFixup or "")
        + ''
          ln -s ${lib.escapeShellArg spotifyAccent} "$out/share/spotify/Apps/xpui/caelestia-accent.json"
        '';
    });
    enabledExtensions = [
      {
        name = "caelestia-accent.js";
        src = pkgs.writeTextDir "caelestia-accent.js" (builtins.readFile ./thinkpad-caelestia-spotify.js);
      }
    ];
  };

  systemd.user.paths.caelestia-desktop-accent = {
    Unit.Description = "Watch the Caelestia palette for desktop accents";
    Path.PathChanged = "${stateHome}/caelestia/scheme.json";
    Install.WantedBy = ["default.target"];
  };

  systemd.user.services.caelestia-desktop-accent = {
    Unit = {
      Description = "Update desktop app accents from Caelestia";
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
