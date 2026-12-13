{ config, pkgs, lib, ... }:

{
  programs.nh = {
    enable = true;
    clean.enable = true;
    clean.extraArgs = "--keep-since 4d --keep 3";
    # Fixed weekly slot while the laptop is usually on and idle. The module
    # default ("weekly" + Persistent) caught up at the first boot after a missed
    # run, so the garbage collection hit during login.
    clean.dates = "Sat 14:00";
    flake = "/etc/nixos";
  };

  # No catch-up at boot: if the laptop is off at the scheduled time, that week
  # is skipped. The store is small, so a skipped week is harmless.
  systemd.timers.nh-clean.timerConfig.Persistent = lib.mkForce false;

  # Never run the clean on battery; it is skipped (logged) if unplugged.
  systemd.services.nh-clean.unitConfig.ConditionACPower = true;
}
