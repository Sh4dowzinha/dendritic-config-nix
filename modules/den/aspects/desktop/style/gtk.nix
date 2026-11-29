{
  den.aspects.desktop.style.gtk = {
    homeManager =
      { pkgs, ... }:
      {
        home.packages = with pkgs; [
          adw-gtk3
        ];
      };
  };
}
