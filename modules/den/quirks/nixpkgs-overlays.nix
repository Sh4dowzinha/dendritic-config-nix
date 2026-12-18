# nixpkgs overlays as a quirk: aspects contribute named overlays under
# `nixpkgs-overlays.<name> = final: prev: ...`; the os and home-manager
# consumers in core/nix/nixpkgs.nix deduplicate them by key per scope.
{ den, lib, ... }:
let
  inherit (den.lib.policy) pipe;
in
{
  den.quirks.nixpkgs-overlays.description = "Named nixpkgs overlays collected from aspects";

  # When a host shares its nixpkgs (home-manager.useGlobalPkgs), each user's
  # overlays project up to the host so the shared set includes them.
  den.policies.project-user-overlays =
    { user, host, ... }:
    lib.optionals host.settings.core.users.home-manager-shared.useGlobalPkgs [
      (pipe.from "nixpkgs-overlays" [ pipe.expose ])
    ];

  den.schema.user.includes = [ den.policies.project-user-overlays ];
}
