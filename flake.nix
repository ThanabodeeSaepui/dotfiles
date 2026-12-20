{
  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs?ref=nixos-unstable";

    nur = {
      url = "github:nix-community/NUR";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Track the cached branch; do not add `inputs.nixpkgs.follows`, or store
    # paths stop matching umbriel.cachix.org.
    umbriel.url = "github:noctalia-dev/umbriel/cachix";

    luciole.url = "github:noctalia-dev/luciole/cachix";

    nix-flatpak.url = "github:gmodena/nix-flatpak";

    noctalia = {
      url = "github:noctalia-dev/noctalia";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    noctalia-greeter = {
      url = "github:noctalia-dev/noctalia-greeter";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Prebuilt single-file binary from the latest GitHub release.
    # `nix flake update omp` refreshes the locked narHash from the moving URL.
    omp = {
      url = "https://github.com/can1357/oh-my-pi/releases/latest/download/omp-linux-x64";
      flake = false;
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      nur,
      home-manager,
      ...
    }@inputs:
    let
      # system = builtins.currentSystem;
    in
    {
      nixosConfigurations.nixos = nixpkgs.lib.nixosSystem {
        system = "x86_64-linux";
        specialArgs = { inherit inputs; };
        modules = [
          ./configuration.nix
          ./home
        ];
      };
    };
}
