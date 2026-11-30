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
        default = "Breeze";
        description = "Qt6 widget style (e.g. Breeze or Fusion).";
      };

      iconTheme = mkOption {
        type = types.nullOr types.str;
        default = null;
        description = "Icon theme name for Qt6/KDE apps (null follows Stylix polarity: breeze-dark or breeze).";
      };

      singleClickActivate = mkOption {
        type = types.bool;
        default = false;
        description = "Open items on single click in KDE/Qt views like Dolphin.";
      };
    };

    nixos =
      { pkgs, ... }:
      {
        # Links /lib/qt-6/plugins and /lib/qt-6/qml into /run/current-system/sw
        qt.enable = true;

        environment.systemPackages = with pkgs; [
          kdePackages.plasma-integration
          kdePackages.breeze
          kdePackages.breeze-icons
          kdePackages.qqc2-desktop-style
        ];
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
        hasStylix = config.lib ? stylix;
        colors = config.lib.stylix.colors;

        rgb = slot: "${colors."${slot}-rgb-r"},${colors."${slot}-rgb-g"},${colors."${slot}-rgb-b"}";

        iconTheme =
          if cfg.iconTheme != null then
            cfg.iconTheme
          else if hasStylix && config.stylix.polarity == "light" then
            "breeze"
          else
            "breeze-dark";

        colorGroups = ''
          [Colors:View]
          BackgroundAlternate=${rgb "base01"}
          BackgroundNormal=${rgb "base00"}
          DecorationFocus=${rgb "base0D"}
          DecorationHover=${rgb "base0D"}
          ForegroundActive=${rgb "base0D"}
          ForegroundInactive=${rgb "base04"}
          ForegroundLink=${rgb "base0D"}
          ForegroundNegative=${rgb "base08"}
          ForegroundNeutral=${rgb "base0A"}
          ForegroundNormal=${rgb "base05"}
          ForegroundPositive=${rgb "base0B"}
          ForegroundVisited=${rgb "base0E"}

          [Colors:Window]
          BackgroundAlternate=${rgb "base01"}
          BackgroundNormal=${rgb "base00"}
          DecorationFocus=${rgb "base0D"}
          DecorationHover=${rgb "base0D"}
          ForegroundActive=${rgb "base0D"}
          ForegroundInactive=${rgb "base04"}
          ForegroundLink=${rgb "base0D"}
          ForegroundNegative=${rgb "base08"}
          ForegroundNeutral=${rgb "base0A"}
          ForegroundNormal=${rgb "base05"}
          ForegroundPositive=${rgb "base0B"}
          ForegroundVisited=${rgb "base0E"}

          [Colors:Button]
          BackgroundAlternate=${rgb "base02"}
          BackgroundNormal=${rgb "base01"}
          DecorationFocus=${rgb "base0D"}
          DecorationHover=${rgb "base0D"}
          ForegroundActive=${rgb "base0D"}
          ForegroundInactive=${rgb "base04"}
          ForegroundLink=${rgb "base0D"}
          ForegroundNegative=${rgb "base08"}
          ForegroundNeutral=${rgb "base0A"}
          ForegroundNormal=${rgb "base05"}
          ForegroundPositive=${rgb "base0B"}
          ForegroundVisited=${rgb "base0E"}

          [Colors:Selection]
          BackgroundAlternate=${rgb "base0D"}
          BackgroundNormal=${rgb "base0D"}
          DecorationFocus=${rgb "base0D"}
          DecorationHover=${rgb "base0D"}
          ForegroundActive=${rgb "base00"}
          ForegroundInactive=${rgb "base01"}
          ForegroundLink=${rgb "base00"}
          ForegroundNegative=${rgb "base08"}
          ForegroundNeutral=${rgb "base0A"}
          ForegroundNormal=${rgb "base00"}
          ForegroundPositive=${rgb "base0B"}
          ForegroundVisited=${rgb "base0E"}

          [Colors:Tooltip]
          BackgroundAlternate=${rgb "base01"}
          BackgroundNormal=${rgb "base01"}
          DecorationFocus=${rgb "base0D"}
          DecorationHover=${rgb "base0D"}
          ForegroundActive=${rgb "base0D"}
          ForegroundInactive=${rgb "base04"}
          ForegroundLink=${rgb "base0D"}
          ForegroundNegative=${rgb "base08"}
          ForegroundNeutral=${rgb "base0A"}
          ForegroundNormal=${rgb "base05"}
          ForegroundPositive=${rgb "base0B"}
          ForegroundVisited=${rgb "base0E"}

          [Colors:Header]
          BackgroundAlternate=${rgb "base00"}
          BackgroundNormal=${rgb "base01"}
          DecorationFocus=${rgb "base0D"}
          DecorationHover=${rgb "base0D"}
          ForegroundActive=${rgb "base0D"}
          ForegroundInactive=${rgb "base04"}
          ForegroundLink=${rgb "base0D"}
          ForegroundNegative=${rgb "base08"}
          ForegroundNeutral=${rgb "base0A"}
          ForegroundNormal=${rgb "base05"}
          ForegroundPositive=${rgb "base0B"}
          ForegroundVisited=${rgb "base0E"}

          [Colors:Complementary]
          BackgroundAlternate=${rgb "base01"}
          BackgroundNormal=${rgb "base00"}
          DecorationFocus=${rgb "base0D"}
          DecorationHover=${rgb "base0D"}
          ForegroundActive=${rgb "base0D"}
          ForegroundInactive=${rgb "base04"}
          ForegroundLink=${rgb "base0D"}
          ForegroundNegative=${rgb "base08"}
          ForegroundNeutral=${rgb "base0A"}
          ForegroundNormal=${rgb "base05"}
          ForegroundPositive=${rgb "base0B"}
          ForegroundVisited=${rgb "base0E"}
        '';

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
        home.sessionVariables = {
          QT_QPA_PLATFORMTHEME = "kde";
          QT_QUICK_CONTROLS_STYLE = "org.kde.desktop";
          QT_QUICK_CONTROLS_FALLBACK_STYLE = "Fusion";
        };

        xdg.dataFile = lib.optionalAttrs hasStylix {
          "color-schemes/Stylix.colors".source = colorSchemeFile;
        };

        xdg.configFile."kdeglobals".text = ''
          [General]
          ${lib.optionalString hasStylix ''
            ColorScheme=Stylix
            Name=Stylix
          ''}font=${mkQtFont fontsCfg.sansSerif.name fontsCfg.sizes.desktop 400}
          fixed=${mkQtFont fontsCfg.monospace.name fontsCfg.sizes.desktop 400}
          menuFont=${mkQtFont fontsCfg.sansSerif.name fontsCfg.sizes.desktop 400}
          toolBarFont=${mkQtFont fontsCfg.sansSerif.name fontsCfg.sizes.desktop 400}
          smallestReadableFont=${mkQtFont fontsCfg.sansSerif.name fontsCfg.sizes.small 400}

          [Icons]
          Theme=${iconTheme}

          [KDE]
          SingleClick=${lib.boolToString cfg.singleClickActivate}
          widgetStyle=${cfg.style}

          [WM]
          activeFont=${mkQtFont fontsCfg.sansSerif.name fontsCfg.sizes.desktop 700}
          ${lib.optionalString hasStylix wmColors}
          ${lib.optionalString hasStylix colorGroups}
        '';
      };
  };
}
