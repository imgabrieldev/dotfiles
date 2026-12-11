{ pkgs, ... }:

{
  networking.hostName = "m93";
  networking.networkmanager.enable = true;

  networking.nameservers = [ "1.1.1.1" ];

  ##########################################################################
  # USB wifi dongle (Broadcom BCM43569, 0a5c:0bdc, brcmfmac).
  #
  # This machine is headless and the wifi is the only way in: with no wlan0
  # there is no SSH and no Tailscale, and only a physical power cycle recovers.
  #
  # Since kernel 6.5 brcmfmac pulls the vendor module (brcmfmac_wcc) through
  # request_module during attach. At boot that request loses a race and the
  # attach dies with -512, leaving no interface at all:
  #
  #     brcmf_fwvid_request_module: mod=wcc: failed -512
  #     probe with driver brcmfmac failed with error -512
  #
  # Loading the module after boot works. So the driver is kept off the boot
  # path and wifi-healer below loads it 45s in.
  ##########################################################################

  # `blacklist` only stops autoload by modalias, so the healer's explicit
  # modprobe still works. Two things must NOT come back here:
  #   - `boot.kernelModules = [ "brcmfmac_wcc" ]` defeats this, because wcc
  #     depends on brcmfmac and drags it in at boot.
  #   - `softdep brcmfmac pre: brcmfmac_wcc` deadlocks against it: the softdep
  #     wants wcc first, and wcc needs the blacklisted brcmfmac, so modprobe
  #     hangs forever.
  boot.blacklistedKernelModules = [ "brcmfmac" ];

  systemd.services.wifi-healer = {
    description = "Recover the USB wifi when the brcmfmac probe has failed";
    path = [ pkgs.kmod pkgs.iproute2 pkgs.networkmanager pkgs.coreutils pkgs.systemd pkgs.util-linux ];
    serviceConfig = {
      Type = "oneshot";
      TimeoutStartSec = "180";
    };
    script = ''
      set -u

      # Match by VID:PID, never by name: the BCM43569 boots in ROM mode as
      # 0a5c:bd27 "Remote Download Wireless Adapter" and only re-enumerates as
      # 0a5c:0bdc "BCMUSB 802.11 Wireless Adapter" after brcmfmac pushes the
      # firmware. Matching the post-firmware name finds nothing in exactly the
      # state that needs healing. Empty output means the dongle is unplugged,
      # which must not escalate.
      dongle_path() {
        for v in /sys/bus/usb/devices/*/idVendor; do
          [ -f "$v" ] || continue
          d=$(dirname "$v")
          [ "$(cat "$v" 2>/dev/null)" = "0a5c" ] || continue
          case "$(cat "$d/idProduct" 2>/dev/null)" in
            bd27|0bdc) echo "$d"; return 0 ;;
          esac
        done
        return 1
      }

      # Compare the numeric state, not the name: "disconnected" contains
      # "connected", so `case $state in *connected*)` and `grep -q connected`
      # both report success while the interface is down. 100 is
      # NM_DEVICE_STATE_ACTIVATED.
      connected() {
        [ "$(nmcli -t -g GENERAL.STATE device show wlan0 2>/dev/null \
             | head -1 | cut -d' ' -f1)" = "100" ]
      }

      # Escalation below powers the machine off, so it needs proof the radio is
      # dead rather than the access point being down -- both look identical
      # from here. A dead radio scans zero networks; a live one sees dozens.
      # The explicit rescan matters: right after boot the cache is empty and
      # `--rescan no` alone makes a healthy radio look dead.
      radio_dead() {
        nmcli device wifi rescan > /dev/null 2>&1 || true
        sleep 6
        networks=$(nmcli -t -f SSID device wifi list --rescan no 2>/dev/null \
                | grep -c . || true)
        echo "scan found ''${networks:-0} networks"
        [ "''${networks:-0}" -eq 0 ]
      }

      if ip link show wlan0 > /dev/null 2>&1; then
        connected && exit 0
        echo "wlan0 exists but is not connected; trying to reconnect"
        nmcli device connect wlan0 > /dev/null 2>&1 || true
        sleep 8
        if connected; then
          echo "recovered: a reconnect was enough"
          exit 0
        fi
        echo "reconnect did not help; checking the dongle's stage"
      fi

      dev=$(dongle_path) || {
        echo "USB dongle is not plugged in; nothing to heal"
        exit 0
      }
      stage=$(cat "$dev/idProduct" 2>/dev/null)

      # The two stages need opposite treatment. On bd27 (ROM, no firmware) a
      # reload works. On 0bdc (firmware in RAM) re-probing panics the kernel
      # with a NULL deref in brcmf_net_attach, and cannot help anyway: without
      # a power cut the firmware stays in RAM and the radio stays dead.
      if [ "$stage" = "bd27" ]; then
        # The order avoids a deadlock. `modprobe brcmfmac` with the device
        # attached hangs: the probe runs inside modprobe, holding the module
        # lock, and calls request_module for the same lock. Detaching first
        # lets brcmfmac finish init with no probe, wcc then loads (it depends
        # on brcmfmac, so only this order works), and on reattach the probe
        # runs from udev with wcc already present.
        echo "dongle at $dev in ROM stage (bd27): reloading without deadlock"
        echo 0 > "$dev/authorized" 2>/dev/null || true
        sleep 2
        modprobe -r brcmfmac_wcc 2>/dev/null || true
        modprobe -r brcmfmac 2>/dev/null || true
        timeout 20 modprobe brcmfmac || echo "modprobe brcmfmac failed"
        timeout 20 modprobe brcmfmac_wcc || echo "modprobe brcmfmac_wcc failed"
        echo 1 > "$dev/authorized" 2>/dev/null || true
        sleep 10

        # Reauthorizing triggers the firmware download, the chip re-enumerates
        # as 0bdc and the radio comes up. Require a real connection: the
        # interface appears even with a dead radio.
        if ip link show wlan0 > /dev/null 2>&1; then
          nmcli device connect wlan0 > /dev/null 2>&1 || true
          sleep 8
          if connected; then
            echo "recovered: wlan0 connected"
            exit 0
          fi
          echo "wlan0 appeared but will not connect (dead radio); escalating"
        fi
      else
        echo "dongle at $dev in stage $stage (firmware already in RAM):"
        echo "reloading the module here panics the kernel and does not bring"
        echo "the radio back -- going straight to the power escalation"
      fi

      ##################################################################
      # The only VBUS cut this hardware has is S5. None of these work:
      # toggling `authorized` and disabling the hub port re-enumerate without
      # cutting power (and the re-probe is what panics the kernel); a reboot is
      # a warm reset the firmware survives; uhubctl cannot reach the dongle at
      # all, because it hangs off the xHCI root hub, which has no ppps, and
      # every motherboard port routes there.
      #
      # Worth knowing: `poweroff` does not stick on this board. It powers
      # itself back on ~19s after entering S5. To leave it off, unplug it.
      ##################################################################

      if [ "$stage" != "bd27" ]; then
        echo "dongle is 0bdc and will not connect -- checking whether the"
        echo "radio is dead before cutting power"
      fi

      # Powering the machine off over an access point reboot would be worse
      # than the disease.
      if ! radio_dead; then
        echo "the radio is ALIVE (the scan found networks), so the dongle is"
        echo "not the problem -- not cutting power. Leaving it for the next cycle."
        exit 0
      fi
      echo "empty scan: dead radio confirmed"

      # Right after boot the normal cure (the timer loading the module 45s in)
      # has not had its chance yet; powering off here would loop every boot.
      uptime_s=$(cut -d. -f1 /proc/uptime)
      if [ "$uptime_s" -lt 300 ]; then
        echo "uptime ''${uptime_s}s: too early to power off, waiting for the next cycle"
        exit 0
      fi

      # At most one power cycle an hour. If cutting power did not fix it, the
      # problem is elsewhere and insisting just leaves the machine blinking and
      # k3s in a restart loop.
      stamp=/var/lib/wifi-healer/last-powercycle
      mkdir -p /var/lib/wifi-healer
      now=$(date +%s)
      if [ -f "$stamp" ]; then
        last=$(cat "$stamp" 2>/dev/null || echo 0)
        if [ "$((now - last))" -lt 3600 ]; then
          echo "already cut power for this reason less than an hour ago; not insisting"
          exit 0
        fi
      fi

      # Best-effort safety net only: the board's own restart is what brings the
      # machine back, and this rtc_cmos only advertises wake from S4. The delay
      # is generous because the alarm must not fire while the machine is still
      # shutting down -- k3s can use the whole 1m30 stop timeout.
      if command -v rtcwake > /dev/null 2>&1; then
        rtcwake -m no -s 300 > /dev/null 2>&1 || true
        alarm=$(cat /sys/class/rtc/rtc0/wakealarm 2>/dev/null || echo "")
        if [ -n "$alarm" ]; then
          echo "RTC alarm armed for $alarm (safety net)"
        else
          echo "could not arm the RTC alarm; relying on the board's automatic restart"
        fi
      fi

      echo "$now" > "$stamp"
      echo "powering off to cut the dongle's VBUS; back automatically in ~19s"
      systemctl poweroff
    '';
  };

  # Runs right after boot and keeps checking: a probe that failed at boot gets
  # fixed, and so does a wifi that drops later.
  systemd.timers.wifi-healer = {
    description = "Periodically check that the USB wifi came up";
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnBootSec = "45s";
      OnUnitActiveSec = "60s";
      Unit = "wifi-healer.service";
    };
  };
}
