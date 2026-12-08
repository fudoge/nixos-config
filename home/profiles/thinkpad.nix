{
  inputs,
  pkgs,
  username,
  ...
}: {
  imports = [
    ../../modules/programs
    ../../modules/programs/app/opendisplay
    ../../modules/shell
  ];

  home.username = username;
  home.homeDirectory = "/home/${username}";
  home.packages = [inputs.claude-desktop.packages.${pkgs.stdenv.hostPlatform.system}.default];

  home.stateVersion = "26.11";

  # Fcitx5 already starts through the system-provided user service.
  xdg.configFile."autostart/org.fcitx.Fcitx5.desktop".text = ''
    [Desktop Entry]
    Type=Application
    Name=Fcitx 5
    Hidden=true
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
