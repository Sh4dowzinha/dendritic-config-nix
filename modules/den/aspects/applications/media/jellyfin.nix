{
  den.aspects.applications.media.jellyfin = {
    homeManager =
      { pkgs, ... }:
      {
        home.packages = with pkgs; [
          jellyfin-desktop
        ];
      };

    persistHome.directories = [
      ".local/share/jellyfin-desktop"
    ];
  };
}
