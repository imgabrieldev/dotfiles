{ ... }:

{
  imports = [
    ./hardware-configuration.nix
    ./modules/boot.nix
    ./modules/networking.nix
    ./modules/nix.nix
    ./modules/packages.nix
    ./modules/services
    ../../shared/kubectl.nix
  ];

  system.stateVersion = "26.11";
}
