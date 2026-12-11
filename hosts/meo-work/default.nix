{ config, pkgs, inputs, lib, username, ... }: {
  imports = [
    ./hardware.nix
    ./daten.nix # ADDED 2026-10-06: /daten-Partition (ex Windows-Dual-Boot), nur meo-work
    ./home-ssd.nix # ADDED 2026-12-11: /home auf der zweiten SSD (980 PRO), nur meo-work
    ./host-packages.nix
    ../../modules/meo/kanata.nix
    ../../modules/meo/lock-before-sleep.nix
    ../../modules/meo/tailscale.nix
    ../../modules/meo/haertung.nix
    ../../modules/meo/grafik-fonts.nix
    ../../modules/meo/claude-werdegang-hook.nix # Werdegang nach Claude-Sitzungen (2026-10-29)
  ];

  # Add our custom home-manager modules on top of modules/upstream/home/.
  home-manager.users.${username}.imports = [ ../../modules/meo ../../modules/meo/niri ];

  # --- niri (Migration 2026-08-31) ---
  # Spec: docs/superpowers/specs/2026-08-31-meo-work-niri-migration-design.md
  #
  # Der Import oben ist bewusst hostlokal und steht nicht in
  # modules/meo/default.nix — dieselbe Trennung wie auf meo.
  #
  # Bewusst NICHT niri-smart: der Wrapper aus modules/meo/niri-gpu-smart.nix
  # ist der NVIDIA-Umschalter und auf dieser reinen Intel-Maschine gegenstands-
  # los. meo-work bekommt die schlichte niri-session.
  #
  # mkForce nagelt die Session explizit fest und sichert sie gegen das
  # mkDefault "niri" des niri-Moduls ab (Grund laut dessen Quellkommentar:
  # verhindert eine GDM-Login-Schleife bei reinen niri-Setups). Hyprland
  # selbst setzt defaultSession nicht. Seit 2026-10-27 ist Hyprland nicht
  # mehr installiert (modules/upstream/core/packages.nix) -- kein Rueckweg
  # ohne Rebuild mehr.
  programs.niri.enable = true;
  services.displayManager.defaultSession = lib.mkForce "niri";

  # KDE Connect: siehe modules/meo/haertung.nix (nur über Tailscale).

  # hypridle: seit 2026-10-27 zentral abgeschaltet, siehe
  # services.hypridle.enable in modules/upstream/core/packages.nix.

  # --- AUTOMOUNTING ---
  services.udisks2.enable = true;
  environment.systemPackages = [
    pkgs.udiskie
    pkgs.qalculate-gtk   # Taschenrechner: Einheiten, Währungen, Symbolik (CLI: qalc)
    pkgs.blender         # 3D: Mesh-Modelling/Render. NICHT parametrisch (kein CAD-Ersatz)
  ];
  systemd.user.services.udiskie = {
    description = "Udiskie Automount Service";
    wantedBy = [ "graphical-session.target" ];
    partOf = [ "graphical-session.target" ];
    serviceConfig.ExecStart = "${pkgs.udiskie}/bin/udiskie --no-notify --tray";
  };

  # --- AUDIO FIX (Gegen das Klicken/Knallen) ---
  # Der eigentliche Fix: HDA-Codec-Powersave auf ALSA-Ebene aus.
  boot.kernelParams = [ "snd_hda_intel.power_save=0" "snd_hda_intel.power_save_controller=N" ];

  # MODIFIED 2026-07-16: redundanten pipewire-Block (node.pause-on-idle=false)
  # entfernt — betraf nur Node-Scheduling, nicht Device-Suspend; die Pops
  # verhindert hier bereits der Kernel-Param oben. Zusaetzlich die etablierte
  # WirePlumber-Regel als Gurt+Hosentraeger (greift auch fuer USB/BT-Sinks):
  services.pipewire.wireplumber.extraConfig."51-disable-suspend" = {
    "monitor.alsa.rules" = [
      {
        matches = [ { "node.name" = "~alsa_output.*"; } ];
        actions.update-props."session.suspend-timeout-seconds" = 0;
      }
    ];
  };

  # --- WEITERE SERVICES ---
  services.gnome.gnome-keyring.enable = true;
  programs.seahorse.enable = true;
  security.pam.services.login.enableGnomeKeyring = true;
  security.pam.services.sddm.enableGnomeKeyring = true;

  services.udev.extraRules = ''
    # Keychron Geräte (Vendor ID 3434)
    KERNEL=="hidraw*", SUBSYSTEM=="hidraw", ATTRS{idVendor}=="3434", MODE="0666", TAG+="uaccess"
    # STM32 Bootloader
    SUBSYSTEM=="usb", ATTRS{idVendor}=="0483", ATTRS{idProduct}=="df11", MODE="0666", TAG+="uaccess"
    # Keychron Link Dongle
    SUBSYSTEM=="usb", ATTRS{idVendor}=="3434", MODE="0666", TAG+="uaccess"
    # Raspberry Pi Pico / Pico W / Pico 2W (MicroPython + BOOTSEL)
    SUBSYSTEM=="usb", ATTRS{idVendor}=="2e8a", MODE="0666", TAG+="uaccess"
    SUBSYSTEM=="tty", ATTRS{idVendor}=="2e8a", MODE="0666", TAG+="uaccess"
    # Microchip ICD3 In-Circuit Debugger (PIC18F4520 / StroboGlas). Ganze VID,
    # da der ICD3 nach dem Firmware-Load seine PID wechselt (Boot 0x9009 -> Runtime).
    SUBSYSTEM=="usb", ATTRS{idVendor}=="04d8", MODE="0666", TAG+="uaccess"
  '';

  # MPLAB X IDE (Java/NetBeans-Swing) + XC8 ueber nix-ld lauffaehig machen.
  # Diese Liste MERGT mit der Basisliste in modules/upstream/core/packages.nix.
  # Host-lokal -> meo (Trading-Bot) bleibt unveraendert.
  programs.nix-ld.libraries = with pkgs; [
    gtk3
    cairo
    pango
    gdk-pixbuf
    atk
    at-spi2-core
    at-spi2-atk
    nss
    nspr
    cups
    libxkbcommon
    xorg.libXtst
    xorg.libXt
    xorg.libXxf86vm
    xorg.libxcb
    xorg.libXcomposite
    xorg.libXcursor
    xorg.libXdamage
    xorg.libXfixes
    xorg.libXScrnSaver
    xorg.libXft
    xorg.libXinerama
  ];

  # --- LOGIND: Zuklappen -> Suspend nur im Akkubetrieb ---
  # MODIFIED 2026-11-13: lidSwitchDocked + lidSwitchExternalPower "suspend" ->
  # "lock". Grund: Syncthing ist Peer-to-Peer und synchronisiert nur, wenn
  # beide Laptops gleichzeitig wach sind. Am 13.11. schliefen meo und meo-work
  # nie gleichzeitig -> ein ganzer Arbeitstag in ~/Dokumente kam nicht rueber,
  # obwohl meo-work am Strom hing. Jetzt: am Strom / am Dock nur sperren, die
  # Maschine laeuft weiter (Syncthing, Tailscale, SSH erreichbar). Im
  # Akkubetrieb weiterhin Suspend. Hinfaellig, sobald ein Homeserver als
  # dritter, immer laufender Syncthing-Knoten existiert.
  #
  # ADDED 2026-10-06. Dieser Host hatte BISHER GAR KEINEN logind-Block, der
  # Wert kam also als systemd-Default — nicht aus dieser Konfiguration. Das ist
  # der Grund, warum die Suche nach "wo haben wir das verstellt" ins Leere
  # lief: niemand hatte es gesetzt.
  #
  # Der Default ist HandleLidSwitchDocked=ignore, und "docked" heisst laut
  # `man 5 logind.conf` woertlich "if the system is inserted in a docking
  # station, OR IF MORE THAN ONE DISPLAY IS CONNECTED". Mit den drei Schirmen
  # aus niriOutputs ist dieser Host also permanent "docked" — Zuklappen loeste
  # nie einen Suspend aus. Sichtbar wurde stattdessen der Idle-Lock von DMS:
  # Lockscreen auf allen drei Monitoren, Maschine hellwach.
  #
  # Reihenfolge laut derselben Manpage: Docked > ExternalPower > LidSwitch.
  # Alle drei explizit, damit kein kuenftiger systemd-Default-Wechsel das
  # Verhalten still umdreht.
  #
  # Clamshell (Deckel zu, am externen Monitor weiterarbeiten) ist damit nicht
  # verloren, nur nicht mehr der Default: modules/meo/scripts/
  # clamshell-toggle.nix haengt den Lid-Handler auf Zuruf aus (Mod+Alt+D).
  services.logind = {
    lidSwitch = "suspend"; # Akku: schlafen
    lidSwitchDocked = "lock"; # >1 Schirm: nur sperren, weiterlaufen
    lidSwitchExternalPower = "lock"; # am Strom: nur sperren, weiterlaufen
  };

  # --- MONITOR LAYOUT NACH SUSPEND WIEDERHERSTELLEN ---
  systemd.services.hyprland-monitor-restore = {
    description = "Restore Hyprland monitor layout after suspend";
    after = [ "suspend.target" "hibernate.target" "hybrid-sleep.target" ];
    wantedBy = [ "suspend.target" "hibernate.target" "hybrid-sleep.target" ];
    serviceConfig = {
      Type = "oneshot";
      User = "meo";
      Environment = "HYPRLAND_INSTANCE_SIGNATURE=%t/hypr";

      # MODIFIED 2026-08-31 (niri-Migration): unter niri ueberspringen.
      #
      # Die Unit ist dort gegenstandslos, weil modules/meo/niri/outputs.nix die
      # Ausgaenge deklarativ setzt. Ohne Waechter liefe sie nach jedem Resume
      # ins Leere und parkte als "failed".
      #
      # Sie wird NICHT geloescht: Hyprland bleibt Rueckfall-Session und braucht
      # sie dort unveraendert.
      #
      # Anders als der Waechter in modules/meo/niri/hyprland-compat.nix kann
      # der hier NICHT auf $NIRI_SOCKET pruefen — das ist eine SYSTEM-Unit, und
      # niri importiert die Variable nur in den User-Manager. Stattdessen wird
      # direkt nach dem Socket gesucht. Der Dateiname enthaelt die PID
      # (niri.wayland-1.2351.sock), deshalb ein Glob.
      #
      # systemd ueberspringt eine Unit sauber (inactive, NICHT failed), wenn
      # ExecCondition mit 1..254 endet.
      ExecCondition = "/bin/sh -c '! ls /run/user/1000/niri.wayland-*.sock >/dev/null 2>&1'";

      ExecStart = "/bin/sh -c 'sleep 2 && HYPRLAND_INSTANCE_SIGNATURE=$(ls /run/user/1000/hypr/ 2>/dev/null | head -1) hyprctl reload'";
    };
  };

  # --- ZRAM SWAP (verhindert OOM-Kills bei Speicherdruck) ---
  # Bei 16 GB RAM + Affinity (unter Wine, ~5-10 GB RSS) ist der Speicher der
  # harte Engpass. zram = komprimierter RAM-Swap (zstd ~3-5:1). 50% logisch
  # ≈ 8 GB Swap, kostet real nur ~1.5-2 GB RAM. Füllt sich VOR der Disk-Swap
  # (zram-generator setzt swap-priority=5).
  zramSwap = {
    enable = true;
    algorithm = "zstd";
    memoryPercent = 50;   # war 25 — verdoppelt, da RAM der harte Engpass ist
  };

  # --- DISK-SWAP als Überlauf hinter zram (Notnetz gegen OOM-Kills) ---
  # Wenn zram voll ist, lagert der Kernel kalte Seiten hierher aus, statt
  # Affinity per OOM-Killer abzuschiessen (siehe 25.06.: Affinity bei 9.7 GB
  # RSS gekillt). 8 GB reichen als Puffer; Root hat ~48 GB frei. ext4 -> simple
  # Swap-Datei, niedrigere Prio als zram -> nur Überlauf.
  swapDevices = [{
    device = "/swapfile";
    size = 8 * 1024;   # 8 GiB
  }];

  # --- KERNEL-VM-TUNING (knapper RAM + schnelles zstd-zram) ---
  # Merged mit vm.max_map_count aus modules/upstream/core/boot.nix.
  boot.kernel.sysctl = {
    # zram ist schnell -> aggressiv auslagern statt File-Cache wegzuwerfen.
    "vm.swappiness" = 150;
    # zram mag Einzelseiten (kein Read-ahead beim Swap-In).
    "vm.page-cluster" = 0;
    # Dentry/Inode-Cache länger halten -> snappigere Dateioperationen.
    "vm.vfs_cache_pressure" = 50;
    # Früher Speicher zurückfordern -> weniger plötzliche Stalls/OOM unter Druck.
    "vm.watermark_scale_factor" = 125;
    # Sanftere Writeback-Schübe auf der einzelnen SSD (weniger I/O-Stalls).
    "vm.dirty_background_ratio" = 5;
    "vm.dirty_ratio" = 10;
  };

  # --- THERMALD (Intel Thermal Management) ---
  services.thermald.enable = true;

  # --- BUILD-LAST ZÄHMEN (schützt offene Apps vor dem OOM-Killer) ---
  # Am 30.06. 08:52 hat der Kernel-OOM-Killer Affinity (4.8 GB, oom_score_adj
  # 200 = bevorzugtes Opfer) abgeschossen, weil ein Hintergrund-Rebuild
  # (Noctalia/Wine aus Source) den RAM auf 16 GB sprengte. Statt einer App
  # Sonderrechte zu geben, zähmen wir den Verursacher:
  #   - MemoryHigh: ab 10 GB wird der Build-cgroup aggressiv in den (neuen)
  #     Disk-Swap ausgelagert statt das ganze System zu ersticken (weiche
  #     Bremse, kein Kill).
  #   - OOMScoreAdjust: falls es DOCH global eng wird, ist der Build das
  #     bevorzugte Opfer — deine offene Arbeit (Affinity) überlebt.
  systemd.services.nix-daemon.serviceConfig = {
    MemoryHigh = "10G";
    OOMScoreAdjust = 500;
  };

  # --- NOATIME auf Root-Partition (reduziert SSD-Schreibzugriffe) ---
  fileSystems."/".options = [ "noatime" ];

  # --- WLAN RFKILL FIX (ideapad_laptop blockiert WLAN wenn Ethernet verbunden) ---
  systemd.services.rfkill-unblock-wifi = {
    description = "Unblock WiFi rfkill on boot";
    wantedBy = [ "multi-user.target" ];
    after = [ "network-pre.target" ];
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "/run/current-system/sw/bin/rfkill unblock wifi";
      RemainAfterExit = true;
    };
  };

  networking.networkmanager.dispatcherScripts = [{
    source = builtins.toFile "99-wifi-on-ethernet-down" ''
      #!/bin/sh
      INTERFACE="$1"
      ACTION="$2"
      if [ "$ACTION" = "down" ] || [ "$ACTION" = "connectivity-change" ]; then
        /run/current-system/sw/bin/rfkill unblock wifi
      fi
    '';
    type = "basic";
  }];

  # --- DRUCKER ---
  hardware.printers = {
    ensurePrinters = [
      {
        name = "werkstatt";
        location = "Werkstatt";
        # Der Drucker ist ein "Develop ineo+ 450i" (= Konica Minolta bizhub 450i).
        # Erkenntnisse aus Debugging (2026-05-20):
        #   - IPP /ipp + PPD     -> leeres Blatt (IPP-PostScript-Handling kaputt)
        #   - IPP everywhere/PDF -> roher %PDF-Text (PDF-Direct nicht lizenziert)
        #   - Raw-Socket + PPD   -> druckt sauber (Drucker liest rohes PostScript)
        # => Raw-Socket ist der zuverlässige Transport für dieses Gerät.
        # Toner-Status kommt trotzdem (CUPS fragt per SNMP ab, transport-unabhängig).
        deviceUri = "socket://192.168.125.210:9100";
        model = "foomatic-db-ppds/KONICA_MINOLTA-bizhub_C451-Postscript-KONICA_MINOLTA.ppd.gz";
        # PPD-Keyword-Namen (PageSize/Duplex/ColorModel) + CUPS-job-defaults.
        # A3 + fit-to-page als Default, weil die Affinity-Elektropläne im
        # Riesenformat exportiert werden (z.B. 160x90 cm). Ohne fit-to-page
        # druckt CUPS nur eine leere A4/A3-Ecke des Plans (= das berüchtigte
        # "leere Blatt" das uns die ganze IPP-Debugging-Sackgasse beschert hat;
        # siehe docs/TROUBLESHOOTING.md). Mit fit-to-page wird der Plan auf das
        # Blatt skaliert. Alles im GTK-Dialog (yazi Ctrl+P) per-Job umstellbar.
        ppdOptions = {
          PageSize = "A3";                # A3 default — Hauptformat für Pläne
          "fit-to-page-default" = "true";  # übergroße PDFs auf Blatt skalieren
          Duplex = "None";                # Simplex default
          ColorModel = "Color";           # Farbe; im Dialog auf Gray umstellbar
          # InputSlot bewusst weggelassen -> Bizhub Firmware-"Auto Paper Select"
          # wählt das Fach (falls am Bedienfeld aktiviert).
        };
      }
    ];
    ensureDefaultPrinter = "werkstatt";
  };

  # --- BENUTZER & GRUPPEN ---
  # "input"/"uinput" entfernt (17.11.2026): damit konnte jedes Programm unter
  # meo Tastatureingaben mitlesen und einschleusen. kanata braucht das nicht,
  # der Dienst bringt die Gruppen selbst mit (SupplementaryGroups).
  users.users."meo".extraGroups = [ "dialout" ];

  # --- STANDARD ANWENDUNGEN ---
  # MODIFIED: PDF-Default von onlyoffice auf zathura. Zathura startet in <100ms,
  # hat eingebauten Print-Dialog (Ctrl+P), vim-Keybindings (j/k zum scrollen),
  # und ist ~10x leichter. onlyoffice ist für Editing gemacht, nicht zum
  # schnellen Anschauen.
  xdg.mime.defaultApplications = {
    "text/html" = "vivaldi-stable.desktop";
    "x-scheme-handler/http" = "vivaldi-stable.desktop";
    "x-scheme-handler/https" = "vivaldi-stable.desktop";
    "x-scheme-handler/about" = "vivaldi-stable.desktop";
    "x-scheme-handler/unknown" = "vivaldi-stable.desktop";
    "application/pdf" = "org.pwmt.zathura.desktop";
    "application/x-pdf" = "org.pwmt.zathura.desktop";
  };
}
