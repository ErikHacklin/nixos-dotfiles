{ config, pkgs, lib, inputs, ... }:

let
  wallpaperDir = "${config.home.homeDirectory}/Pictures/Wallpapers";
  dms = lib.getExe config.programs.dank-material-shell.package;

  # Picks a random image from wallpaperDir and applies it through DMS IPC.
  # `dms ipc call` exits 0 even on failure (e.g. shell not ready yet), so the
  # result is verified by reading the wallpaper back and retrying until it
  # matches.
  randomWallpaper = pkgs.writeShellScript "dms-random-wallpaper" ''
    set -eu
    file="$(${pkgs.findutils}/bin/find "${wallpaperDir}" -type f \
      \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \) \
      | ${pkgs.coreutils}/bin/shuf -n 1)"
    if [ -z "$file" ]; then
      echo "no images found in ${wallpaperDir}" >&2
      exit 1
    fi
    for _ in $(${pkgs.coreutils}/bin/seq 1 30); do
      ${dms} ipc call wallpaper set "$file" >/dev/null 2>&1 || true
      if [ "$(${dms} ipc call wallpaper get 2>/dev/null)" = "$file" ]; then
        echo "wallpaper set to $file"
        exit 0
      fi
      ${pkgs.coreutils}/bin/sleep 1
    done
    echo "failed to set wallpaper to $file" >&2
    exit 1
  '';
