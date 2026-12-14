{
  den.aspects.core.security = {
    nixos = _: {
      security = {
        polkit = {
          enable = true;
          enablePkexecWrapper = true;
        };

        tpm2.enable = true;
      };
    };
  };
}
