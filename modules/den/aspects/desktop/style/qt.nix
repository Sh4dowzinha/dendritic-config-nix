{ lib, ... }:
let
  inherit (lib) mkOption types;

  # Qt6 QFont::toString() 16-field format (400 = Regular, 700 = Bold)
  mkQtFont =
    family: size: weight:
    "${family},${toString size},-1,5,${toString weight},0,0,0,0,0,0,0,0,0,0,1";
in
{
  den.aspects.desktop.style.qt = {
    # plasma-integration + declarative kdeglobals own Qt6 and KColorScheme theming
    stylix-nixos.targets.qt.enable = false;
    stylix-hm.targets = {
      qt.enable = false;
      kde.enable = false;
    };

    settings = {
      style = mkOption {
        type = types.str;
        default = "Darkly";
        description = "Qt6 widget style (e.g. Darkly, Klassy, Breeze, or Fusion).";
      };

      iconTheme = mkOption {
        type = types.nullOr types.str;
        default = null;
        description = "Icon theme name for Qt6/KDE apps (null follows Stylix icons and polarity).";
      };

      singleClickActivate = mkOption {
        type = types.bool;
        default = false;
        description = "Open items on single click in KDE/Qt views like Dolphin.";
      };
    };

    nixos =
      { host, pkgs, ... }:
      let
        cfg = host.settings.desktop.style.qt;

        stylePackages = {
          Darkly = [ pkgs.darkly ];
          Klassy = [ pkgs.klassy ];
          Breeze = [ pkgs.kdePackages.breeze ];
          Fusion = [ ];
        };
      in
      {
        # Links /lib/qt-6/plugins and /lib/qt-6/qml into /run/current-system/sw
        qt.enable = true;

        environment.systemPackages =
          with pkgs;
          [
            kdePackages.plasma-integration
            kdePackages.breeze-icons
            kdePackages.qqc2-desktop-style
          ]
          ++ (stylePackages.${cfg.style} or [ ]);
      };

    homeManager =
      {
        config,
        host,
        pkgs,
        ...
      }:
      let
        cfg = host.settings.desktop.style.qt;
        fontsCfg = host.settings.desktop.style.fonts;
        colors = config.lib.stylix.colors;

        rgb = slot: "${colors."${slot}-rgb-r"},${colors."${slot}-rgb-g"},${colors."${slot}-rgb-b"}";

        sansName = fontsCfg.sansSerif.name;
        monoName = fontsCfg.monospace.name;
        desktopSize = fontsCfg.sizes.desktop or config.stylix.fonts.sizes.desktop;
        smallSize = fontsCfg.sizes.small or (lib.max 6 (desktopSize - 2));

        iconTheme =
          if cfg.iconTheme != null then
            cfg.iconTheme
          else if config.stylix.icons.enable then
            if config.stylix.polarity == "light" then config.stylix.icons.light else config.stylix.icons.dark
          else if config.stylix.polarity == "light" then
            "breeze"
          else
            "breeze-dark";

        mkColorGroup =
          name:
          {
            bgNormal ? "base00",
            bgAlt ? "base01",
            fgNormal ? "base05",
            fgActive ? "base0D",
            fgInactive ? "base04",
            fgLink ? "base0D",
          }:
          ''
            [Colors:${name}]
            BackgroundAlternate=${rgb bgAlt}
            BackgroundNormal=${rgb bgNormal}
            DecorationFocus=${rgb "base0D"}
            DecorationHover=${rgb "base0D"}
            ForegroundActive=${rgb fgActive}
            ForegroundInactive=${rgb fgInactive}
            ForegroundLink=${rgb fgLink}
            ForegroundNegative=${rgb "base08"}
            ForegroundNeutral=${rgb "base0A"}
            ForegroundNormal=${rgb fgNormal}
            ForegroundPositive=${rgb "base0B"}
            ForegroundVisited=${rgb "base0E"}
          '';

        colorGroups = lib.concatStringsSep "\n" [
          (mkColorGroup "View" { })
          (mkColorGroup "Window" { })
          (mkColorGroup "Button" {
            bgNormal = "base01";
            bgAlt = "base02";
          })
          (mkColorGroup "Selection" {
            bgNormal = "base0D";
            bgAlt = "base0D";
            fgNormal = "base00";
            fgActive = "base00";
            fgInactive = "base01";
            fgLink = "base00";
          })
          (mkColorGroup "Tooltip" {
            bgNormal = "base01";
            bgAlt = "base01";
          })
          (mkColorGroup "Header" {
            bgNormal = "base01";
            bgAlt = "base00";
          })
          (mkColorGroup "Complementary" { })
        ];

        wmColors = ''
          activeBackground=${rgb "base01"}
          activeBlend=${rgb "base0D"}
          activeForeground=${rgb "base05"}
          inactiveBackground=${rgb "base00"}
          inactiveBlend=${rgb "base03"}
          inactiveForeground=${rgb "base04"}
        '';

        colorSchemeFile = pkgs.writeText "Stylix.colors" ''
          [General]
          ColorScheme=Stylix
          Name=Stylix

          ${colorGroups}
          [WM]
          ${wmColors}
        '';
      in
      {
        # Exported into UWSM via ~/.config/uwsm/env -> hm-session-vars.sh
        home.sessionVariables = {
          QT_QPA_PLATFORMTHEME = "kde";
          QT_QUICK_CONTROLS_STYLE = "org.kde.desktop";
          QT_QUICK_CONTROLS_FALLBACK_STYLE = "Fusion";
        };

        xdg.dataFile."color-schemes/Stylix.colors".source = colorSchemeFile;

        xdg.configFile."kdeglobals".text = ''
          [General]
          ColorScheme=Stylix
          Name=Stylix
          font=${mkQtFont sansName desktopSize 400}
          fixed=${mkQtFont monoName desktopSize 400}
          menuFont=${mkQtFont sansName desktopSize 400}
          toolBarFont=${mkQtFont sansName desktopSize 400}
          smallestReadableFont=${mkQtFont sansName smallSize 400}

          [Icons]
          Theme=${iconTheme}

          [KDE]
          SingleClick=${lib.boolToString cfg.singleClickActivate}
          widgetStyle=${cfg.style}

          [WM]
          activeFont=${mkQtFont sansName desktopSize 700}
          ${wmColors}
          ${colorGroups}
        '';
      };
  };
}
