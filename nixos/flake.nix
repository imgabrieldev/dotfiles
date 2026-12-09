{
  description = "NixOS - gabe@nixos (AMD Vega 10, Hyprland + GNOME)";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";

    # Zen is not in nixpkgs; it comes from this community flake.
    # The `follows` keeps it from pulling a second nixpkgs.
    zen-browser = {
      url = "github:0xc000022070/zen-browser-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { self, nixpkgs, ... }@inputs: {
    nixosConfigurations.nixos = nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";

      # Makes `inputs` visible inside configuration.nix, which is how the
      # Zen package is referenced there.
      specialArgs = { inherit inputs; };

      modules = [ ./configuration.nix ];
    };
  };
}
