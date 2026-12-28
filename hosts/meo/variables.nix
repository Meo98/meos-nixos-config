{
  # Git Configuration ( For Pulling Software Repos )
  gitUsername = "Meo98";
  displayName = "Meo98";
  gitEmail = "chenevard.romeo@gmail.com";

  # Set Displau Manager
  # `tui` for Text login
  # `sddm` for graphical GUI (default)
  # SDDM background is set with stylixImage
  displayManager = "sddm";

  # Emable/disable bundled applications
  tmuxEnable = false;
  alacrittyEnable = false;
  weztermEnable = false;
  ghosttyEnable = true;
  vscodeEnable = false;
  antigravityEnable = false; # Google port of vscodium
  # Note: This is evil-helix with VIM keybindings by default
  helixEnable = true;
  #To install: Enable here, zcli rebuild, then run zcli doom install
  doomEmacsEnable = false;

  # Hyprland Settings
  # Examples:
  # extraMonitorSettings = "monitor = Virtual-1,1920x1080@60,auto,1";
  # extraMonitorSettings = "monitor = HDMI-A-1,1920x1080@60,auto,1";
  # You can configure multiple monitors.
  # Inside the quotes, create a new line for each monitor.
  extraMonitorSettings = ''

    # Work config
    # # Oben links
    # monitor = DP-7,1920x1080@60,0x0,1

    # # Oben rechts
    # monitor = DP-8,1920x1080@60,1920x0,1

    # # Laptop darunter (wie im Screenshot)
    # monitor = eDP-1,2560x1600@240,2089x1080,1.6

    # home config
    monitor = ,preferred,auto,1
    # Laptop links
    monitor = eDP-1,2560x1600@240,0x0,1.6
    # Externer rechts, leicht tiefer (wie dein Screenshot)
    monitor = DP-1,preferred,1600x141,1.2

  '';

  # niri-Monitore. Ersetzt fuer die niri-Session das, was
  # extraMonitorSettings oben fuer Hyprland tut.
  #
  # niri rechnet in LOGISCHEN Koordinaten: 2560 / 1.6 = 1600, deshalb liegt
  # DP-1 bei x=1600 — dieselbe Zahl wie in der Hyprland-Zeile.
  #
  # `mode` ist optional. Fehlt es, waehlt niri den bevorzugten Modus; das
  # entspricht "preferred" in der Hyprland-Notation.
  niriOutputs = [
    {
      name = "eDP-1";
      mode = "2560x1600@240.000";
      scale = 1.6;
      x = 0;
      y = 0;
    }
    {
      name = "DP-1";
      scale = 1.2;
      x = 1600;
      y = 141;
    }
  ];

  # Bar/Shell Settings
  # Choose between noctalia or waybar
  barChoice = "dms";

  # Waybar Settings (used when barChoice = "waybar")
  clock24h = true;

  # Idle-Screen-Off (noctalia): AUS wegen eDP-OLED-Freeze (DPMS-off->on wedged
  # die i915-Pipe, siehe kernelParams i915.enable_{psr,fbc,dc}=0 in default.nix).
  # Erst aktivieren, wenn der Freeze-Fix bestaetigt ist (Test: manuell
  # `hyprctl dispatch dpms off && sleep 5 && hyprctl dispatch dpms on` auf eDP-1).
  idleScreenOff = false;

  # Bildschirm-Abschaltung fuer DankMaterialShell (fadeToDpmsEnabled).
  # Eigene Variable statt Wiederverwendung von idleScreenOff, weil die beiden
  # Shells verschiedene Schluessel benutzen und getrennt schaltbar bleiben
  # sollen — sonst wuerde ein Wechsel des einen still den anderen mitziehen.
  #
  # AUS auf meo, aus demselben Grund wie idleScreenOff: DPMS-off->on wedged
  # die i915-Pipe des OLED (siehe kernelParams i915.enable_{psr,fbc,dc}=0 in
  # default.nix). Nur Reboot hilft. Diese Sperre ist der Grund, warum die
  # DMS-Konfiguration deklarativ bleiben MUSS statt GUI-Zustand zu werden.
  dmsScreenOff = false;

  # Hintergrundbild alle N Sekunden wechseln (DMS, zufaellig aus dem Ordner
  # des aktuellen Bildes). Einbrennschutz fuer das OLED, solange dmsScreenOff
  # aus ist. Schuetzt nur die Flaeche, die das Wallpaper zeigt — Bar und
  # Fenster bleiben stehen. 0 = aus.
  dmsWallpaperCycleSecs = 600;

  # Monitore abschalten, sobald gesperrt und N Sekunden nichts angefasst
  # (modules/meo/niri/lock-panel-off.nix). Einbrennschutz fuer den Fall
  # "Deckel vergessen". Braucht modules/meo/niri-leak-fix.nix. 0 = aus. Friert das OLED nach dem Aufwecken
  # wieder ein (alter Freeze, siehe dmsScreenOff), hier auf 0 stellen.
  lockPanelOffSecs = 60;

  # Clamshell-Modus (modules/meo/scripts/clamshell-toggle.nix, Mod+Alt+D):
  # darf das INTERNE Panel per `niri msg output <eDP> off` abgeschaltet werden,
  # waehrend die Maschine mit zugeklapptem Deckel weiterlaeuft?
  #
  # FALSE auf meo, aus exakt demselben Grund wie dmsScreenOff darueber:
  # `output ... off` IST ein DPMS-Off und wedged die i915-Pipe des OLED, nur
  # ein Reboot holt den Schirm zurueck. Clamshell funktioniert hier trotzdem,
  # der interne Panel bleibt dabei nur an.
  #
  # Eigene Variable statt Wiederverwendung von dmsScreenOff — gleiche Regel wie
  # dort beschrieben: die beiden sollen getrennt schaltbar bleiben, sonst zieht
  # ein Wechsel des einen still den anderen mit.
  clamshellPanelOff = false;

  # Program Options
  # Set Default Browser (google-chrome-stable for google-chrome)
  # This does NOT install your browser
  # You need to install it by adding it to the `packages.nix`
  # or as a flatpak
  browser = "vivaldi";

  # Available Options:
  # Kitty, ghostty, wezterm, aalacrity
  # Note: kitty, wezterm, alacritty have to be enabled in `variables.nix`
  # Setting it here does not enable it. Kitty is installed by default
  terminal = "ghostty"; # Set Default System Terminal

  keyboardLayout = "ch";
  # Ohne Tottasten: GTK 4.20+ verschluckt sie unter niri (~ ` ^ in Ghostty)
  keyboardVariant = "de_nodeadkeys";
  consoleKeyMap = "sg";

  # For hybrid support (Intel/NVIDIA Prime or AMD/NVIDIA)
  intelID = "PCI:0:2:0";
  amdgpuID = "PCI:5:0:0";
  nvidiaID = "PCI:1:0:0";

  # restic-Backups (modules/meo/backups.nix). Bleibt AUS bis der einmalige
  # Bootstrap gemacht ist (rclone config + /etc/nixos/restic-password) — siehe
  # Kommentarblock in backups.nix. Danach auf true setzen.
  enableBackups = false;

  # Enable NFS
  enableNFS = true;

  # Enable Printing Support
  printEnable = true;

  # Enable Thunar GUI File Manager
  # Yazi is default File Manager
  thunarEnable = false;

  # Themes, waybar and animation.
  #  Only uncomment your selection
  # The others much be commented out.

  # Set Stylix Image
  # This will set your color palette
  # Default background
  # Add new images to ~/zaneyos/wallpapers
  # stylixImage = ../../wallpapers/mountainscapedark.jpg;
  # stylixImage = ../../wallpapers/AnimeGirlNightSky.jpg;
  stylixImage = ../../wallpapers/Anime-Purple-eyes.png;
  #stylixImage = ../../wallpapers/Rainnight.jpg;
  #stylixImage = ../../wallpapers/zaney-wallpaper.jpg;
  #stylixImage = ../../wallpapers/nix-wallpaper-stripes-logo.png;
  #stylixImage = ../../wallpapers/beautifulmountainscape.jpg;

  # Set Waybar
  #  Available Options:
  #waybarChoice = ../../modules/upstream/home/waybar/waybar-curved.nix;
  waybarChoice = ../../modules/upstream/home/waybar/waybar-ddubs.nix;
  # waybarChoice = ../../modules/upstream/home/waybar/waybar-ddubs-2.nix;
  #waybarChoice = ../../modules/upstream/home/waybar/waybar-simple.nix;
  #waybarChoice = ../../modules/upstream/home/waybar/waybar-dwm.nix;
  #waybarChoice = ../../modules/upstream/home/waybar/waybar-dwm-2.nix;
  #waybarChoice = ../../modules/upstream/home/waybar/waybar-nekodyke.nix;
  #waybarChoice = ../../modules/upstream/home/waybar/waybar-jerry.nix;
  #waybarChoice = ../../modules/upstream/home/waybar/waybar-TheBlackDon.nix;
  #waybarChoice = ../../modules/upstream/home/waybar/waybar-tony.nix;
  #waybarChoice = ../../modules/upstream/home/waybar/waybar-ddubsos-v1.nix;
  #waybarChoice = ../../modules/upstream/home/waybar/waybar-mecha.nix;
  #waybarChoice = ../../modules/upstream/home/waybar/waybar-jak-catppuccin.nix;
  #waybarChoice = ../../modules/upstream/home/waybar/waybar-jak-ml4w-modern.nix;
  #waybarChoice = ../../modules/upstream/home/waybar/waybar-jak-oglo-simple.nix;
  #waybarChoice = ../../modules/upstream/home/waybar/waybar-jwt-catppuccin.nix;
  #waybarChoice = ../../modules/upstream/home/waybar/waybar-jwt-transparent.nix;
  #waybarChoice = ../../modules/upstream/home/waybar/waybar-jwt-ultradark.nix;
  #waybarChoice = ../../modules/upstream/home/waybar/waybar-pctrade-catppuccin.nix;
  #waybarChoice = ../../modules/upstream/home/waybar/waybar-mangowc-jak-catppuccin.nix;
  #waybarChoice = ../../modules/upstream/home/waybar/waybar-old-ddubsos.nix;

  # Set Animation style
  # Available options are:
  animChoice = ../../modules/upstream/home/hyprland/animations-def.nix;
  #animChoice = ../../modules/upstream/home/hyprland/animations-end4.nix;
  #animChoice = ../../modules/upstream/home/hyprland/animations-end4-slide.nix;
  #animChoice = ../../modules/upstream/home/hyprland/animations-end-slide.nix;
  #animChoice = ../../modules/upstream/home/hyprland/animations-dynamic.nix;
  #animChoice = ../../modules/upstream/home/hyprland/animations-moving.nix;
  #animChoice = ../../modules/upstream/home/hyprland/animations-hyde-optimized.nix;
  #animChoice = ../../modules/upstream/home/hyprland/animations-mahaveer-me-1.nix;
  #animChoice = ../../modules/upstream/home/hyprland/animations-mahaveer-me-2.nix;
  #animChoice = ../../modules/upstream/home/hyprland/animations-ml4w-classic.nix;
  #animChoice = ../../modules/upstream/home/hyprland/animations-ml4w-fast.nix;
  #animChoice = ../../modules/upstream/home/hyprland/animations-ml4w-high.nix;

  # Default Applications
  mimeDefaultApps = {
    "x-scheme-handler/http" = "vivaldi-stable.desktop";
    "x-scheme-handler/https" = "vivaldi-stable.desktop";
    "x-scheme-handler/about" = "vivaldi-stable.desktop";
    "x-scheme-handler/unknown" = "vivaldi-stable.desktop";
    "text/html" = "vivaldi-stable.desktop";
    # PDF und alle ArtCraft-Typen: modules/meo/artcraft-mime.nix (2026-11-03)
  };

  # Set network hostId if required (needed for zfs)
  # Otherwise leave as-is
  hostId = "5ab03f50";
}
