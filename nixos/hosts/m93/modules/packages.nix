{ pkgs, ... }:

{
  environment.systemPackages = with pkgs; [
    # Everyday
    neovim
    btop
    tree
    git
    jq
    yq-go
    dnsutils
    ncdu

    # USB and wifi dongle inspection
    uhubctl
    usbutils

    # Hardware inventory
    dmidecode
    lshw
    pciutils
    smartmontools
    lm_sensors
    ethtool
    stress-ng
    inxi

    # Kubernetes
    k9s
    stern

    kitty.terminfo # lets ssh from kitty work without exporting TERM
  ];
}
