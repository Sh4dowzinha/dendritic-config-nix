{ inputs, ... }: {

  imports = [
    inputs.flake-file.flakeModules.dendritic
  ];

  flake-file = {
    description = ''
      My personal nix flake, heavily inspired by sini's nix config.
    '';

    prune-lock.enable = true;

    inputs = {
      nixpkgs.url = "github:nixos/nixpkgs/nixos-26.11";
      nixpkgs-unstable.url = "github:nixos/nixpkgs/nixos-unstable";

      den.url = "github:denful/den";

      files.url = "github:sini/files";

      git-hooks-nix = {
        url = "github:cachix/git-hooks.nix";
        inputs.nixpkgs.follows = "nixpkgs-unstable";
      };

      home-manager = {
        url = "github:nix-community/home-manager/release-26.11";
        inputs.nixpkgs.follows = "nixpkgs";
      };

      home-manager-unstable = {
        url = "github:nix-community/home-manager";
        inputs.nixpkgs.follows = "nixpkgs-unstable";
      };

      import-tree.url = "github:vic/import-tree";

      pkgs-by-name-for-flake-parts.url = "github:drupol/pkgs-by-name-for-flake-parts";
    };
  };
}
