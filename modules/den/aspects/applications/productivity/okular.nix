{
  den.aspects.applications.productivity.okular = {
    homeManager =
      { pkgs, ... }:
      {
        home.packages = [ pkgs.kdePackages.okular ];
      };

    kconfig-settings."okularpartrc" = {
      "Core General".ObeyDRM = false;
      "Core Performance".MemoryLevel = "Aggressive";
      "General".ShellOpenFileInTabs = true;
    };

    # Preserve annotations, bookmarks, and reading positions across tmpfs reboots
    persistHome.directories = [
      ".local/share/okular"
    ];
  };
}
