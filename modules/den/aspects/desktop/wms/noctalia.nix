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
            setup_wizard_enabled = false;
          };

          wallpaper.enabled = false;
        };
      };
    };
  };
}
