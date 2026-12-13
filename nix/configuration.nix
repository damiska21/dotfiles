{ config, pkgs, inputs, ... }:

{
  imports = [
    ./hardware-configuration.nix
  ];

  nix.settings.experimental-features = [ "nix-command" "flakes" ];
  nix.settings.trusted-users = [ "root" "damiska" ];
  boot.loader.systemd-boot.enable     = true;
  boot.loader.efi.canTouchEfiVariables = true;

  networking.hostName = "nixos";
  networking.networkmanager.enable = true;

  virtualisation.virtualbox.host.enable = true;
  users.extraGroups.vboxusers.members = [ "damiska" ];
  virtualisation.virtualbox.host.enableExtensionPack = true;

  time.timeZone = "Europe/Prague";

  i18n.defaultLocale = "en_US.UTF-8";
  i18n.extraLocaleSettings = {
    LC_ADDRESS         = "cs_CZ.UTF-8";
    LC_IDENTIFICATION  = "cs_CZ.UTF-8";
    LC_MEASUREMENT     = "cs_CZ.UTF-8";
    LC_MONETARY        = "cs_CZ.UTF-8";
    LC_NAME            = "cs_CZ.UTF-8";
    LC_NUMERIC         = "cs_CZ.UTF-8";
    LC_PAPER           = "cs_CZ.UTF-8";
    LC_TELEPHONE       = "cs_CZ.UTF-8";
    LC_TIME            = "cs_CZ.UTF-8";
  };

programs.nix-ld.enable = true;
programs.nix-ld.libraries = with pkgs; [
  # base
  stdenv.cc.cc.lib
  zlib
  zstd
  glib
  dbus
  fontconfig
  freetype
  libGL
  libxkbcommon

  harfbuzz

  nspr nss atk cups cairo gtk3 pango libxcomposite libxdamage libxfixes libxrandr libgbm expat
  alsa-lib
  vulkan-loader
      vulkan-headers
      vulkan-tools
  
      libGL
      libdrm
      mesa

  # Qt xcb plugin
  xcb-util-cursor        # the "libxcb-cursor0" Qt is asking for
   #xcb-util-image
  #xcb-util-keysyms
  #xcb-util-renderutil
  #xcb-util-wm
  libxcb
  libX11
  libXext
  libXrender
  libXi
  libSM
  libICE

  # Qt wayland plugin
  wayland
];
  #bluetooth
  hardware.bluetooth = {
    enable = true;
    powerOnBoot = true;
    settings.General = {
      experimental = true; # show battery
      # https://www.reddit.com/r/NixOS/comments/1ch5d2p/comment/lkbabax/
      Privacy = "device";
      JustWorksRepairing = "always";
      Class = "0x000100";
      FastConnectable = true;
    };
  };
  services.blueman.enable = true;
  boot = {
      extraModulePackages = with config.boot.kernelPackages; [ rtw88];#rtw je kernel na ac600
      extraModprobeConfig = ''
        options bluetooth disable_ertm=Y
      '';
      # connect xbox controller
  };
  services.pipewire = {
    enable = true;
    pulse.enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    wireplumber.enable = true;
    wireplumber.extraConfig = {
      "00-bluetooth-policy" = {
        "bluez-monitor.rules" = [
        {
          matches = [{ "device.name" = "~bluez_card.*"; }];
          actions.update-props = {
            "bluez5.reconnect-profiles" = [ "a2dp-sink" ];
            "bluez5.profiles" = [ "a2dp-sink" ];
          };
        }];
      };
    };
  };
  networking.wireguard.enable = true;
virtualisation.docker.enable = true;
  nixpkgs.config.allowUnfree = true;
  #až k useru je tohle nastaveni nvidia grafiky + zapnuti hyprlandu
  programs.hyprland = {
    enable = true;
    xwayland.enable = true;
  };

  environment.sessionVariables = {
    WLR_NO_HARDWARE_CURSORS = "1";
    NIXOS_OZONE_WL = "1";
  };

  hardware.graphics = {
    enable = true;
    enable32Bit = true;
  };
  nixpkgs.config.rocmSupport = true;
  programs.steam = {
    enable = true;
    extraCompatPackages = with pkgs; [
        proton-ge-bin
      ];
  };


services.twingate.enable = true;



services.xserver.videoDrivers = [ "nvidia" ];
  hardware = {
    nvidia = {
    open = false;
  };
  };
  programs = {
    gamescope = {
      enable = true;
      #capSysNice = true;
    };
    steam.gamescopeSession.enable = true;
  };
    programs.gamemode.enable = true;
    programs.gamemode.enableRenice = true;

  
  programs.hyprlock.enable = true;


  users.users.damiska = {
    isNormalUser = true;
    shell = pkgs.zsh;
    description  = "damiska";
    extraGroups  = [ "networkmanager" "wheel" "input" "kvm" "adbusers" "dialout" "plugdev" "docker" "wireshark" "gamemode"];
  };

  programs.zsh.enable = true;
#kanata (keyboard remapper) nastavení na fungování přes hypr
  services.kanata.enable = true;
  boot.kernelModules = [ "uinput" "rtw88" ];#rtw je na ac600

  services.udev.extraRules = ''
    KERNEL=="uinput", MODE="0660", GROUP="input", OPTIONS+="static_node=uinput"
    SUBSYSTEM=="usb", ATTR{idVendor}=="2ec2", ATTR{idProduct}=="0003", MODE="0666", GROUP="users"
    SUBSYSTEM=="tty", ATTRS{idVendor}=="2ec2", ATTRS{idProduct}=="0003", MODE="0666", GROUP="dialout"
  '';

  systemd.user.services.kanata = {
    description = "Kanata keyboard remapper";
    after = [ "graphical-session.target" ];
    wantedBy = [ "default.target" ];

    serviceConfig = {
      ExecStart = "${pkgs.kanata}/bin/kanata -c /home/damiska/.config/kanata/config.yaml";
      Restart = "always";

      # jen priority věci, co systemd user dovolí
      IOSchedulingClass = "realtime";
      Nice = -10;
    };
  };

  programs.git = {
    enable = true;
    lfs.enable = true;
  };

  services.gvfs.enable = true;
  programs.fuse.userAllowOther = true;

networking.firewall.allowedTCPPorts = [ 8081 ];

  services.getty.autologinUser = "damiska";
  #automatickej update všech packages
  system.autoUpgrade.enable = true;
  system.autoUpgrade.dates = "weekly";

  #automaticky maze nepouzivany packages starsi jak 10 dni
  nix.gc.automatic = true;
  nix.gc.dates = "daily";
  nix.gc.options = "--delete-older-than 10d";
  nix.settings.auto-optimise-store = true;


  # Mount that extra filesystem
  #fileSystems."/mnt/Bordel" = {
  #  device = "/dev/disk/by-uuid/3e2492b6-23cd-4f44-9fdf-0b7a74bac4f9";
  #  fsType  = "ext4";
  #  options = [ "rw" "user" "exec" "nofail" "x-systemd.after=network.target" ];
  #};

  system.stateVersion = "25.11";

  # hacking
  programs.wireshark.enable = true;
  programs.wireshark.usbmon.enable = true;
  networking.firewall.interfaces."eno1".allowedTCPPorts = [ 4444 ];
  networking.networkmanager.unmanaged = [
    "interface-name:enp5s0f4u2"
  ];
}
