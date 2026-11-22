{ config, pkgs, lib, ... }:

let
  # Fixed by the dux-greeter module (its `cacheDir`); not exposed as an option.
  greeterCacheDir = "/var/lib/dms-greeter";
  greeterWallpaperDir = "${config.users.users.erik.home}/Pictures/Wallpapers";
  jq = lib.getExe pkgs.jq;
in
{
  # Enable Hyprland
  programs.hyprland.enable = true;

  # Make Electron/Chromium apps use native Wayland (also read by the
  # kiro-crew wrapper to add its Ozone flags).
  environment.sessionVariables.NIXOS_OZONE_WL = "1";

  # Display manager
  # services.displayManager.gdm = {
  #   enable = true;
  # };

  services.displayManager.dux-greeter = {
    enable = true;
    compositor.name = "hyprland";
    configHome = "/home/erik";
  };

  # Random greeter wallpaper, chosen each time greetd starts (i.e. every boot).
  #
  # The greeter runs as the `dms-greeter` user and cannot read /home/erik
  # (mode 0700), and the module only copies a wallpaper when session.json has a
  # wallpaperPath, which we deliberately leave unset so the shell can cycle
  # freely. greetd's preStart runs as root, so it copies one image into the
  # greeter's cache dir and points the greeter's session.json at it.
  #
  # preStart runs under `set -e`: any failure here must never stop greetd from
  # starting (that would mean no login screen), so everything is wrapped in a
  # function whose failure is only logged.
  systemd.services.greetd.preStart = lib.mkAfter ''
    set_greeter_wallpaper() {
      cd ${greeterCacheDir} || return 1
      local wp ext
      wp="$(${pkgs.findutils}/bin/find "${greeterWallpaperDir}" -type f \
        \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \) \
        | ${pkgs.coreutils}/bin/shuf -n 1)" || return 1
      [ -n "$wp" ] || return 1
      ext="''${wp##*.}"
      rm -f wallpaper-greeter.*
      [ -f session.json ] || echo '{}' > session.json
      cp "$wp" "wallpaper-greeter.$ext" &&
        ${jq} --arg p "${greeterCacheDir}/wallpaper-greeter.$ext" \
          '.wallpaperPath = $p' session.json > session.tmp &&
        mv session.tmp session.json &&
        chown dms-greeter:dms-greeter "wallpaper-greeter.$ext" session.json
    }
    set_greeter_wallpaper || echo "dux-greeter: could not set a wallpaper, continuing" >&2
  '';

  # Configure keymap
  console.keyMap = "fi";

  # Enable CUPS to print documents.
  services.printing.enable = true;

  # Enable sound with pipewire.
  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };

  # Services for desktop shell
  hardware.bluetooth.enable = true;
  services.power-profiles-daemon.enable = true;
  services.upower.enable = true;

  # GNOME Keyring (auto-unlocked by GDM on login)
  services.gnome.gnome-keyring.enable = true;
  security.pam.services.gdm-password.enableGnomeKeyring = true;

  # gvfs for trash, network drives, and MTP in Nautilus
  services.gvfs.enable = true;

  # Docker
  virtualisation.docker = {
    enable = true;
    enableOnBoot = false; # start on demand, saves boot time
  };

  # XDG portal. programs.hyprland.enable already registers
  # xdg-desktop-portal-hyprland via xdg.portal.extraPortals, so adding it
  # again here pulls in a second, differently-built copy of the package and
  # causes a user-units symlink collision:
  #   ln: failed to create symbolic link '.../xdg-desktop-portal-hyprland.service': File exists
  xdg.portal.enable = true;
}
