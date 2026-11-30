{ den, ... }: {
  den.aspects.desktop.kde = {
    includes = with den.aspects; [
      applications.fileManager.dolphin
    ];

    stylix-nixos.targets = {
      qt.enable = false;
      gtk.enable = false;
    };

    stylix-hm.targets = {
      qt.enable = false;
      kde.enable = false;
      gtk.enable = false;
    };

    nixos = { pkgs, ... }: {
      environment.sessionVariables = {
        NIXOS_OZONE_WL = "1";
      };

      security.pam.services = {
        plasmalogin.enableGnomeKeyring = true;
      };

      xdg = {
        portal.config.kde = {
          default = [
            "kde"
            "gtk"
          ];

          "org.freedesktop.portal.FileChooser" = [ "kde" ];
          "org.freedesktop.portal.OpenURI" = [ "kde" ];
          "org.freedesktop.impl.portal.Secret" = [ "gnome-keyring" ]; # Use gnome-keyring instead of kwallet
        };

        terminal-exec.settings.KDE = [
          "org.kde.konsole.desktop"
        ];
      };

      services.desktopManager.plasma6.enable = true;
      services.displayManager.plasma-login-manager.enable = true;

      services.gnome.gnome-keyring.enable = true;

      programs.kde-pim.enable = false;
      environment.plasma6.excludePackages = with pkgs.kdePackages; [
        drkonqi
        discover
      ];
    };

    persistHome = {
      directories = [
        #".local/share/baloo"
      ];

      files = [
        ".config/kwinoutputconfig.json" # Preserve monitor settings
      ];
    };

    #cacheHome = {
    #  directories = [
    #  ];
    #};
  };
}
