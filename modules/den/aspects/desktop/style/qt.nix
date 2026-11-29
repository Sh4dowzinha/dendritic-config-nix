{ inputs, lib, ... }:
let
  inherit (lib) mkOption types;
in
{
  flake-file.inputs.hyprqt6engine = {
    url = "github:hyprwm/hyprqt6engine";
    inputs.nixpkgs.follows = "nixpkgs-unstable";
  };

  den.aspects.desktop.style.qt = {
    # Builds hyprqt6engine against each host's own pkgs (and Qt6 ABI)
    nixpkgs-overlays = { ... }: [
      inputs.hyprqt6engine.overlays.default
    ];

    settings = {
      style = mkOption {
        type = types.str;
        default = "Breeze";
        description = "Qt6 widget style (e.g. Breeze or Fusion).";
      };

      iconTheme = mkOption {
        type = types.str;
        default = "breeze-dark";
        description = "Icon theme name for Qt6 applications.";
      };

      singleClickActivate = mkOption {
        type = types.bool;
        default = false;
        description = "Open items on single click in KDE/Qt views like Dolphin.";
      };
    };

    # hyprqt6engine owns Qt6 theming via our generated KColorScheme
    stylix-nixos.targets.qt.enable = false;
    stylix-hm.targets.qt.enable = false;

    nixos =
      { pkgs, ... }:
      {
        # Links /lib/qt-6/plugins into /run/current-system/sw and exports QT_PLUGIN_PATH
        qt.enable = true;

        environment.systemPackages = with pkgs; [
          hyprqt6engine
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
        desktopSize = if hasStylix then config.stylix.fonts.sizes.desktop else 10;

        colorSchemeFile = pkgs.writeText "Stylix.colors" ''
          [General]
          ColorScheme=Stylix
          Name=Stylix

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

          [WM]
          activeBackground=${rgb "base01"}
          activeBlend=${rgb "base0D"}
          activeForeground=${rgb "base05"}
          inactiveBackground=${rgb "base00"}
          inactiveBlend=${rgb "base03"}
          inactiveForeground=${rgb "base04"}
        '';
      in
      {
        # Exported into UWSM via ~/.config/uwsm/env -> hm-session-vars.sh
        home.sessionVariables = {
          QT_QPA_PLATFORMTHEME = "hyprqt6engine";
          QT_QUICK_CONTROLS_STYLE = "org.kde.desktop";
          QT_QUICK_CONTROLS_FALLBACK_STYLE = "Fusion";
        };

        xdg.dataFile = lib.optionalAttrs hasStylix {
          "color-schemes/Stylix.colors".source = colorSchemeFile;
        };

        xdg.configFile."hypr/hyprqt6engine.conf".text = ''
          theme {
            ${lib.optionalString hasStylix "color_scheme = ${colorSchemeFile}"}
            icon_theme = ${cfg.iconTheme}
            style = ${cfg.style}
            font = ${fontsCfg.sansSerif.name}
            font_size = ${toString desktopSize}
            font_fixed = ${fontsCfg.monospace.name}
            font_fixed_size = ${toString desktopSize}
          }

          misc {
            single_click_activate = ${lib.boolToString cfg.singleClickActivate}
            menus_have_icons = true
            shortcuts_for_context_menus = true
          }
        '';
      };
  };
}
