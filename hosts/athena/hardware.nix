{ config, pkgs, ... }:

let
  powerprofilesctl = "${config.services.power-profiles-daemon.package}/bin/powerprofilesctl";

  # Picks the power profile from the current AC state: performance on mains
  # power, balanced on battery. Reads sysfs directly so it also works at boot.
  setPowerProfile = pkgs.writeShellScript "set-power-profile" ''
    on_ac=0
    for supply in /sys/class/power_supply/*; do
      [ "$(cat "$supply/type" 2>/dev/null)" = "Mains" ] || continue
      [ "$(cat "$supply/online" 2>/dev/null)" = "1" ] && on_ac=1
    done
    if [ "$on_ac" = 1 ]; then profile=performance; else profile=balanced; fi
    exec ${powerprofilesctl} set "$profile"
  '';
in
{
  # power-profiles-daemon only follows AC state for the EPP hint inside the
  # "balanced" profile; it never switches profiles on its own. This applies the
  # right profile at boot and on every plug/unplug. Manual changes (e.g. from
  # the Dux Shell control center) stick until the next plug/unplug event.
  systemd.services.power-profile-auto = {
    description = "Select power profile based on AC state";
    after = [ "power-profiles-daemon.service" ];
    wants = [ "power-profiles-daemon.service" ];
    wantedBy = [ "multi-user.target" ];
    serviceConfig = {
      Type = "oneshot";
      ExecStart = setPowerProfile;
    };
  };

  services.udev.extraRules = ''
    SUBSYSTEM=="power_supply", ACTION=="change", ATTR{type}=="Mains", RUN+="${config.systemd.package}/bin/systemctl start --no-block power-profile-auto.service"
  '';

  # Intel GPU - hardware video acceleration (VA-API)
  hardware.graphics = {
    enable = true;
    extraPackages = with pkgs; [
      intel-media-driver # iHD driver for Kaby Lake+
      vpl-gpu-rt         # Intel Video Processing Library
    ];
  };

  hardware.logitech.wireless.enable = true;
  # Intel thermal management - prevents excessive throttling on thin laptops
  services.thermald.enable = true;

  # Firmware updates via fwupd
  services.fwupd.enable = true;

  # Enable redistributable firmware (WiFi, Bluetooth, etc.)
  hardware.enableRedistributableFirmware = true;
}
