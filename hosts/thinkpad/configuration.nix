# Edit this configuration file to define what should be installed on
# your system. Help is available in the configuration.nix(5) man page, on
# https://search.nixos.org/options and in the NixOS manual (`nixos-help`).
{
  config,
  lib,
  pkgs,
  ...
}: {
  imports = [
    # Include the results of the hardware scan.
    ./hardware-configuration.nix
    ../../modules/nixos/amdgpu.nix
    ../../modules/programs/agent/codex/system.nix
    ../../modules/nixos/desktop-responsiveness.nix
    ../../modules/nixos/greetd-regreet.nix
    ../../modules/nixos/fonts.nix
    ../../modules/nixos/tailscale.nix
    ../../modules/nixos/power-management.nix
    ../../modules/nixos/battery-charge-limit.nix
    ../../modules/nixos/container.nix
    ../../modules/nixos/kvm.nix
    ../../modules/nixos/iphone-connectivity.nix
    ../../modules/nixos/gns3.nix
    ../../modules/nixos/localsend.nix
  ];

  # Use the systemd-boot EFI boot loader.
  boot.loader.systemd-boot = {
    enable = true;
    configurationLimit = 10;
  };
  boot.loader.efi.canTouchEfiVariables = true;

  # ZRAM
  zramSwap = {
    enable = true;
    algorithm = "lz4";
    memoryPercent = 40;
    priority = 100;
  };

  networking.hostName = "spaceship"; # Define your hostname.
  # Pick only one of the below networking options.
  # networking.wireless.enable = true;  # Enables wireless support via wpa_supplicant.
  networking.networkmanager.enable = true; # Easiest to use and most distros use this by default.

  # Enabling Flakes...
  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 7d";
  };
  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];

  # Set your time zone.
  time.timeZone = "Asia/Seoul";

  # Configure network proxy if necessary
  # networking.proxy.default = "http://user:password@proxy:port/";
  # networking.proxy.noProxy = "127.0.0.1,localhost,internal.domain";

  # Select internationalisation properties.
  i18n.inputMethod = {
    type = "fcitx5";
    enable = true;
    fcitx5.waylandFrontend = true;
    fcitx5.addons = with pkgs; [
      fcitx5-gtk
      fcitx5-hangul
      qt6Packages.fcitx5-configtool
      catppuccin-fcitx5
    ];
  };

  # Keep the input method alive for the whole graphical session. Starting it
  # from Hyprland alone leaves Korean input unavailable if fcitx5 exits.
  systemd.user.services.fcitx5 = {
    description = "Fcitx5 input method";
    wantedBy = ["graphical-session.target"];
    partOf = ["graphical-session.target"];
    after = ["graphical-session.target"];
    serviceConfig = {
      ExecStart = "${config.i18n.inputMethod.package}/bin/fcitx5 --replace";
      Restart = "on-failure";
      RestartSec = 1;
    };
  };

  # Enable the X11 windowing system.
  # services.xserver.enable = true;

  # Configure keymap in X11
  services.xserver.xkb.layout = "us";
  # services.xserver.xkb.options = "eurosign:e,caps:escape";

  # Enable CUPS to print documents.
  # services.printing.enable = true;

  hardware.bluetooth = {
    enable = true;
    powerOnBoot = true;
    settings = {
      General = {
        Experimental = true;
        FastConnectable = true;
      };
      Policy = {
        AutoEnable = true;
      };
    };
  };
  hardware.logitech.wireless.enable = true;
  programs.solaar.enable = true;

  # Enable sound.
  # services.pulseaudio.enable = true;
  # OR
  services.pipewire = {
    enable = true;
    audio.enable = true;
    pulse.enable = true;
    wireplumber.enable = true;
    alsa = {
      enable = true;
      support32Bit = true;
    };
  };
  security.rtkit.enable = true;
  services.pulseaudio.enable = false;

  # bluetooth
  services.blueman.enable = true;

  # Enable touchpad support (enabled default in most desktopManager).
  services.libinput.enable = true;

  # userspace virtual filesystem
  services.gvfs.enable = true;

  # upower
  services.upower.enable = true;

  services.udev.packages = [
    pkgs.brightnessctl
    pkgs.yubikey-personalization
  ];

  # Allow YubiKey smart-card features (such as PIV and OATH) to use PC/SC.
  services.pcscd.enable = true;

  # dbus
  services.dbus.enable = true;
  services.accounts-daemon.enable = true;

  # polkit
  security.polkit.enable = true;

  # Define a user account. Don't forget to set a password with ‘passwd’.
  users.users.chaewoon = {
    isNormalUser = true;
    extraGroups = [
      "wheel"
      "networkmanager"
      "power"
      "video"
      "docker"
      "libvirtd"
    ]; # Enable ‘sudo’ for the user.
    shell = pkgs.zsh;
    packages = with pkgs; [
      tree
      brightnessctl
    ];
  };

  # nix-ld
  programs.nix-ld.enable = true;
  programs.nix-ld.libraries = with pkgs; [
    libcap
  ];

  # allow unfree softwares
  nixpkgs.config.allowUnfree = true;
  nixpkgs.config.allowUnfreePredicate = pkg:
    builtins.elem (lib.getName pkg) ["corefonts"];

  # 26.11 dropped the packaged theme along with its GTK 2 engine.
  nixpkgs.overlays = [
    (final: _prev: {
      rose-pine-gtk-theme = final.stdenvNoCC.mkDerivation (finalAttrs: {
        pname = "rose-pine-gtk-theme";
        version = "2.2.0";

        src = final.fetchFromGitHub {
          owner = "rose-pine";
          repo = "gtk";
          tag = "v${finalAttrs.version}";
          hash = "sha256-vCWs+TOVURl18EdbJr5QAHfB+JX9lYJ3TPO6IklKeFE=";
        };

        dontBuild = true;
        installPhase = ''
          runHook preInstall
          for theme in rose-pine rose-pine-dawn rose-pine-moon; do
            themeDir="$out/share/themes/$theme"
            mkdir -p "$themeDir/gtk-4.0"
            cp -r "gtk3/$theme-gtk/"{assets,gtk-3.0,gtk-3.20,index.theme} "$themeDir/"
            cp "gtk4/$theme.css" "$themeDir/gtk-4.0/gtk.css"
          done
          runHook postInstall
        '';
      });
    })
  ];

  programs.hyprland = {
    enable = true;
    xwayland.enable = true;
  };
  xdg.portal = {
    enable = true;
    extraPortals = with pkgs; [
      xdg-desktop-portal-hyprland
      xdg-desktop-portal-gtk
    ];
  };
  xdg.mime.defaultApplications = {
    "inode/directory" = "org.kde.dolphin.desktop";
  };
  programs.zsh.enable = true;

  programs.kdeconnect.enable = true;

  programs.steam = {
    enable = true;
    remotePlay.openFirewall = true; # Open ports in the firewall for Steam Remote Play
    dedicatedServer.openFirewall = true; # Open ports in the firewall for Source Dedicated Server
    localNetworkGameTransfers.openFirewall = true; # Open ports in the firewall for Steam Local Network Game Transfers
  };

  environment.variables = {
    EDITOR = "vim";
    QT_ICON_THEME = "Papirus-Dark";
  };
  environment.sessionVariables = {
    QT_IM_MODULE = "fcitx";
    XMODIFIERS = "@im=fcitx";
    SDL_IM_MODULE = "fcitx";
  };

  # List packages installed in system profile.
  # You can use https://search.nixos.org/ to find more packages (and options).
  environment.systemPackages = with pkgs; [
    vim # Do not forget to add an editor to edit configuration.nix! The Nano editor is also installed by default.
    wget
    git
    gcc
    smartmontools
    gnumake
    libgtop
    libsoup_3
    gtksourceview3
    cdrtools
    tcpdump
    util-linux
    sysdig

    termdown
    tomato-c

    # audio
    pavucontrol
    crosspipe
    qpwgraph
    easyeffects
    pamixer
    playerctl
    (linkFarm "pipewire-pw-jack" [
      {
        name = "bin/pw-jack";
        path = lib.getExe' config.services.pipewire.package.jack "pw-jack";
      }
    ])

    # gui apps
    spotify
    vivaldi
    # Electron 44.11.5 and 45.4.x crash when opening vaults (nixpkgs#594743).
    (obsidian.override {electron = electron_43;})
    kdePackages.dolphin
    thunar
    rose-pine-gtk-theme
    papirus-icon-theme
    xdg-utils
    kdePackages.qtstyleplugin-kvantum
    rose-pine-kvantum
    onlyoffice-desktopeditors
    obs-studio
    antigravity-ide
    slack
    wine-wayland
    winetricks
    bottles
    zoom-us
    krita
    filezilla
    kiro
    vlc
    signal-desktop
    beeper
    discord
    xournalpp
    audacity
    gimp
    jetbrains.idea
    kftray

    # YubiKey management (GUI and ykman CLI)
    yubioath-flutter
    yubikey-manager

    # virtualization
    virt-viewer
    libguestfs
  ];

  # Some programs need SUID wrappers, can be configured further or are
  # started in user sessions.
  # programs.mtr.enable = true;
  # programs.gnupg.agent = {
  #   enable = true;
  #   enableSSHSupport = true;
  # };

  # List services that you want to enable:

  # Enable the OpenSSH daemon.
  # services.openssh.enable = true;

  # Open ports in the firewall.
  # networking.firewall.allowedTCPPorts = [ ... ];
  # networking.firewall.allowedUDPPorts = [ ... ];
  # Or disable the firewall altogether.
  # networking.firewall.enable = false;

  # Copy the NixOS configuration file and link it from the resulting system
  # (/run/current-system/configuration.nix). This is useful in case you
  # accidentally delete configuration.nix.
  # system.copySystemConfiguration = true;

  # This option defines the first version of NixOS you have installed on this particular machine,
  # and is used to maintain compatibility with application data (e.g. databases) created on older NixOS versions.
  #
  # Most users should NEVER change this value after the initial install, for any reason,
  # even if you've upgraded your system to a new NixOS release.
  #
  # This value does NOT affect the Nixpkgs version your packages and OS are pulled from,
  # so changing it will NOT upgrade your system - see https://nixos.org/manual/nixos/stable/#sec-upgrading for how
  # to actually do that.
  #
  # This value being lower than the current NixOS release does NOT mean your system is
  # out of date, out of support, or vulnerable.
  #
  # Do NOT change this value unless you have manually inspected all the changes it would make to your configuration,
  # and migrated your data accordingly.
  #
  # For more information, see `man configuration.nix` or https://nixos.org/manual/nixos/stable/options#opt-system.stateVersion .
  system.stateVersion = "26.11";
}
