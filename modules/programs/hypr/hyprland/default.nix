{
  config,
  pkgs,
  lib,
  ...
}: {
  wayland.windowManager.hyprland = {
    enable = true;
    configType = "lua";
    systemd.enable = false;

    settings = {};

    extraConfig =
      builtins.replaceStrings
      ["@brightnessctl@"]
      ["${lib.getExe pkgs.brightnessctl}"]
      (builtins.readFile ./hyprland.lua);
  };

  services.hyprpolkitagent.enable = true;
  systemd.user.services.hyprpolkitagent.Service.Restart = "on-failure";

  services.cliphist = {
    enable = true;
    # The generic watcher already handles the clipboard's preferred MIME type.
    allowImages = false;
    extraOptions = [];
  };

  xdg.configFile = {
    "hypr/custom/rules.lua".source = ./rules.lua;
    "uwsm/env-hyprland".text = ''
      export XCURSOR_SIZE=${toString config.home.pointerCursor.size}
      export HYPRCURSOR_SIZE=${toString config.home.pointerCursor.size}
      export QT_STYLE_OVERRIDE=kvantum-dark
      export QS_ICON_THEME=Adwaita
    '';
  };
}
