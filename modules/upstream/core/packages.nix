{
  pkgs,
  lib,
  host,
  ...
}: let
  vars = import ../../../hosts/${host}/variables.nix;
  inherit (vars) barChoice;
  # Noctalia-specific packages
  noctaliaPkgs =
    if barChoice == "noctalia"
    then
      with pkgs; [
        matugen # color palette generator needed for noctalia-shell
        app2unit # launcher for noctalia-shell
        gpu-screen-recorder # needed for nnoctalia-shell
      ]
    else [];
in {
  programs = {
    neovim = {
      enable = true;
      defaultEditor = true;
    };
    firefox.enable = false; # Firefox is not installed by default
    # MODIFIED 2026-10-27: auf beiden Hosts aus -- meo (2026-08-27) und meo-work
    # (2026-08-31) laufen auf niri. Anlass: nh os build kompilierte Hyprland
    # 0.56.2 lokal (nicht im Binary-Cache) und zog auf Akku ~52 W. Die
    # Hyprland-Module bleiben im Repo; Rueckweg = hier und in
    # modules/upstream/home/hyprland/hyprland.nix wieder enable = true.
    hyprland = {
      enable = false;
      withUWSM = false;
    };
    dconf.enable = true;
    seahorse.enable = true;
    fuse.userAllowOther = true;
    nix-ld = {
      enable = true;
      libraries = with pkgs; [
        alsa-lib
        dbus
        expat
        fontconfig
        freetype
        glib
        gst_all_1.gstreamer
        gst_all_1.gst-plugins-base
        libgphoto2
        libpcap
        libpulseaudio
        libunwind
        libusb1
        mesa
        ffmpeg_6
        ocl-icd
        pcsclite
        sane-backends
        stdenv.cc.cc
        systemd
        vulkan-loader
        gnutls
        nettle
        xorg.libX11
        xorg.libXext
        xorg.libXrandr
        xorg.libXrender
        xorg.libXi
        zlib
      ];
    };
    mtr.enable = true;
    hyprlock.enable = true;
    gnupg.agent = {
      enable = true;
      enableSSHSupport = true;
    };
  };

  nixpkgs.config.allowUnfree = true;
  nixpkgs.config.permittedInsecurePackages = [
    "openssl-1.1.1w" # Benötigt von einem Paket im Stack; EOL aber intern genutzt
    "electron-39.8.10" # Bitwarden Desktop 2026.5 bundles Electron 39 (EOL Juni 2026); remove when nixpkgs bumps bitwarden-desktop to Electron 40+
  ];

  environment.systemPackages = with pkgs;
    noctaliaPkgs
    ++ [
      alejandra # nix formatter
      android-tools # adb, fastboot (systemd 258+ handles uaccess automatically)
      amfora # Fancy Terminal Browser For Gemini Protocol
      appimage-run # Needed For AppImage Support
      brightnessctl # For Screen Brightness Control
      cliphist # Clipboard manager using rofi menu
      cmatrix # Matrix Movie Effect In Terminal
      cowsay # Great Fun Terminal Program
      # discord — in host-packages.nix
      docker-compose # Allows Controlling Docker From A Single File
      duf # Utility For Viewing Disk Usage In Terminal
      dysk # Disk space util nice formattting
      eza # Beautiful ls Replacement
      ffmpeg # Terminal Video / Audio Editing
      file-roller # Archive Manager
      gimp # Great Photo Editor
      # gpu-screen-recorder — in noctaliaPkgs (conditional oben)
      mesa-demos # needed for inxi diag util
      power-profiles-daemon # needed for noctalia-shell power cycle
      tuigreet # The Login Manager (Sometimes Referred To As Display Manager)
      htop # Simple Terminal Based System Monitor
      eog # For Image Viewing
      inxi # CLI System Information Tool
      killall # For Killing All Instances Of Programs
      libnotify # For Notifications
      lm_sensors # Used For Getting Hardware Temps
      lolcat # Add Colors To Your Terminal Command Output
      lshw # Detailed Hardware Information
      mdcat # CLI markdown parser
      mpv # Incredible Video Player
      ncdu # Disk Usage Analyzer With Ncurses Interface
      nixfmt-rfc-style # Nix Formatter
      nwg-displays # configure monitor configs via GUI
      nwg-drawer # Application launcher for wayland
      # nwg-dock-hyprland raus (2026-10-27): Hyprland-only, Hyprland ist aus
      nwg-menu # App menu for waybar
      onefetch # provides zsaneyos build info on current system
      pandoc # format MD to HTML for cheatsheet parser
      pavucontrol # For Editing Audio Levels & Devices
      pwvucontrol # Native PipeWire-Mixer — zeigt aktiven Codec, Latenz, Quantum
      crosspipe # PipeWire-Graph-Editor (GTK4/Libadwaita, Helvum-Nachfolger)
      wiremix # TUI-Audio-Mixer fürs Terminal (für headless / SSH)
      overskride # Modernes GTK4-Bluetooth-GUI (Wayland-nativ, schöner als blueman)
      easyeffects # System-weiter EQ + Audio-Effekte (inkl. RNNoise Speech Enhancement)
      pciutils # Collection Of Tools For Inspecting PCI Devices
      picard # For Changing Music Metadata & Getting Cover Art
      pkg-config # Wrapper Script For Allowing Packages To Get Info On Others
      playerctl # Allows Changing Media Volume Through Scripts
      rhythmbox # audio player
      ripgrep # Improved Grep
      headroom # MODIFIED: Kontext-Kompression für Claude Code (Plugin headroom@headroom-marketplace ruft `headroom init hook ensure`; Proxy bleibt bewusst aus)
      rtk # MODIFIED: Rust Token Killer, kürzt Befehlsausgaben für Claude Code (Plugin rtk@pleaseai ruft die Binary blank auf)
      scrcpy # MODIFIED: Handy-Bildschirm und einzelne Handy-Apps als Fenster (braucht adb)
      socat # Needed For Screenshots
      unrar # Tool For Handling .rar Files
      unzip # Tool For Handling .zip Files
      usbutils # Good Tools For USB Devices
      upower # noctalia shell battery
      uwsm # Universal Wayland Session Manager (optional must be enabled)
      v4l-utils # Used For Things Like OBS Virtual Camera
      variety # MODIFIED: Wallhaven/Online-Wallpaper-Browser (v5 hat keine Online-Suche); Downloads -> ~/Pictures/Wallpapers/online, v5-Picker sieht sie via navigateInto
      waypaper # Change wallpaper
      wget # Tool For Fetching Files With Links
      ytmdl # Tool For Downloading Audio From YouTube
      # python3 — python3.withPackages(...) in host-packages.nix verwenden
      bitwarden-cli # CLI for Bitwarden – used by setup-secrets.sh
    ];

  # MODIFIED 2026-10-27: programs.hyprlock zieht per Default services.hypridle
  # mit ein. Das war auf beiden Hosts nur per wantedBy = mkForce [] in den
  # Hosts stillgelegt (Noctalia macht idle + lock) -- und die Unit zog trotzdem
  # Hyprland in den Closure. Jetzt sauber aus; hyprlock bleibt als Fallback.
  services.hypridle.enable = lib.mkForce false;
}
