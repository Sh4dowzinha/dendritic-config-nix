{ den, lib, ... }:
{
  den.aspects.desktop.hyprland = {
    includes = with den.aspects; [
      desktop.wayland
      desktop.uwsm
      desktop.noctalia
      desktop.noctalia-greeter
      desktop.style.cursor
      desktop.style.qt
      desktop.style.gtk

      applications.fileManager.dolphin
    ];

    nixos =
      { pkgs, ... }:
      {
        services.displayManager.noctalia-greeter.settings.session.default =
          lib.mkDefault "Hyprland (uwsm-managed)";

        security = {
          polkit.enable = true;
          pam.services = {
            login.enableGnomeKeyring = true;
            greetd.enableGnomeKeyring = true;
          };
        };

        services.gnome.gnome-keyring.enable = true;

        xdg.portal = {
          enable = true;
          config.hyprland = {
            default = [
              "hyprland"
              "gtk"
            ];
            "org.freedesktop.impl.portal.Secret" = [ "gnome-keyring" ];
          };
          extraPortals = with pkgs; [
            xdg-desktop-portal-gtk
          ];
        };

        programs.hyprland = {
          enable = true;
          withUWSM = true;
        };
      };

    homeManager =
      { host, ... }:
      {
        wayland.windowManager.hyprland = {
          enable = true;
          package = null;
          portalPackage = null;
          systemd.enable = false;

          settings.config.input.kb_layout = host.keyboard.layout or "us";

          extraLuaFiles = {
            binds = {
              autoLoad = true;
              content = ./lua/binds.lua;
            };
            "90-noctalia-theme" = {
              autoLoad = true;
              content = ''
                local ok, noctalia = pcall(require, "noctalia")
                if ok and type(noctalia) == "table" and noctalia.apply_theme then
                  noctalia.apply_theme()
                end
              '';
            };
          };
        };
      };
  };
}
