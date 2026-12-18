{
  den.aspects.applications.dev.networking.wireshark = {
    nixos =
      {
        pkgs,
        resolved-users ? [ ],
        lib,
        ...
      }:
      {
        programs.wireshark = {
          enable = true;
          package = pkgs.wireshark;
        };

        users.users = lib.genAttrs (map (u: u.userName or u.name) resolved-users) (_: {
          extraGroups = [ "wireshark" ];
        });
      };
  };
}
