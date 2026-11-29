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
      colorScheme = mkOption {
        type = types.str;
        default = ".local/share/color-schemes/noctalia.colors";
        description = "KColorScheme path relative to the user's home directory.";
      };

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

    nixos =
      { pkgs, ... }:
      {
        # Links /lib/qt-6/plugins and /lib/qt-6/qml into /run/current-system/sw
        qt.enable = true;

        environment.systemPackages = with pkgs; [
          hyprqt6engine
          kdePackages.breeze
          kdePackages.breeze-icons
          kdePackages.qqc2-desktop-style
        ];
      };

    homeManager =
      { config, host, ... }:
      let
        cfg = host.settings.desktop.style.qt;
        fontsCfg = host.settings.desktop.style.fonts;
        desktopSize = toString fontsCfg.sizes.desktop;
      in
      {
        # Exported into UWSM via ~/.config/uwsm/env -> hm-session-vars.sh
        home.sessionVariables = {
          QT_QPA_PLATFORMTHEME = "hyprqt6engine";
          QT_QUICK_CONTROLS_STYLE = "org.kde.desktop";
          QT_QUICK_CONTROLS_FALLBACK_STYLE = "Fusion";
        };

        xdg.configFile."hypr/hyprqt6engine.conf".text = ''
          theme {
            color_scheme = ${config.home.homeDirectory}/${cfg.colorScheme}
            icon_theme = ${cfg.iconTheme}
            style = ${cfg.style}
            font = ${fontsCfg.sansSerif.name}
            font_size = ${desktopSize}
            font_fixed = ${fontsCfg.monospace.name}
            font_fixed_size = ${desktopSize}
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
