{
  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";

    # Known-good kernel/NVIDIA stack for midgar (gen 51: Linux 7.2.9 + NVIDIA 595.104.02).
    # Keep separate from nixpkgs so the rest of the system can stay updated.
    nixpkgs-gpu = {
      url = "github:nixos/nixpkgs/7fd4004d0511991fff3a0524856a9be09e28c5f0";
      flake = false;
    };

    flake-parts.url = "github:hercules-ci/flake-parts";

    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    impermanence.url = "github:nix-community/impermanence";

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    lanzaboote = {
      url = "github:nix-community/lanzaboote/v1.1.0";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = inputs @ {
    self,
    flake-parts,
    ...
  }:
    flake-parts.lib.mkFlake {inherit inputs;} {
      systems = ["x86_64-linux"];

      imports = [
        ./parts/nixos-modules/base.nix
        ./parts/nixos-modules/home.nix
        ./parts/nixos-configurations
      ];
    };
}
