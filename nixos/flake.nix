{
  description = "NixOS hosts: nitro5 (laptop) and m93 (k3s server)";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";

    # Pinned to the revision m93 runs, so deploying is never also a system
    # upgrade. Bump it deliberately, not with `nix flake update`.
    nixpkgs-m93.url = "github:NixOS/nixpkgs/dd3cfcafd3168dacca0c76edcb40f60247041ade";

    # Zen is not in nixpkgs; it comes from this community flake.
    # The `follows` keeps it from pulling a second nixpkgs.
    zen-browser = {
      url = "github:0xc000022070/zen-browser-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { self, nixpkgs, nixpkgs-m93, ... }@inputs: {
    # Attr names are hostnames, so `nixos-rebuild` resolves them with no
    # argument. The directory names are for humans.
    nixosConfigurations.nixos = nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";

      # Makes `inputs` visible inside the host config, which is how the Zen
      # package is referenced there.
      specialArgs = { inherit inputs; };

      modules = [ ./hosts/nitro5 ];
    };

    nixosConfigurations.m93 = nixpkgs-m93.lib.nixosSystem {
      system = "x86_64-linux";
      modules = [ ./hosts/m93 ];
    };
  };
}
