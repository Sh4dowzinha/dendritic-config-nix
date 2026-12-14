{ lib, ... }:
let
  inherit (lib) mkOption types;

  mkFontOption =
    {
      role,
      defaultName,
      defaultPackage,
    }:
    mkOption {
      type = types.submodule {
        options = {
          name = mkOption {
            type = types.str;
            default = defaultName;
            description = "Fontconfig family name for the ${role} font.";
          };

          package = mkOption {
            type = types.str;
            default = defaultPackage;
            description = "Dot-separated nixpkgs attribute path providing the ${role} font.";
          };
        };
      };
      default = { };
      description = "Default ${role} font family and nixpkgs package path.";
    };

  resolvePkg = pkgs: path: lib.getAttrFromPath (lib.splitString "." path) pkgs;
in
{
  den.aspects.desktop.style.fonts = {
    # Keep fontconfig ownership here (preserves Symbols Nerd Font + CJK fallbacks)
    stylix-nixos.targets.fontconfig.enable = false;

    settings = {
      monospace = mkFontOption {
        role = "monospace";
        defaultName = "JetBrainsMono Nerd Font";
        defaultPackage = "nerd-fonts.jetbrains-mono";
      };

      sansSerif = mkFontOption {
        role = "sans-serif";
        defaultName = "Noto Sans";
        defaultPackage = "noto-fonts";
      };

      serif = mkFontOption {
        role = "serif";
        defaultName = "Noto Serif";
        defaultPackage = "noto-fonts";
      };

      emoji = mkFontOption {
        role = "emoji";
        defaultName = "Noto Color Emoji";
        defaultPackage = "noto-fonts-color-emoji";
      };

      sizes = mkOption {
        type = types.submodule {
          options = {
            desktop = mkOption {
              type = types.int;
              default = 11;
              description = "Base UI font point size (Qt, KDE Plasma).";
            };

            small = mkOption {
              type = types.int;
              default = 10;
              description = "Small UI font point size (tooltips, secondary labels).";
            };

            terminal = mkOption {
              type = types.number;
              default = 11;
              description = "Terminal emulator font size (supports fractional sizes in Kitty).";
            };
          };
        };
        default = { };
        description = "Default font sizes shared across UI toolkits and terminals.";
      };

      cjk = mkOption {
        type = types.bool;
        default = true;
        description = "Install noto-fonts-cjk for CJK glyph coverage.";
      };
    };

    nixos =
      { host, pkgs, ... }:
      let
        cfg = host.settings.desktop.style.fonts;
        pkg = resolvePkg pkgs;

        # First entry sets the glyph style for untagged CJK text (JP, SC, TC, HK, KR)
        cjkRegions = [
          "JP"
          "SC"
          "TC"
          "HK"
          "KR"
        ];
        cjkFamilies = prefix: lib.optionals cfg.cjk (map (region: "${prefix} ${region}") cjkRegions);
      in
      {
        fonts = {
          enableDefaultPackages = false;
          fontDir.enable = true;

          packages = lib.unique (
            [
              (pkg cfg.monospace.package)
              (pkg cfg.sansSerif.package)
              (pkg cfg.serif.package)
              (pkg cfg.emoji.package)

              # Fallbacks, metric-compatible MS replacements, and UI icons
              pkgs.nerd-fonts.symbols-only
              pkgs.noto-fonts
              pkgs.liberation_ttf
              pkgs.material-symbols
            ]
            ++ lib.optionals cfg.cjk [
              pkgs.noto-fonts-cjk-sans
              pkgs.noto-fonts-cjk-serif
            ]
          );

          fontconfig = {
            enable = true;
            useEmbeddedBitmaps = true;
            defaultFonts = {
              monospace = lib.mkDefault (
                lib.unique (
                  [
                    cfg.monospace.name
                    "Symbols Nerd Font Mono"
                  ]
                  ++ cjkFamilies "Noto Sans Mono CJK"
                )
              );
              sansSerif = lib.mkDefault (
                lib.unique (
                  [
                    cfg.sansSerif.name
                    "Noto Sans"
                  ]
                  ++ cjkFamilies "Noto Sans CJK"
                )
              );
              serif = lib.mkDefault (
                lib.unique (
                  [
                    cfg.serif.name
                  ]
                  ++ cjkFamilies "Noto Serif CJK"
                )
              );
              emoji = lib.mkDefault [
                cfg.emoji.name
              ];
            };
          };
        };
      };

    homeManager = _: {
      fonts.fontconfig.enable = true;
    };
  };
}