in
{
  # Random wallpaper on every Dux Shell start (login and shell restart).
  # Wanted by dms.service and ordered after it, so it re-runs whenever the
  # shell starts or restarts.
  systemd.user.services.dms-random-wallpaper = {
    Unit = {
      Description = "Set a random wallpaper through Dux Shell";
      After = [ "dms.service" ];
      PartOf = [ "dms.service" ];
    };
    Service = {
      Type = "oneshot";
      ExecStart = "${randomWallpaper}";
    };
    Install.WantedBy = [ "dms.service" ];
  };

  programs.dank-material-shell = {
    enable = true;

    systemd = {
      enable = true;             # Systemd service for auto-start
      restartIfChanged = true;   # Auto-restart dms.service when dank-material-shell changes
    };

    # Plugins. Declaring settings here makes the module manage
    # ~/.config/dms/plugin_settings.json (read-only symlink) — edit plugin
    # settings here, not in the GUI.
    plugins = {
      wallarchyDms = {
        enable = true;
        # Pinned to the commit from plugins.lock.json for reproducibility.
        src = pkgs.fetchFromGitHub {
          owner = "alamin147";
          repo = "wallarchyDms";
          rev = "5b83aa33cc64e9f940e95e1b5f3d74ccd25478ae";
          hash = "sha256-2ILor1ySzdtWC2AdyU14NMUSCdDwzO10UpDKlhiUckk=";
        };
        settings = {
          categories = "001";
          atleast = "1920x1080";
          sorting = "views";
          downloadDir = "/home/erik/Pictures/Wallpapers";
        };
      };
    };

    # Core features
    enableSystemMonitoring = true;     # System monitoring widgets (dgop)
    enableVPN = true;                  # VPN management widget
    enableDynamicTheming = true;       # Wallpaper-based theming (matugen)
    enableAudioWavelength = true;      # Audio visualizer (cava)
    enableCalendarEvents = false;       # Calendar integration (khal)

    # Written verbatim to ~/.config/dms/settings.json (read-only symlink).
    # Captured from the DMS settings GUI "export"; edit here, not in the GUI,
    # since home-manager owns this file.
    settings = {
      theme = "dark";
      dynamicTheming = true;

      dockConfigs = [
        {
          id = "dock";
          name = "Dock";
          enabled = false;
          screenPreferences = [ "all" ];
          showOnLastDisplay = true;
          position = 1;
          mode = "compact";
          taskbarAlign = "center";
          widgetExpansion = "popout";
          iconSize = 40;
          spacing = 4;
          itemSpacing = 4;
          margin = 0;
          bottomGap = 0;
          transparency = 1;
          followInterfaceStyle = true;
          autoHide = false;
          smartAutoHide = false;
          useOverlayLayer = false;
          editOnRightClick = false;
          showOnFullscreen = false;
          openOnOverview = false;
          groupByApp = false;
          separatePinnedAndRunningApps = false;
          restoreSpecialWorkspaceOnClick = false;
          isolateDisplays = false;
          indicatorStyle = "circle";
          borderEnabled = false;
          borderColor = "surfaceText";
          borderOpacity = 1;
          borderThickness = 1;
          launcherEnabled = false;
          launcherLogoMode = "apps";
          launcherLogoCustomPath = "";
          launcherLogoColorOverride = "";
          launcherLogoSizeOffset = 0;
          launcherLogoBrightness = 0.5;
          launcherLogoContrast = 1;
          maxVisibleApps = 0;
          maxVisibleRunningApps = 0;
          showOverflowBadge = true;
          showTrash = false;
          trashFileManager = "default";
          trashCustomCommand = "";
          magnification = false;
          magnificationScale = 130;
          magnificationProfile = "parabolic";
          magnificationExpand = false;
          order = [ ];
          widgets = [
            { id = "dock_launcher"; widgetId = "dockLauncher"; enabled = true; }
            { id = "dock_apps"; widgetId = "appsDock"; enabled = true; }
            { id = "dock_trash"; widgetId = "dockTrash"; enabled = true; }
          ];
        }
      ];

      dmsWindowsFloatingSeeded = [ "hyprland" ];
      barElevationEnabled = false;

      barConfigs = [
        {
          id = "default";
          name = "Main Bar";
          enabled = true;
          position = 0;
          screenPreferences = [ "all" ];
          showOnLastDisplay = true;
          leftWidgets = [
            "launcherButton"
            "workspaceSwitcher"
            "focusedWindow"
          ];
          centerWidgets = [
            "music"
            "clock"
            "weather"
          ];
          rightWidgets = [
            { id = "wallarchyDms"; enabled = true; }
            "systemTray"
            "clipboard"
            "cpuUsage"
            "memUsage"
            "notificationButton"
            "battery"
            "controlCenterButton"
          ];
          spacing = 4;
          innerPadding = 4;
          bottomGap = 0;
          transparency = 1;
          widgetTransparency = 1;
          squareCorners = false;
          noBackground = false;
          gothCornersEnabled = false;
          gothCornerRadiusOverride = false;
          gothCornerRadiusValue = 12;
          borderEnabled = false;
          borderColor = "surfaceText";
          borderOpacity = 1;
          borderThickness = 1;
          fontScale = 1;
          autoHide = false;
          autoHideDelay = 250;
          openOnOverview = false;
          visible = true;
          popupGapsAuto = true;
          popupGapsManual = 4;
          followInterfaceStyle = true;
          widgetFollowInterfaceStyle = true;
        }
      ];

      builtInPluginSettings = {
        dms_qr_generator.trigger = "qrg";
        dms_power.trigger = "pw";
        dms_clipboard_search.trigger = "cb";
        dms_settings_search.trigger = "?";
      };
    };

    # Written verbatim to ~/.local/state/dms/session.json (read-only symlink).
    session = {
      isLightMode = false;

      wallpaperCyclingEnabled = true;
      wallpaperCyclingRandom = true;
      wallpaperCyclingRecursive = true;
      wallpaperCyclingInterval = 7200;
      wallpaperCyclingFolderPath = "/home/erik/Pictures/Wallpapers";
      # New feature under development (separate Kiro window): cycle the
      # wallpaper on each Dux Shell launch (login + shell restart).
      wallpaperCyclingOnLogin = true;
      showThirdPartyPlugins = true;
      configVersion = 7;
    };
  };
}
