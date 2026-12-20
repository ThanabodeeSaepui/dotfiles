# Edit this configuration file to define what should be installed on
# your system.  Help is available in the configuration.nix(5) man page
# and in the NixOS manual (accessible by running ‘nixos-help’).

{ config, pkgs, inputs, ... }:

{
  imports = [
    # Include the results of the hardware scan.
    ./hardware-configuration.nix
    ./modules
  ];

  # Bootloader.
  # boot.loader.efi.efiSysMountPoint = "/boot";

  # boot.loader.grub.enable = true;
  # boot.loader.grub.devices = [ "nodev" ];
  # boot.loader.grub.efiInstallAsRemovable = true;
  # boot.loader.grub.efiSupport = true;
  # boot.loader.grub.useOSProber = true;

  # boot.loader.systemd-boot.enable = true;
  # boot.loader.efi.canTouchEfiVariables = true;
  boot.loader = {
    efi = {
      canTouchEfiVariables = true;
      efiSysMountPoint = "/boot/efi";
    };
    grub = {
      enable = true;
      efiSupport = true;
      # efiInstallAsRemovable = true; # in case canTouchEfiVariables doesn't work for your system
      device = "nodev";
    };
    # systemd-boot.enable = true;
  };

  boot.kernelPackages = pkgs.linuxPackages_latest;

  networking.hostName = "nixos"; # Define your hostname.
  # networking.wireless.enable = true;  # Enables wireless support via wpa_supplicant.

  # Configure network proxy if necessary
  # networking.proxy.default = "http://user:password@proxy:port/";
  # networking.proxy.noProxy = "127.0.0.1,localhost,internal.domain";

  # Enable networking
  networking.networkmanager.enable = true;
  networking.nameservers = [ ];

  # Set your time zone.
  time.timeZone = "Asia/Bangkok";

  # Select internationalisation properties.
  i18n.defaultLocale = "en_US.UTF-8";

  i18n.extraLocaleSettings = {
    LC_ADDRESS = "th_TH.UTF-8";
    LC_IDENTIFICATION = "th_TH.UTF-8";
    LC_MEASUREMENT = "th_TH.UTF-8";
    LC_MONETARY = "th_TH.UTF-8";
    LC_NAME = "th_TH.UTF-8";
    LC_NUMERIC = "th_TH.UTF-8";
    LC_PAPER = "th_TH.UTF-8";
    LC_TELEPHONE = "th_TH.UTF-8";
    LC_TIME = "th_TH.UTF-8";
  };

  # Enable the X11 windowing system.
  # services.xserver.enable = true;

  # Enable the GNOME Desktop Environment.
  # services.xserver.displayManager.gdm.enable = true;
  # services.desktopManager.plasma6.enable = true;

  # Configure keymap in X11
  services.xserver.enable = true;
  services.xserver.xkb = {
    layout = "us,th";
    options = "grp:win_space_toggle"; # Super+Space to switch
  };

  # Enable CUPS to print documents.
  services.printing.enable = true;

  # Enable sound with pipewire.
  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  security.pam.services.sddm.enableKwallet = true;
  security.pam.services.swaylock = { };
  services.power-profiles-daemon.enable = true;
  services.power-profile-auto = {
    enable = true;
    acProfile = "performance";
    batteryProfile = "balanced";
    lowBatteryProfile = "power-saver";
    lowBatteryThreshold = 20;
  };
  services.gnome.gnome-keyring.enable = true;
  services.upower.enable = true;
  # Firmware updates via fwupd/LVFS (BIOS, SSD, docks, …).
  services.fwupd.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
    wireplumber.enable = true;
    # If you want to use JACK applications, uncomment this
    #jack.enable = true;

    # use the example session manager (no others are packaged yet so this is enabled by default,
    # no need to redefine it in your config for now)
    #media-session.enable = true;
  };

  xdg.portal = {
    enable = true;
    xdgOpenUsePortal = true;
    config.common = {
      default = "*";
      "org.freedesktop.impl.portal.FileChooser" = [
        "luciole"
        "gtk"
      ];
    };
    extraPortals = [
      pkgs.xdg-desktop-portal-gtk
      inputs.luciole.packages.${pkgs.stdenv.hostPlatform.system}.default
    ];
  };

  # Trash and remote folders (SMB, SFTP, WebDAV) for Luciole.
  services.gvfs.enable = true;

  services.resolved = {
    enable = true;
    settings = {
      Resolve = {
        DNS = [
          "45.90.28.0#77579d.dns.nextdns.io"
          "2a07:a8c0::#77579d.dns.nextdns.io"
          "45.90.30.0#77579d.dns.nextdns.io"
          "2a07:a8c1::#77579d.dns.nextdns.io"
        ];
        DNSSEC = "true";
        DNSOverTLS = "true";
      };
    };
  };
  environment.etc."resolv.conf".source = "/run/systemd/resolve/stub-resolv.conf";

  # Enable touchpad support (enabled default in most desktopManager).
  # services.xserver.libinput.enable = true;

  # Define a user account. Don't forget to set a password with ‘passwd’.
  users.users.safe = {
    isNormalUser = true;
    description = "safe";
    extraGroups = [
      "networkmanager"
      "wheel"
      "docker"
      "video"
    ];
    packages = with pkgs; [ ];
  };

  # Install firefox.
  # programs.firefox.enable = true;

  # Allow unfree packages
  nixpkgs.config.allowUnfree = true;

  # List packages installed in system profile. To search, run:
  # $ nix search wget
  # 90-brightnessctl.rules: chgrp video + g+w on /sys/class/backlight/*/brightness
  services.udev.packages = [ pkgs.brightnessctl ];

  environment.systemPackages = with pkgs; [
    nixfmt

    networkmanager
    netbird
    wireguard-tools
    cifs-utils
  ];

  fileSystems."/mnt/easyacc" = {
    device = "//10.171.20.240/easyacc";
    fsType = "cifs";
    options = [
      "credentials=/etc/samba/easyacc-credentials"
      "uid=1000"
      "gid=100"
      "vers=3.1.1"
      "_netdev"
      "x-systemd.automount"
      "noauto"
      "nofail"
      "x-gvfs-show"
      "x-gvfs-name=Easyacc"
    ];
  };

  # List /mnt/data in file managers that follow GVfs mount metadata.
  fileSystems."/mnt/data".options = [
    "x-gvfs-show"
    "x-gvfs-name=Data"
  ];

  fonts = {
    enableDefaultPackages = true;
    packages = with pkgs; [
      nerd-fonts.jetbrains-mono
      sarabun-font
      noto-fonts
      noto-fonts-cjk-sans
      noto-fonts-color-emoji

      corefonts
    ];

    fontconfig = {
      defaultFonts = {
        sansSerif = [
          "JetBrainsMono Nerd Font"
          "Sarabun"
          "Noto Sans Thai"
        ];
        monospace = [
          "JetBrainsMono Nerd Font Mono"
          "Sarabun"
          "Noto Sans Thai"
        ];
        serif = [
          "Noto Serif"
          "Noto Serif Thai"
        ];
      };
    };
  };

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

  # This value determines the NixOS release from which the default
  # settings for stateful data, like file locations and database versions
  # on your system were taken. It‘s perfectly fine and recommended to leave
  # this value at the release version of the first install of this system.
  # Before changing this value read the documentation for this option
  # (e.g. man configuration.nix or on https://nixos.org/nixos/options.html).
  system.stateVersion = "25.05"; # Did you read the comment?

}
