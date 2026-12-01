{
  den.aspects.applications.terminals.kitty = {
    homeManager =
      {
        config,
        ...
      }:
      {
        programs.kitty = {
          enable = true;

          shellIntegration = {
            enableBashIntegration = config.programs.bash.enable;
            enableFishIntegration = config.programs.fish.enable;
            enableZshIntegration = config.programs.zsh.enable;
          };

          settings = {
            # Cursor
            cursor_shape = "beam";
            cursor_trail = 1;

            # Padding
            window_margin_width = 21.75;

            # No stupid close confirmation
            confirm_os_window_close = 0;

            enable_audio_bell = "no";
            scrollback_lines = "10000";
          };

          keybindings = {
            "ctrl+backspace" = "send_text all \\x17";
            "ctrl+delete" = "send_text all \\ed";
            "ctrl+v" = "paste_from_clipboard";
            "ctrl+shift+left" = "none";
            "ctrl+shift+right" = "none";
          };
        };
      };
  };
}
