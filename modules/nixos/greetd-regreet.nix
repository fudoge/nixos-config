{
  config,
  pkgs,
  lib,
  ...
}: let
  hyprland = config.programs.hyprland.package;
  startHyprland = lib.getExe' hyprland "start-hyprland";
  hyprctl = lib.getExe' hyprland "hyprctl";
  dbusRunSession = lib.getExe' pkgs.dbus "dbus-run-session";
  hyprlandUwsmSession =
    pkgs.runCommand "hyprland-uwsm-session" {
      passthru.providedSessions = ["hyprland-uwsm"];
    } ''
      mkdir -p "$out/share/wayland-sessions"
      ln -s ${hyprland}/share/wayland-sessions/hyprland-uwsm.desktop "$out/share/wayland-sessions/"
    '';

  regreetSession = pkgs.writeShellScript "regreet-session" ''
    export GDK_BACKEND=wayland
    export XDG_SESSION_TYPE=wayland
    export XDG_CURRENT_DESKTOP=Hyprland

    ${pkgs.regreet}/bin/regreet --config /etc/greetd/regreet.toml
    ${hyprctl} dispatch 'hl.dsp.exit()'
  '';
in {
  programs.hyprland = {
    enable = true;
    withUWSM = true;
  };

  services.displayManager.sessionPackages = lib.mkForce [
    hyprlandUwsmSession
  ];

  services.greetd = {
    enable = true;
    settings = {
      default_session = {
        command = "${dbusRunSession} ${startHyprland} -- -c /etc/greetd/hyprland.lua";
        user = "greeter";
      };
    };
  };

  environment.etc."greetd/hyprland.lua".text = ''
    hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1 })

    hl.on("hyprland.start", function()
      hl.exec_cmd("${regreetSession}")
    end)

    hl.config({
      misc = {
        disable_hyprland_logo = true,
        disable_splash_rendering = true,
        disable_hyprland_guiutils_check = true,
      },
    })
  '';

  environment.etc."greetd/regreet.toml".text = ''
    [background]
    fit = "Cover"

    [GTK]
    application_prefer_dark_theme = true
    theme_name = "rose-pine"
    icon_theme_name = "Papirus-Dark"

    [commands]
    reboot = ["systemctl", "reboot"]
    poweroff = ["systemctl", "poweroff"]
  '';
}
