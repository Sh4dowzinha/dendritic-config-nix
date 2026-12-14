{
  den.aspects.core.system.appimage = {
    nixos = _: {
      programs.appimage = {
        enable = true;
        binfmt = true;
      };
    };
  };
}
