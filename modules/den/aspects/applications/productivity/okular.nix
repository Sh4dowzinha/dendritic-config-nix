{ den, ... }:
{
  den.aspects.applications.productivity.okular = {
    homeManager =
      {
        user,
        lib,
        pkgs,
        ...
      }:
      let
        hasPlasmaManager = user.hasAspect den.aspects.desktop.plasma-manager;
      in
      lib.optionalAttrs hasPlasmaManager {
        programs.okular = {
          enable = true;
          performance.memoryUsage = "Aggressive";
          general = {
            obeyDrm = false;
            openFileInTabs = true;
          };
        };
      }
      // lib.optionalAttrs (!hasPlasmaManager) {
        home.packages = [ pkgs.kdePackages.okular ];

        # Replicates plasma-manager's programs.okular settings outside Plasma
        xdg.configFile."okularpartrc".text = ''
          [Core General]
          ObeyDRM=false

          [Core Performance]
          MemoryLevel=Aggressive

          [General]
          ShellOpenFileInTabs=true
        '';
      };

    # Preserve annotations, bookmarks, and reading positions across tmpfs reboots
    persistHome.directories = [
      ".local/share/okular"
    ];
  };
}
