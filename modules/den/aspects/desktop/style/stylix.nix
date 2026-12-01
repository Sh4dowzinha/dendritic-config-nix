{
  inputs,
  lib,
  rootPath,
  ...
}:
let
  inherit (lib) mkOption types;

  defaultScheme = "gruvbox-dark-hard";
  defaultPolarity = "dark";
  defaultImage = rootPath + "/assets/wallpapers/nixos.png";

  availableSchemes =
    if inputs ? base16-schemes then
      lib.pipe (builtins.readDir (inputs.base16-schemes + "/base16")) [
        (lib.filterAttrs (name: type: type == "regular" && lib.hasSuffix ".yaml" name))
        builtins.attrNames
        (map (lib.removeSuffix ".yaml"))
      ]
    else
      [ ];

  schemeType =
    if availableSchemes != [ ] then
      types.nullOr (types.either (types.enum ([ "wallpaper" ] ++ availableSchemes)) types.path)
    else
      types.nullOr (types.either types.str types.path);

  resolveScheme =
    scheme:
    if builtins.isPath scheme || lib.hasPrefix "/" scheme then
      scheme
    else
      inputs.base16-schemes + "/base16/${scheme}.yaml";
in
{
  flake-file.inputs = {
    stylix = {
      # Temporary 26.11 pin; replace with "github:nix-community/stylix/release-26.11" once branched
      url = "github:nix-community/stylix/3482216365d1a373c31b5d500a8671ff78f66a10";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        flake-parts.follows = "flake-parts";
        tinted-schemes.follows = "base16-schemes";
      };
    };

    stylix-unstable = {
      url = "github:nix-community/stylix";
      inputs = {
        nixpkgs.follows = "nixpkgs-unstable";
        flake-parts.follows = "flake-parts";
        tinted-schemes.follows = "base16-schemes";
      };
    };

    base16-schemes = {
      url = "github:tinted-theming/schemes";
      flake = false;
    };
  };

  den.aspects.desktop.style.stylix = {
    # Exposed on both host.settings (system/greeter/fallback) and user.settings (per-user overrides)
    settings = {
      scheme = mkOption {
        type = schemeType;
        default = null;
        example = "tokyo-night-storm";
        description = ''
          Base16 scheme name from base16-schemes/base16 (without .yaml), a path to a custom
          Base16 YAML file, "wallpaper" to derive colors from `image` (requires IFD),
          or null to inherit from host / default (${defaultScheme}).
        '';
      };

      polarity = mkOption {
        type = types.nullOr (
          types.enum [
            "either"
            "dark"
            "light"
          ]
        );
        default = null;
        description = "Theme polarity for Stylix targets (null inherits from host / default).";
      };

      image = mkOption {
        type = types.nullOr types.path;
        default = null;
        description = "Declarative wallpaper path (set per user; null inherits from host / default assets/wallpapers/nixos.png).";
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

        hostCfg = host.settings.desktop.style.stylix;
        fontsCfg = host.settings.desktop.style.fonts;

        hostScheme = if hostCfg.scheme != null then hostCfg.scheme else defaultScheme;
        hostPolarity = if hostCfg.polarity != null then hostCfg.polarity else defaultPolarity;
        hostImage = if hostCfg.image != null then hostCfg.image else defaultImage;

        toStylixFont = font: {
          inherit (font) name;
          package = lib.getAttrFromPath (lib.splitString "." font.package) pkgs;
        };

        baseStylix = {
          enable = true;
          autoEnable = true;

          polarity = hostPolarity;
          image = hostImage;

          fonts =
            (lib.genAttrs [
              "monospace"
              "sansSerif"
              "serif"
              "emoji"
            ] (role: toStylixFont fontsCfg.${role}))
            // {
              sizes = {
                desktop = fontsCfg.sizes.desktop;
                applications = fontsCfg.sizes.desktop;
                popups = fontsCfg.sizes.desktop;
                terminal = fontsCfg.sizes.terminal;
              };
            };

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

          opacity.terminal = 0.8;

          homeManagerIntegration = {
            autoImport = true;
            followSystem = true;
          };
        }
        // lib.optionalAttrs (hostScheme != "wallpaper") {
          base16Scheme = resolveScheme hostScheme;
        };
      in
      {
        imports = [ stylixInput.nixosModules.stylix ];

        assertions = [
          {
            assertion = hostScheme != "wallpaper" || hostImage != null;
            message = "host.settings.desktop.style.stylix.scheme = \"wallpaper\" requires host.settings.desktop.style.stylix.image to be set.";
          }
        ];

        stylix = lib.mkMerge ([ baseStylix ] ++ lib.flatten stylix-nixos);
      };

    homeManager =
      {
        host,
        user,
        lib,
        stylix-hm ? [ ],
        ...
      }:
      let
        hostCfg = host.settings.desktop.style.stylix;
        userCfg = user.settings.desktop.style.stylix;

        effectiveScheme =
          if userCfg.scheme != null then
            userCfg.scheme
          else if hostCfg.scheme != null then
            hostCfg.scheme
          else
            defaultScheme;

        hostImage = if hostCfg.image != null then hostCfg.image else defaultImage;
        effectiveImage = if userCfg.image != null then userCfg.image else hostImage;
        imageDiffersFromHost = userCfg.image != null && userCfg.image != hostImage;

        userStylix =
          lib.optionalAttrs imageDiffersFromHost {
            inherit (userCfg) image;
          }
          // lib.optionalAttrs (userCfg.polarity != null) {
            inherit (userCfg) polarity;
          }
          //
            lib.optionalAttrs
              (effectiveScheme != "wallpaper" && (userCfg.scheme != null || imageDiffersFromHost))
              {
                base16Scheme = resolveScheme effectiveScheme;
              };
      in
      {
        assertions = [
          {
            assertion = effectiveScheme != "wallpaper" || effectiveImage != null;
            message = "user.settings.desktop.style.stylix.scheme = \"wallpaper\" requires an image to be set on the user (or host).";
          }
          {
            assertion =
              !(userCfg.scheme == "wallpaper" && hostCfg.scheme != "wallpaper" && !imageDiffersFromHost);
            message = "Cannot derive a user palette from the same image as the host while the host pins a static base16Scheme; set a distinct user image or set host scheme = \"wallpaper\".";
          }
        ];

        stylix = lib.mkMerge ([ userStylix ] ++ lib.flatten stylix-hm);
      };
  };
}
