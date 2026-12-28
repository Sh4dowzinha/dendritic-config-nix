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

        # temporary overlay until upstream fixes the issue
        flit-core-3-compat =
          _final: prev:
          let
            stablePkgs = inputs.nixpkgs.legacyPackages.${prev.stdenv.hostPlatform.system};
            flitCore3 = stablePkgs.python314Packages.flit-core;
            flitCore3IsV3 = prev.lib.versionOlder flitCore3.version "4";
          in
          {
            pythonPackagesExtensions = prev.pythonPackagesExtensions ++ [
              (
                _pyFinal: pyPrev:
                let
                  shouldPin =
                    flitCore3IsV3
                    && (pyPrev.python.pythonVersion or "") == "3.14"
                    && prev.lib.versionAtLeast (pyPrev.flit-core.version or "0") "4";
                in
                {
                  marshmallow =
                    if shouldPin && prev.lib.versionOlder (pyPrev.marshmallow.version or "999") "4" then
                      pyPrev.marshmallow.override { flit-core = flitCore3; }
                    else
                      pyPrev.marshmallow;

                  nkdfu =
                    if shouldPin && (pyPrev.nkdfu.version or "") == "0.2" then
                      pyPrev.nkdfu.override { flit-core = flitCore3; }
                    else
                      pyPrev.nkdfu;
                }
              )
            ];
          };

        # another temporary overlay until prusa upstream issue is solved
        prusa-slicer-compat =
          _final: prev:
          let
            stablePrusa = inputs.nixpkgs.legacyPackages.${prev.stdenv.hostPlatform.system}.prusa-slicer;
          in
          {
            prusa-slicer =
              if
                prev.lib.versionAtLeast prev.lib.trivial.release "27.05" && prev.prusa-slicer.version == "2.9.8"
              then
                stablePrusa
              else
                prev.prusa-slicer;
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
