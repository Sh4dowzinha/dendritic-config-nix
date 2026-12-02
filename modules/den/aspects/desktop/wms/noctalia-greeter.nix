{ lib, ... }: {
  den.aspects.desktop.noctalia-greeter = {
    nixos =
      { config, host, ... }:
      let
        stylixImage = if config ? stylix then config.stylix.image else null;
      in
      {
        services.displayManager.noctalia-greeter = {
          enable = true;

          settings = {
            keyboard = {
              layout = host.keyboard.layout or "us";
              numlock = true;
            };
          }
          // lib.optionalAttrs (stylixImage != null) {
            appearance.wallpaper = {
              path = lib.mkDefault "${stylixImage}";
              fill_mode = lib.mkDefault "crop";
            };
          };
        };
      };
  };
}
