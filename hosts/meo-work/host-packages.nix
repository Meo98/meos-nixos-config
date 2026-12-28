{
  pkgs,
  inputs,
  ...
}: {
  nixpkgs.overlays = [
    (import ../../modules/meo/bambu.nix)
    # ADDED 2026-11-21: OrcaSlicer 2.5.2 (AppImage) statt nixpkgs 2.4.2, wegen
    # der Python-Plugins. Ersetzt `orca-slicer` in der Paketliste unten.
    (import ../../modules/meo/orca.nix)
    # ADDED 2026-11-23: JLCONE-Overlay, definiert das Paket `jlcone` in der Liste unten.
    (import ../../modules/meo/jlcone.nix)
    # ADDED 2026-10-08: ArtCraft Suite (storytold) — native Rust-Apps als
    # Affinity-Ersatz ohne Wine. Alle 7 Pakete + Bump-Rezept in der Datei.
    (import ../../modules/meo/artcraft.nix)
    # ADDED 2026-10-22: khal (DMS-Kalender) baut am Kanal-Kopf nicht ohne
    # diesen Fix (man-Output). Entfernen, sobald nixpkgs repariert ist.
    (import ../../modules/meo/khal-man-fix.nix)
    # ADDED 2026-10-22: insync baut am Kanal-Kopf nicht ohne diesen Fix
    # (.debug-Datei vs. autoPatchelf). Entfernen, sobald nixpkgs repariert ist.
    (import ../../modules/meo/insync-debug-fix.nix)
    # ADDED 2026-12-27: niri 26.04 verliert Grafikspeicher bei abgeschalteten
    # Monitoren (OOM-Kill der Sitzung). Ursache und Ausbau-Test in der Datei.
    (import ../../modules/meo/niri-leak-fix.nix)
    # oder wenn im Repo relativ:
    # (import ../overlays/bambu.nix)
    # REMOVED 2026-11-28: masterpdfeditor-fix.nix, nixpkgs hat selbst 5.9.99.
    # Bei erneutem 404 (Hersteller loescht alte Tarballs): git log -- modules/meo/masterpdfeditor-fix.nix
    # Muss zusammen mit mouse-scroll-multiplier = discrete:1.5 in
    # modules/upstream/home/terminals/ghostty.nix laufen: der Multiplikator ist
    # auf die GEPATCHTE Rechnung geeicht. Ohne den Patch klemmt Ghostty jeden
    # Hi-Res-Tick des Keyballs auf einen vollen Wheel-Klick hoch und 1.5 waere
    # dreimal zu schnell. Analyse in der Overlay-Datei.
    (import ../../modules/meo/ghostty-scroll-fix.nix)
    # ADDED 2026-10-12: RealVNC Viewer (requireFile-Overlay), seit 2026-10-19
    # 7.13.1 aus dem Internet Archive. nixpkgs-Paket baut nicht (Upstream-404).
    # 8.x verlangt fuer Direktverbindungen einen bezahlten Plan. Siehe Datei.
    (import ../../modules/meo/realvnc.nix)
  ];

  # ADDED 2026-11-05: Haelt das requireFile-RPM im System-Closure, sonst loescht
  # jede Garbage Collection es und der naechste Rebuild scheitert (nur Build-Input).
  system.extraDependencies = [pkgs.realvnc-vnc-viewer.src];

  services.flatpak.enable = true; # Ermöglicht die Installation von Flatpaks (GUI-Apps außerhalb des Nix-Stores)

  # 2. QMK & Vial Berechtigungen (Udev Rules)
  # Dies erlaubt dir, ohne 'sudo' zu flashen und Vial zu nutzen
  services.udev.packages = [
    pkgs.vial
    pkgs.qmk-udev-rules
  ];

  environment.systemPackages = with pkgs; [
    # Screenshots / Clipboard (grim/slurp/swappy/wl-clipboard/hyprshot bereits in hyprland.nix)
    jq
    libnotify
    zip
    unzip
    glow
    # --- Multimedia & Kommunikation ---
    audacity # Open-Source Audio-Editor für Aufnahme und Bearbeitung
    discord # Chat- und Voice-Plattform für Communities/Gaming
    vlc # Universeller Medienplayer, spielt fast jedes Videoformat ab
    tidal-hifi # Desktop-Client für den High-Fidelity Musik-Streamingdienst Tidal
    morgen # All-in-one Calendars, Tasks and Scheduler
    orca-slicer # OrcaSlicer 2.5 (AppImage via modules/meo/orca.nix overlay), Bambu-Cloud per Plugin
    bambu-studio # Offizieller BambuLab-Slicer (AppImage via modules/meo/bambu.nix overlay)

    # --- Webbrowser ---
    # VA-API-Videodecoding auf der Intel Iris Xe Media-Engine aktivieren (iHD-Treiber via intel-drivers.nix).
    # Entlastet den GPU-Compositing-Pfad, der bei 3 Monitoren + noctalia-Overlay zum Flaschenhals wird.
    (vivaldi.override {
      commandLineArgs = "--enable-features=VaapiVideoDecoder,VaapiVideoDecodeLinuxGL --ignore-gpu-blocklist";
    }) # Feature-reicher Browser mit Fokus auf Tab-Management und Privatsphäre

    # --- Produktivität & Office ---
    signal-desktop # Signal Messenger (kein Web-Wrapper möglich, braucht native App)
    bitwarden-desktop # Passwort-Manager zur sicheren Verwaltung deiner Zugangsdaten
    onlyoffice-desktopeditors # Office-Suite mit sehr hoher Kompatibilität zu MS Office-Formaten
    insync # Synchronisations-Client für Google Drive und OneDrive
    masterpdfeditor # PDF-Editor mit Annotationen, Formularen und Seitenbearbeitung (PDF-XChange-Alternative)
    kicad # Professionelles Werkzeug für Elektronik-Design und Platinen-Layout (EDA)
    qelectrotech # Elektro-Schaltplan-/Stromlaufplan-Editor (Installations- und Steuerungstechnik, Symbolbibliothek nach IEC)
    obsidian # Notes und weiteres
    jlcone # JLCPCB-Desktop-Client für Bestellungen mit App-Rabatt (.deb via modules/meo/jlcone.nix overlay)
    # --- Remote-Zugriff (RealVNC Viewer) --- ADDED 2026-10-12
    # Nur Client-Seite: von meo-work auf andere Rechner verbinden.
    #
    # realvnc-vnc-viewer: ZWINGEND fuer die Technorama/SSC-Server. Die sprechen
    # RealVNCs proprietaere Verschluesselung (RFB 5.0 mit RA2/RA2ne, Security-
    # Typen 5/6/130/192). libvncclient — also Remmina UND TigerVNC — kann die
    # NICHT; dort bleibt das Bild schwarz ("Unable to connect"). Nur RealVNC
    # Viewer selbst spricht RA2ne. Gleicher Client wie unter Windows.
    # Start: Desktop-Eintrag "VNC Viewer" bzw. Binary vncviewer.
    # (TigerVNC/Remmina bewusst NICHT installiert — RealVNC reicht. 2026-10-12)
    #
    # Build via Overlay modules/meo/realvnc.nix (requireFile, 7.13.1). Das
    # nixpkgs-Paket 7.15.1 baut nicht (Upstream-404). 8.x ("Connect Viewer")
    # bewusst NICHT: Direktverbindung nur mit bezahltem Plan. Ohne Konto
    # nutzen ("without signing in"), Adresse direkt eingeben.
    realvnc-vnc-viewer

    # --- Entwicklung & System-Tools ---
    nodejs # JavaScript-Laufzeitumgebung für Server- und Frontend-Entwicklung
    glab # GitLab CLI - Ermöglicht GitLab-Aktionen (wie Login/Push) im Terminal
    distrobox # Erlaubt es, andere Linux-Distros (wie Ubuntu/Arch) in Containern zu nutzen
    antigravity # Ein spezieller Port/Fork für VS Codium/VS Code optimiert
    dos2unix # Werkzeug zum Umwandeln von Windows-Zeilenumbrüchen in Linux-Format
    claude-code
    ferdium

    # --- Grafik & Gaming ---
    # ArtCraft Suite (AppImage via modules/meo/artcraft.nix overlay) — early alpha!
    photocraft # ≙ Affinity Photo: Bildeditor, oeffnet/speichert PSD/PSB
    vectorcraft # ≙ Affinity Designer: Vektor-Illustration
    designcraft # ≙ Affinity Publisher: Seitenlayout / Publishing
    lightcraft # Lightroom-Pendant: Fotobibliothek + RAW-Entwicklung
    pdfcraft # Acrobat-Pendant: PDF-Bearbeitung
    filmcraft # Premiere-Pendant: Videoschnitt
    effectcraft # After-Effects-Pendant: Motion Graphics / VFX
    wordcraft # Word-Pendant: Textverarbeitung (DOCX)
    gridcraft # Excel-Pendant: Tabellenkalkulation (XLSX)
    deckcraft # PowerPoint-Pendant: Praesentationen (PPTX)
    soundcraft # Pro-Tools-Pendant: Audio-Workstation (DAW)
    solidcraft # Parametrisches 3D-CAD (tangency-labs); Paket + Auto-Update in modules/meo/artcraft.nix
    cadcraft # AutoCAD-Pendant: 2D-CAD / technisches Zeichnen
    craft-anything # Reverse-Engineering-Werkbank: Software analysieren + per Coding-Agent nachbauen
    # ADDED 2026-12-23: restliche Craft-Apps (siehe modules/meo/artcraft.nix)
    figcraft # Figma-Pendant: Interface-Design und Prototypen
    anicraft # Animate-Pendant: 2D-Animation
    texturecraft # Substance-Painter-Pendant: 3D-Texturen malen
    materialcraft # Substance-Designer-Pendant: Materialien aus Knoten
    fontcraft # Schriftverwaltung der Craft-Apps
    stencilcraft # Schneidplotter-Vorbereitung (sehr frueh)
    pcbcraft # Elektronik-CAD (tangency-labs), KiCad-kompatibel
    fieldcraft # Simulation Struktur/Waerme/Stroemung (tangency-labs)
    vulkan-tools # Diagnose-Tools für die Vulkan-Grafik-Schnittstelle (z.B. vulkaninfo)
    mesa-demos # Enthält Tools wie glxinfo, um die GPU-Beschleunigung zu prüfen
    gamescope # Micro-Compositor von Valve für stabileres Gaming und Upscaling
    kdePackages.qtmultimedia # Multimedia-Bibliotheken für QT-Anwendungen (wichtig für einige Player/UIs)

    # --- Keyboard & Hardware ---
    qmk # CLI-Tool zum Flashen von mechanischen Tastaturen mit QMK-Firmware
    vial # GUI zur Echtzeit-Konfiguration von Tastatur-Keymaps (Vial-Firmware)
    imv
    procps
    qmk_hid
    hid-listen

    # --- Keyball Layer Pop-up Tool + MicroPython Tools ---
    (python3.withPackages (ps:
      with ps; [
        pynput # Globales Keyboard-Listening für F13-F16 Layer-Hotkeys
        pillow # Bildverarbeitung für Layer-Screenshots
        tkinter # GUI für Pop-up-Fenster
        evdev # Direkter Zugriff auf Input-Devices (für Wayland)
        mpremote # MicroPython Remote Tool für Raspberry Pi Pico
      ]))

    # --- Custom Desktop Items (Web-Apps) ---
    # Erstellt einen Menü-Eintrag, der Microsoft 365 als "App" (Web-Wrapper) über Vivaldi startet
    (makeDesktopItem {
      name = "ms-office-365";
      desktopName = "Microsoft 365";
      exec = "${pkgs.vivaldi}/bin/vivaldi --app=\"https://www.office.com/?auth=2\"";
      icon = "vivaldi";
      categories = ["Office"];
    })
  ];
}
