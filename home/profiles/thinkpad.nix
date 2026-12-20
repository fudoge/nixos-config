{
  lib,
  pkgs,
  username,
  ...
}: {
  imports = [
    ../../modules/programs
    ../../modules/programs/app/opendisplay
    ../../modules/shell
    ./thinkpad-caelestia-accent.nix
  ];

  home.username = username;
  home.homeDirectory = "/home/${username}";

  home.stateVersion = "26.11";

  services.flatpak.packages = [
    "com.usebottles.bottles"
  ];

  xdg.dataFile."applications/kakaotalk.desktop".source = let
    desktopEntry = pkgs.makeDesktopItem {
      name = "kakaotalk";
      desktopName = "카카오톡 (KakaoTalk)";
      exec = "${lib.getExe pkgs.uwsm} app -- flatpak run --user --command=bottles-cli com.usebottles.bottles run -b KakaoTalk -p KakaoTalkUI";
      icon = "3C1F_KakaoTalk.0";
      terminal = false;
      categories = ["Network" "InstantMessaging"];
    };
  in "${desktopEntry}/share/applications/kakaotalk.desktop";

  catppuccin.autoEnable = false;
  programs.btop.settings.color_theme = "caelestia";

  # Select Dynamic in the Caelestia launcher to use the wallpaper palette.
  programs.caelestia.cli.settings.theme = {
    enableBtop = true;
    enableCava = false;
    enableChromium = false;
    enableDiscord = true;
    enableFuzzel = false;
    enableHtop = false;
    enableHypr = false;
    enableNvtop = false;
    enablePandora = false;
    enableQt = false;
    enableSpicetify = false;
    enableTerm = false;
    enableWarp = false;
    enableZed = false;
  };

  # Fcitx5 already starts through the system-provided user service.
  xdg.configFile."autostart/org.fcitx.Fcitx5.desktop".text = ''
    [Desktop Entry]
    Type=Application
    Name=Fcitx 5
    Hidden=true
  '';

  xdg.configFile."fcitx5/conf/xcb.conf".text = ''
    Allow Overriding System XKB Settings=False
  '';

  xdg.configFile."fcitx5/profile".text = ''
    [Groups/0]
    Name=Default
    Default Layout=us
    DefaultIM=keyboard-us

    [Groups/0/Items/0]
    Name=keyboard-us
    Layout=

    [Groups/0/Items/1]
    Name=hangul
    Layout=

    [GroupOrder]
    0=Default
  '';
}
