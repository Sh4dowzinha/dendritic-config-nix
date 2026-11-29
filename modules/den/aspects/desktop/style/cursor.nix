# modules/den/aspects/desktop/style/cursor.nix
{
  den.aspects.desktop.style.cursor = {
    homeManager =
      { pkgs, ... }:
      {
        home.pointerCursor = {
          enable = true;
          package = pkgs.bibata-cursors;
          name = "Bibata-Modern-Classic";
          size = 24;
          gtk.enable = true;
          x11.enable = true;
          hyprcursor = {
            enable = true;
            size = 24;
          };
        };
      };
  };
}
