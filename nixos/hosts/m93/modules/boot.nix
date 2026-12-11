{ ... }:

{
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  # The machine is headless, so a generation menu is only time spent without
  # network. Holding Space during POST still brings it back, with no timeout.
  boot.loader.timeout = 0;

  # Hardware watchdog, for a hard kernel or systemd lockup: nobody is near this
  # machine to power-cycle it. It does NOT cover the wifi failure in
  # networking.nix -- there systemd stays alive and keeps feeding the watchdog,
  # so it never fires.
  systemd.settings.Manager = {
    WatchdogDevice = "/dev/watchdog";
    RuntimeWatchdogSec = "60s";
    RebootWatchdogSec = "60s";
  };
}
