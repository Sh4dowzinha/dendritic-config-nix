# modules/den/aspects/desktop/kde/plasma-manager.nix
{ inputs, ... }:
{
  flake-file.inputs = {
    plasma-manager = {
      url = "github:nix-community/plasma-manager";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        home-manager.follows = "home-manager";
      };
    };

    plasma-manager-unstable = {
      url = "github:nix-community/plasma-manager";
      inputs = {
        nixpkgs.follows = "nixpkgs-unstable";
        home-manager.follows = "home-manager-unstable";
      };
    };
  };

  den.aspects.desktop.plasma-manager = {
    homeManagerModules =
      { host, ... }:
      [
        (
          if host.channel == "nixos-unstable" then
            inputs.plasma-manager-unstable.homeModules.plasma-manager
          else
            inputs.plasma-manager.homeModules.plasma-manager
        )
      ];

    homeManager = _: {
      programs.plasma = {
        enable = true;
        immutableByDefault = true;
        overrideConfig = true;

        configFile = {
          "baloofilerc" = {
            "Basic Settings" = {
              "Indexing-Enabled" = {
                value = false;
              };
            };
          };

          kwalletrc.Wallet = {
            Enabled = false;
            "Prompt on Open" = false;
          };
        };
      };
    };
  };
}
