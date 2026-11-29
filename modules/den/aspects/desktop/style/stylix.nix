{
  inputs,
  lib,
  ...
}:
let
  inherit (lib) mkOption types;
in
{
  flake-file.inputs = {
    stylix = {
      url = "github:nix-community/stylix/release-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    stylix-unstable = {
      url = "github:nix-community/stylix";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };

    base16-schemes = {
      url = "github:tinted-theming/schemes";
      flake = false;
    };
  };

  den.aspects.desktop.style.stylix = {
    settings = {
      scheme = mkOption {
        type = types.str;
        default = "tokyo-night-dark";
        description = "Base16 scheme name from base16-schemes/base16 (without .yaml).";
      };

      polarity = mkOption {
        type = types.enum [
          "dark"
          "light"
        ];
        default = "dark";
        description = "Theme polarity for Stylix targets.";
      };

      image = mkOption {
        type = types.nullOr types.path;
        default = null;
        description = "Optional declarative wallpaper path (colors stay pinned to base16Scheme).";
      };
    };

    nixos =
      {
        host,
        lib,
        pkgs,
        stylix-nixos ? [ ],
        ...
      }:
      let
        stylixInput = if host.channel == "nixos-unstable" then inputs.stylix-unstable else inputs.stylix;

        cfg = host.settings.desktop.style.stylix;
        fontsCfg = host.settings.desktop.style.fonts;

        toStylixFont = font: {
          inherit (font) name;
          package = lib.getAttrFromPath (lib.splitString "." font.package) pkgs;
        };

        baseStylix = {
          enable = true;
          autoEnable = true;

          polarity = cfg.polarity;
          base16Scheme = "${inputs.base16-schemes}/base16/${cfg.scheme}.yaml";

          fonts = lib.genAttrs [
            "monospace"
            "sansSerif"
            "serif"
            "emoji"
          ] (role: toStylixFont fontsCfg.${role});

          cursor = {
            package = pkgs.bibata-cursors;
            name = "Bibata-Modern-Classic";
            size = 24;
          };

          icons = {
            enable = true;
            package = pkgs.kdePackages.breeze-icons;
            dark = "breeze-dark";
            light = "breeze";
          };

          homeManagerIntegration = {
            autoImport = true;
            followSystem = true;
          };
        }
        // lib.optionalAttrs (cfg.image != null) {
          inherit (cfg) image;
        };
      in
      {
        imports = [ stylixInput.nixosModules.stylix ];

        stylix = lib.mkMerge ([ baseStylix ] ++ lib.flatten stylix-nixos);
      };

    homeManager =
      {
        lib,
        stylix-hm ? [ ],
        ...
      }:
      {
        stylix = lib.mkMerge (lib.flatten stylix-hm);
      };
  };
}
