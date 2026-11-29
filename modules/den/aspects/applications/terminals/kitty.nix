{ den, ... }: {
  den.aspects.applications.terminals.kitty = {
    homeManager =
      {
        config,
        host,
        user,
        lib,
        ...
      }:
      let
        fontsCfg = host.settings.desktop.style.fonts;
      in
      {
        programs.kitty = {
          enable = true;

          font = {
            name = lib.mkDefault fontsCfg.monospace.name;
            size = lib.mkDefault fontsCfg.sizes.terminal;
          };

          shellIntegration = {
            enableBashIntegration = config.programs.bash.enable;
            enableFishIntegration = config.programs.fish.enable;
            enableZshIntegration = config.programs.zsh.enable;
          };

          settings = {
            repaint_delay = 8;
            input_delay = 0;
            sync_to_monitor = "no";
            confirm_os_window_close = "2";
            enable_audio_bell = "no";
            copy_on_select = "yes";
            cursor_trail = 3;
            scrollback_lines = "20000";
          };

          keybindings = {
            "ctrl+backspace" = "send_text all \\x17";
            "ctrl+delete" = "send_text all \\ed";
            "ctrl+v" = "paste_from_clipboard";
            "ctrl+shift+left" = "none";
            "ctrl+shift+right" = "none";
          };

          extraConfig = lib.mkIf (user.hasAspect den.aspects.desktop.noctalia) ''
            globinclude themes/noctalia.conf
          '';
        };
      };
  };
}
