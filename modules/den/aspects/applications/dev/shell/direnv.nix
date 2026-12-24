{
  den.aspects.applications.dev.shell.direnv = {
    homeManager = { config, ... }: {
      programs = {
        direnv = {
          enable = true;
          nix-direnv.enable = true;
          config.global.warn_timeout = 0;
          enableBashIntegration = config.programs.bash.enable;
          enableZshIntegration = config.programs.zsh.enable;
          enableFishIntegration = config.programs.fish.enable;
          enableNushellIntegration = config.programs.nushell.enable;
        };

        git.ignores = [
          ".envrc"
          ".direnv"
        ];
      };
    };

    persistHome.directories = [
      ".local/share/direnv"
    ];
  };
}
