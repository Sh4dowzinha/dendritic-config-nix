{ lib, ... }:
{
  den.aspects.desktop.noctalia = {
    nixos = _: {
      services = {
        upower.enable = lib.mkDefault true;
        power-profiles-daemon.enable = lib.mkDefault true;
      };
    };

    homeManager =
      { config, ... }:
      let
        stylixImage = if config ? stylix then config.stylix.image else null;
      in
      {
        programs.noctalia = {
          enable = true;
          systemd.enable = true;
          checkConfig = true;

          settings = {
            shell = {
              launch_apps_as_systemd_services = true;
              setup_wizard_enabled = false;
            };

            wallpaper = {
              enabled = true;
              fill_mode = "crop";
              transition_on_startup = false;
            }
            // lib.optionalAttrs (stylixImage != null) {
              default.path = lib.mkDefault "${stylixImage}";
            };
          };
        };
      };
  };
}
