{ lib, ... }:
{
  den.aspects.desktop.noctalia = {
    nixos = {
      services = {
        upower.enable = lib.mkDefault true;
        power-profiles-daemon.enable = lib.mkDefault true;
      };
    };

    homeManager = {
      programs.noctalia = {
        enable = true;
        systemd.enable = true;

        settings = {
          shell = {
            launch_apps_as_systemd_services = true;
          };

          theme = {
            mode = "dark";
            source = "wallpaper";
            wallpaper_scheme = "m3-content";
            sync_color_scheme = true;

            templates = {
              enable_builtin_templates = true;
              builtin_ids = [
                "gtk3"
                "gtk4"
                "kcolorscheme"
                "hyprland"
                "kitty"
              ];
            };
          };
        };
      };
    };

    persistHome.directories = [
      ".local/state/noctalia"
    ];
  };
}
