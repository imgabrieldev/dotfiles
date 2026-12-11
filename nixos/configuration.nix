{ config, pkgs, inputs, ... }:

{
  imports = [ ./hardware-configuration.nix ];

  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  networking.hostName = "nixos";
  networking.networkmanager.enable = true;

  time.timeZone = "America/Sao_Paulo";

  # Interface in English, regional formats in pt_BR.
  i18n.defaultLocale = "en_US.UTF-8";
  i18n.extraLocaleSettings = {
    LC_ADDRESS = "pt_BR.UTF-8";
    LC_IDENTIFICATION = "pt_BR.UTF-8";
    LC_MEASUREMENT = "pt_BR.UTF-8";
    LC_MONETARY = "pt_BR.UTF-8";
    LC_NAME = "pt_BR.UTF-8";
    LC_NUMERIC = "pt_BR.UTF-8";
    LC_PAPER = "pt_BR.UTF-8";
    LC_TELEPHONE = "pt_BR.UTF-8";
    LC_TIME = "pt_BR.UTF-8";
  };

  services.displayManager.gdm.enable = true;
  services.desktopManager.gnome.enable = true;

  services.xserver.xkb = {
    layout = "us";
    variant = "";
  };
  console.keyMap = "us";

  services.printing.enable = true;

  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };

  users.users."gabe" = {
    isNormalUser = true;
    description = "gabe";
    extraGroups = [ "networkmanager" "wheel" ];
  };

  security.sudo.wheelNeedsPassword = false;
  security.polkit.extraConfig = ''
    polkit.addRule(function(action, subject) {
      if (subject.isInGroup("wheel")) {
        return polkit.Result.YES;
      }
    });
  '';

  programs.firefox.enable = true;
  nixpkgs.config.allowUnfree = true;

  # Do not change: tied to on-disk state of already-installed services.
  system.stateVersion = "26.05";

  programs.neovim = {
    enable = true;
    defaultEditor = true;
    viAlias = true;
    vimAlias = true;
  };

  programs._1password.enable = true;
  programs._1password-gui = {
    enable = true;
    polkitPolicyOwners = ["gabe"];
  };

  # Steam needs `programs.steam` rather than the bare package: the module
  # sets up the FHS env, the udev rules for controllers and the 32-bit libs
  # (hardware.graphics.enable32Bit) that Proton requires.
  programs.steam = {
    enable = true;

    # steamwebhelper is Chromium, and it takes the first DRM device it finds.
    # Here that is card0 = the NVIDIA dGPU, which has no display output and is
    # only meant for on-demand offload: GLX then fails to create a dri3 screen
    # and the helper segfaults inside libnvidia-glcore, taking the whole Steam
    # window down with it. Pinning GLX to mesa keeps the UI on the AMD iGPU.
    #
    # EGL needs pinning as well: 10_nvidia.json outranks 50_mesa.json, so GLVND
    # hands out the NVIDIA EGL even with GLX on mesa. With only GLX pinned the
    # crash moved rather than stopped -- out of libnvidia-glcore and into a
    # null call in the GPU driver thread, an entry point that never resolved.
    #
    # `nvidia-offload` exports __GLX_VENDOR_LIBRARY_NAME=nvidia itself, so
    # games launched through it still reach the dGPU for OpenGL, and Proton
    # goes through Vulkan (VK_ICD), which neither variable touches. The one
    # thing this gives up is a native EGL game asking for offload.
    package = pkgs.steam.override {
      extraEnv = {
        __GLX_VENDOR_LIBRARY_NAME = "mesa";
        __EGL_VENDOR_LIBRARY_FILENAMES = "/run/opengl-driver/share/glvnd/egl_vendor.d/50_mesa.json";
      };
    };

    # Streaming goes through Sunshine/Moonlight, so no ports for Remote Play.
    remotePlay.openFirewall = false;
    dedicatedServer.openFirewall = false;
  };

  environment.systemPackages = with pkgs; [
    discord

    efibootmgr

    # Zen: comes from the flake (it is not in nixpkgs). Bound to SUPER+B in Hyprland.
    inputs.zen-browser.packages.${pkgs.stdenv.hostPlatform.system}.default

    claude-code
    libva-utils # vainfo: VAAPI encode diagnostics
    pciutils # lspci
    unzip
    tmux

    ##### Neovim: LazyVim, config lives in nvim/ of this repo #####
    # Mason is not usable here (it downloads pre-built binaries, no FHS), so
    # every LSP/formatter/linter is declared below and LazyVim finds them on PATH.
    git # also how lazy.nvim clones plugins
    gh
    gcc # nvim-treesitter compiles parsers in C
    gnumake
    tree-sitter # CLI required by current nvim-treesitter

    # Pickers (<leader>ff / live_grep) and a dependency of leetcode.nvim
    ripgrep
    fd
    fzf

    imagemagick # image.nvim with processor = magick_cli (kitty backend)

    # Rust: rustaceanvim with check = clippy
    rust-analyzer
    clippy

    # Python: project_bin() in python.lua falls back to PATH when there is no .venv
    python3
    uv
    ruff
    pyright

    # Lua: stylua.toml in the repo, plus neoconf/neodev pointing at lua_ls
    stylua
    lua-language-server

    # latex2text, which render-markdown.nvim shells out to for $math$
    python3Packages.pylatexenc
    mermaid-cli # mmdc: Snacks.image renders mermaid blocks through it

    nodejs # several LazyVim LSPs and tools run on node

    lazygit # <leader>gg
    shfmt # conform formatter for shell

    # --- Kubernetes: client for the m93 cluster, over the tailnet ---
    # The apiserver is https://m93:6443; ~/.kube/config comes from
    # /etc/rancher/k3s/k3s.yaml on m93 with the server address rewritten.
    # k3s there runs with --tls-san=m93, which is why that name validates.
    kubectl
    k9s

    # --- Games ---
    # Battle.net has no Linux build: it runs under Wine, and Lutris is what
    # installs and manages the prefix.
    lutris
    wineWowPackages.stable # wine 32+64 bit (Battle.net needs both)
    winetricks # dxvk, vcrun and friends inside the prefix

    # --- Hyprland: basic environment ---
    kitty # terminal
    wofi # launcher (Super+D)
    waybar # top bar
    mako # notifications
    libnotify # notify-send, used by the wallpaper scripts
    hyprpaper # image wallpapers
    mpvpaper # video wallpapers, which hyprpaper cannot play
    hyprpolkitagent # password dialogs (1Password needs one)
    grim # screenshot
    slurp # area selection
    wl-clipboard # wl-copy / wl-paste
    brightnessctl # brightness keys
    playerctl # media keys
    socat # hypr/scripts/monitor-watch.sh reads the Hyprland event socket
  ];

  # kitty.conf and the LazyVim status line ask for JetBrainsMono Nerd Font.
  # Fonts must go through `fonts.packages` -- fontconfig does not pick up a
  # font dropped into systemPackages.
  fonts.packages = with pkgs; [
    nerd-fonts.jetbrains-mono
  ];

  # kubectl shortcuts (m93 cluster; kubeconfig in ~/.kube/config).
  # Short resource names -- "po", "svc", "ns", "deploy" -- come from kubectl
  # itself and need no aliases. The only missing piece is `k`.
  environment.shellAliases = {
    k = "kubectl";
    kgp = "kubectl get pods -A";
    kgn = "kubectl get nodes";
    kd = "kubectl describe";
    kl = "kubectl logs";
    kex = "kubectl exec -it";
    kaf = "kubectl apply -f";
    kns = "kubectl config set-context --current --namespace"; # usage: kns kube-system
  };

  # BOTH lines are required for `k get po<TAB>` to complete: the first loads
  # kubectl's completion, the second teaches bash that `k` is the same thing.
  # Aliases do not inherit completion.
  programs.bash.completion.enable = true;
  programs.bash.interactiveShellInit = ''
    source <(kubectl completion bash)
    complete -o default -F __start_kubectl k
  '';

  ##########################################################################
  # NVIDIA dGPU (GTX 1650 Mobile, TU117M, 10DE:1F91) via PRIME render offload.
  #
  # Muxless Optimus: the NVIDIA is a "3D controller" (class 0302) with no
  # display output of its own -- eDP-1 and HDMI-A-1 both hang off the AMD
  # iGPU. Hence offload and not "sync": AMD owns the screen and Sunshine's
  # capture, NVIDIA only renders on demand.
  #
  # Usage: prefix the program with `nvidia-offload`. Without the prefix
  # everything stays on AMD; offload is opt-in per process.
  ##########################################################################
  services.xserver.videoDrivers = [ "nvidia" ];

  hardware.nvidia = {
    package = config.boot.kernelPackages.nvidiaPackages.production; # 595.71.05
    open = false; # TU117 is entry-level Turing: the proprietary module is the tested path
    modesetting.enable = true;
    nvidiaSettings = true;

    powerManagement.enable = true;
    powerManagement.finegrained = true; # powers down the idle dGPU; requires offload

    prime = {
      offload = {
        enable = true;
        enableOffloadCmd = true; # creates the `nvidia-offload` wrapper
      };
      amdgpuBusId = "PCI:5:0:0"; # 05:00.0 Picasso/Raven (iGPU, owns the display)
      nvidiaBusId = "PCI:1:0:0"; # 01:00.0 TU117M       (dGPU, render only)
    };
  };

  services.tailscale.enable = true;

  # This machine shares its wifi over ethernet (NAT for the ThinkCentre) with
  # the lid shut, so closing it must not suspend.
  services.logind.settings.Login = {
    HandleLidSwitch = "ignore";
    HandleLidSwitchExternalPower = "ignore";
    HandleLidSwitchDocked = "ignore";
  };

  # SSH reachable over the tailnet only: port 22 is never opened on a local
  # or untrusted network, and identity comes from Tailscale SSH instead of a
  # password. ~/.ssh/authorized_keys is still empty, so password auth is the
  # only fallback -- which is exactly why the firewall stays closed.
  services.openssh = {
    enable = true;
    openFirewall = false;
    settings = {
      PermitRootLogin = "no";
      PasswordAuthentication = true; # TODO: false once a key is in ~/.ssh/authorized_keys
    };
  };
  networking.firewall.interfaces."tailscale0".allowedTCPPorts = [ 22 ];

  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 30d";
  };
  nix.optimise.automatic = true;

  # Required for the flake to keep working without passing
  # --extra-experimental-features on every rebuild.
  nix.settings.experimental-features = [ "nix-command" "flakes" ];

  # Do not enable `system.copySystemConfiguration`: it is incompatible with
  # flakes and aborts the build. This repo versions the file anyway.

  services.sunshine = {
    enable = true;
    autoStart = true;
    capSysAdmin = true;
    openFirewall = true;

    # Do not add `settings` here: the module only passes a configFile to
    # ExecStart when some setting beyond the default port is present, and
    # that file lands read-only in /nix/store, which breaks saving from the
    # web UI. The encoder therefore lives in ~/.config/sunshine/sunshine.conf:
    #     encoder = vaapi
    #     adapter_name = /dev/dri/by-path/pci-0000:05:00.0-render
    # VAAPI is mandatory: Vulkan encode segfaults on this Vega 10. The adapter
    # must be addressed by PCI path, not as renderD12x: those numbers are
    # assigned at boot and can swap between the iGPU and the dGPU.
  };

  # Hyprland alongside GNOME (both appear on the GDM screen).
  #
  # withUWSM = true is required: sunshine.service is PartOf/Wants
  # graphical-session.target, and plain Hyprland does not populate that
  # target -- UWSM does. Without it Sunshine never starts under Hyprland.
  programs.hyprland = {
    enable = true;
    withUWSM = true;
    xwayland.enable = true;
  };

  # 1 TB HDD (WDC WD10SPZX), label "hdd", general purpose.
  fileSystems."/mnt/hdd" = {
    device = "/dev/disk/by-uuid/5b75b32b-f4e7-4b60-9dcd-38e2d830d28f";
    fsType = "ext4";
    options = [ "nofail" "x-systemd.device-timeout=10s" ];
  };

  # /games is a bind-mount into the 1 TB HDD. `depends` makes sure /mnt/hdd
  # mounts first.
  fileSystems."/games" = {
    device = "/mnt/hdd/games";
    fsType = "none";
    options = [ "bind" "nofail" ];
    depends = [ "/mnt/hdd" ];
  };

  # Battle.net requires the install folder to be a REAL directory, not a
  # symlink: with a symlink crossing a mount point the Agent fails in
  # GetNamedSecurityInfo and the install hangs on "loading" forever
  # (AgentErrors: "SetBehaviorForPath: Failed to set behavior (8176)").
  fileSystems."/home/gabe/Games/battlenet/drive_c/Games" = {
    device = "/games";
    fsType = "none";
    options = [ "bind" "nofail" ];
    depends = [ "/games" ];
  };

  # CurseForge is only distributed as an AppImage, which NixOS does not run
  # out of the box. `binfmt` registers the kernel handler so the .AppImage
  # runs directly instead of needing an `appimage-run` prefix.
  programs.appimage = {
    enable = true;
    binfmt = true;
  };
}
