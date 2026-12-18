{
  inputs,
  ...
}:
let
  config = {
    allowUnfree = true;
  };

  # Deduplicate named overlay attrsets by key (safe on multi-user useGlobalPkgs
  # hosts) while remaining compatible with any legacy unnamed overlay functions.
  collectOverlays =
    lib: raw:
    let
      entries = lib.flatten raw;
      named = builtins.filter builtins.isAttrs entries;
      unnamed = builtins.filter builtins.isFunction entries;
    in
    builtins.attrValues (lib.mergeAttrsList named) ++ unnamed;
in
{
  den.aspects.core.nix.nixpkgs = {
    # Shared base overlays contributed through the nixpkgs-overlays quirk.
    # `local` uses den's `self'.packages` to avoid re-entering the flake outputs fixpoint.
    nixpkgs-overlays =
      { self', ... }:
      {
        local = _final: _prev: { local = self'.packages; };
        unstable = final: _prev: {
          unstable = import inputs.nixpkgs-unstable {
            inherit (final.stdenv.hostPlatform) system;
            inherit (final) config;
          };
        };
      };

    nixos =
      {
        nixpkgs-overlays ? [ ],
        lib,
        ...
      }:
      {
        nixpkgs = {
          inherit config;
          overlays = collectOverlays lib nixpkgs-overlays;
        };
      };

    # Only applies when useGlobalPkgs = false; otherwise Home Manager inherits
    # the host's pkgs and setting nixpkgs.* here trips HM's assertion.
    homeManager =
      {
        host,
        nixpkgs-overlays ? [ ],
        lib,
        ...
      }:
      lib.optionalAttrs (!(host.settings.core.users.home-manager-shared.useGlobalPkgs or true)) {
        nixpkgs = {
          inherit config;
          overlays = collectOverlays lib nixpkgs-overlays;
        };
      };
  };
}
