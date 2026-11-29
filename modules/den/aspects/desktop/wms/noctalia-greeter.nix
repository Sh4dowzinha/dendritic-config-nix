{
  den.aspects.desktop.noctalia-greeter = {
    nixos =
      { host, ... }:
      {
        services.displayManager.noctalia-greeter = {
          enable = true;

          settings = {
            keyboard = {
              layout = host.keyboard.layout or "us";
              numlock = true;
            };
          };
        };
      };
  };
}
