{
  den.aspects.applications.shell.fish = {
    homeManager = _: {
      programs.fish = {
        enable = true;
        interactiveShellInit = ''
          set fish_greeting # Disable greeting
        '';
        generateCompletions = true;
        shellAbbrs = {
          c = "clear";
          gst = "git status";
          gsw = "git switch";
        };
      };
    };

    persistHome = {
      files = [
        {
          file = ".local/share/fish/fish_history";
          mode = "0600";
          how = "symlink";
        }
      ];
    };
  };
}
