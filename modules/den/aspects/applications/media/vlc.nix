{
  den.aspects.applications.media.vlc = {
    homeManager =
      { pkgs, ... }:
      {
        home.packages = with pkgs; [
          vlc
        ];
      };

    persistHome.directories = [
      ".config/vlc"
      ".local/share/vlc"
    ];
  };
}
