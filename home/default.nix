{
  config,
  pkgs,
  lib,
  inputs,
  ...
}:
let
  # Flatpak refuses to share an autofs path unless it finishes mounting within
  # its 200 ms probe. Trigger /mnt/easyacc's systemd automount before starting
  # the sandbox so the CIFS share is visible when Dolphin starts.
  dolphinFlatpak = pkgs.writeShellScript "dolphin-flatpak" ''
    ${pkgs.coreutils}/bin/timeout 5 ${pkgs.coreutils}/bin/stat -L /mnt/easyacc >/dev/null 2>&1 || true
    exec ${pkgs.flatpak}/bin/flatpak run --branch=stable --arch=x86_64 --command=dolphin org.kde.dolphin "$@"
  '';
in
{
  imports = [
    inputs.home-manager.nixosModules.home-manager
    inputs.nur.modules.nixos.default
  ];

  home-manager.useGlobalPkgs = true;
  home-manager.useUserPackages = true;
  home-manager.extraSpecialArgs = { inherit inputs; };
  home-manager.backupFileExtension = "backup";

  services.flatpak.enable = true;

  home-manager.users.safe = {
    imports = [
      ./packages
      ./programs
      inputs.nix-flatpak.homeManagerModules.nix-flatpak
      inputs.noctalia.homeModules.default
      inputs.umbriel.homeModules.default
      inputs.omp.homeManagerModules.default
    ];

    home.stateVersion = "25.05";

    home = {
      username = "safe";
      homeDirectory = "/home/safe";
    };

    home.packages = with pkgs; [
      # Apps
      vlc
      signal-desktop
      thunderbird
      tor
      qbittorrent-enhanced
      mission-center
      (discord.override {
        withOpenASAR = true;
        withVencord = true;
      })

      # rustdesk
      pangolin-cli

      # Screenshot
      grim
      slurp

      # Clipboard
      wl-clipboard

      # Brightness (XF86MonBrightnessUp/Down keybinds)
      brightnessctl

      # Cursor
      bibata-cursors

      # vdhcoapp
      # nur.repos.charmbracelet.crush

      # claude-code
      # opencode

      lsfg-vk
      lsfg-vk-ui
    ];

    programs = {
      home-manager.enable = true;
      brave.enable = true;
      librewolf.enable = true;
      obs-studio.enable = true;

      waybar.enable = true;
    };
    services = {
      network-manager-applet.enable = true;
      mako.enable = true;
      swayidle.enable = true;
      polkit-gnome.enable = true;
    };

    services.flatpak = {
      enable = true;
      update.onActivation = true;

      remotes = [
        {
          name = "flathub";
          location = "https://dl.flathub.org/repo/flathub.flatpakrepo";
        }
      ];
      packages = [
        "com.rustdesk.RustDesk"
        # "org.libreoffice.LibreOffice"
        "org.onlyoffice.desktopeditors"
        "org.kde.okular"
        "org.kde.dolphin"
        "org.kde.filelight"
        "com.vysp3r.ProtonPlus"
        "org.freecad.FreeCAD"
        "com.nextcloud.desktopclient.nextcloud"
      ];
      overrides.settings."org.kde.dolphin" = {
        Context.filesystems = [
          "/mnt/easyacc:rw"
          "/mnt/data:rw"
        ];
        # Flatpak Dolphin ships org.freedesktop.FileManager1.service but
        # Flatpak does not export it; let the sandbox own the name.
        "[Session Bus Policy]"."org.freedesktop.FileManager1" = "own";
      };
    };

    dconf.settings."org/gnome/desktop/interface".color-scheme = "prefer-dark";

    home.pointerCursor = {
      enable = true;
      package = pkgs.bibata-cursors;
      name = "Bibata-Modern-Classic";
      size = 24;
      gtk.enable = true;
    };

    gtk = {
      enable = true;
      gtk3.extraConfig.gtk-application-prefer-dark-theme = true;
      gtk4.extraConfig.gtk-application-prefer-dark-theme = true;
    };

    xdg.mimeApps = {
      enable = true;
      defaultApplications = {
        "application/pdf" = "org.kde.okular.desktop";
        "inode/directory" = "org.kde.dolphin.desktop";
      };
    };

    # Expose Flatpak Dolphin as the session's org.freedesktop.FileManager1
    # provider (used by "Show in folder" actions in apps such as Brave).
    xdg.dataFile."dbus-1/services/org.freedesktop.FileManager1.service".text = ''
      [D-BUS Service]
      Name=org.freedesktop.FileManager1
      Exec=${dolphinFlatpak} --daemon
    '';

    # Launch Dolphin through the wrapper so /mnt/easyacc is mounted before the
    # Flatpak sandbox is created.
    xdg.dataFile."applications/org.kde.dolphin.desktop".source = "${pkgs.makeDesktopItem {
      name = "org.kde.dolphin";
      desktopName = "Dolphin";
      genericName = "File Manager";
      comment = "Manage your files";
      exec = "${dolphinFlatpak} %u";
      icon = "org.kde.dolphin";
      terminal = false;
      categories = [
        "Qt"
        "KDE"
        "System"
        "FileTools"
        "FileManager"
      ];
      mimeTypes = [ "inode/directory" ];
      extraConfig = {
        StartupWMClass = "dolphin";
      };
    }}/share/applications/org.kde.dolphin.desktop";

    home.sessionVariables = {
      # We use lib.mkForce to resolve the conflict
      XDG_DATA_DIRS = lib.mkForce "$XDG_DATA_DIRS:/var/lib/flatpak/exports/share:$HOME/.local/share/flatpak/exports/share";
      NIXOS_OZONE_WL = "1";

      # NVIDIA Wayland - needed for the compositor to see/use the NVIDIA GPU
      GBM_BACKEND = "nvidia-drm";
      __GLX_VENDOR_LIBRARY_NAME = "nvidia";
      LIBVA_DRIVER_NAME = "nvidia";
      WLR_NO_HARDWARE_CURSORS = "1";

      QT_QPA_PLATFORMTHEME = "gtk3";
    };
  };
}
