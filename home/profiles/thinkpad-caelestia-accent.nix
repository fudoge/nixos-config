{
  config,
  pkgs,
  ...
}: let
  stateHome = config.xdg.stateHome;
  updateGhostty = pkgs.writeShellApplication {
    name = "caelestia-ghostty-accent";
    runtimeInputs = [pkgs.coreutils pkgs.jq pkgs.systemd];
    text = ''
      state_home="''${XDG_STATE_HOME:-$HOME/.local/state}"
      scheme="$state_home/caelestia/scheme.json"
      fragment="$state_home/ghostty/caelestia-accent.conf"

      setting=""
      if [[ -f "$scheme" ]]; then
        primary=$(jq -er '
          if .name == "dynamic" then .colours.primary | strings | select(test("^[0-9a-fA-F]{6}$"))
          else "" end
        ' "$scheme") || exit 0
        if [[ -n "$primary" ]]; then
          setting="split-divider-color = #$primary"
        fi
      fi

      if [[ -f "$fragment" && $(<"$fragment") == "$setting" ]]; then
        exit 0
      fi

      mkdir -p -- "$(dirname -- "$fragment")"
      temporary=$(mktemp -- "$fragment.XXXXXXXX")
      trap 'rm -f -- "$temporary"' EXIT
      printf '%s\n' "$setting" > "$temporary"
      mv -fT -- "$temporary" "$fragment"

      # Reload the existing GTK instance without starting a new one.
      busctl --user --auto-start=no --timeout=3s call \
        com.mitchellh.ghostty /com/mitchellh/ghostty org.gtk.Actions Activate \
        'sava{sv}' reload-config 0 0 2>/dev/null || true
    '';
  };
in {
  programs.ghostty.settings = {
    config-file = "?${stateHome}/ghostty/caelestia-accent.conf";
    app-notifications = "no-config-reload";
  };

  systemd.user.paths.caelestia-ghostty-accent = {
    Unit.Description = "Watch the Caelestia palette for Ghostty";
    Path.PathChanged = "${stateHome}/caelestia/scheme.json";
    Install.WantedBy = ["default.target"];
  };

  systemd.user.services.caelestia-ghostty-accent = {
    Unit = {
      Description = "Update the Ghostty split divider from Caelestia";
      After = ["caelestia-ghostty-accent.path"];
    };
    Service = {
      Type = "oneshot";
      Environment = "XDG_STATE_HOME=${stateHome}";
      ExecStart = "${updateGhostty}/bin/caelestia-ghostty-accent";
    };
    Install.WantedBy = ["default.target"];
  };

  xdg.configFile."nvf/after/plugin/caelestia-accent.lua".source = ./thinkpad-caelestia-accent.lua;
}
