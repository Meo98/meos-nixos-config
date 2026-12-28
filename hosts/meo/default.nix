{ config, pkgs, inputs, lib, username, ... }: {
  imports = [
    ./hardware.nix
    ./host-packages.nix
    ../../modules/meo/kanata.nix
    ../../modules/meo/niri-gpu-smart.nix
    ../../modules/meo/dgpu-power.nix
    ../../modules/meo/android-dev.nix
    ../../modules/meo/backups.nix
    ../../modules/meo/lock-before-sleep.nix
    ../../modules/meo/tailscale.nix
    ../../modules/meo/haertung.nix
    ../../modules/meo/grafik-fonts.nix
    ../../modules/meo/claude-werdegang-hook.nix # Werdegang nach Claude-Sitzungen (2026-10-29)
    # Matrix-Probelauf (2026-10-28), zieht später auf meo-server um
    ../../modules/meo/matrix.nix
    ../../modules/meo/jellyfin.nix
    ../../modules/meo/medien-anfragen.nix
    ../../modules/meo/medien-reihen.nix
    ../../modules/meo/medien-import.nix
    ../../modules/meo/liber.nix # Lese-Server fürs Handy (2026-12-26, bis 0.6.0 «Dogear»)
  ];

  # Add our custom home-manager modules on top of modules/upstream/home/.
  # This merges with `imports = [./../home]` set in modules/upstream/core/user.nix.
  # niri wird host-lokal (nicht über modules/meo/default.nix) importiert. Seit
  # der meo-work-Migration (2026-08-31) haelt hosts/meo-work/default.nix
  # denselben Import eigenstaendig — jeder Host entscheidet fuer sich selbst,
  # statt es zentral von modules/meo/default.nix zu erben.
  home-manager.users.${username}.imports = [ ../../modules/meo ../../modules/meo/niri ];

  # MODIFIED 2026-10-27: hyprland-gpu-smart.nix nicht mehr importiert --
  # Hyprland ist auf beiden Hosts abgeschaltet (modules/upstream/core/packages.nix),
  # die SDDM-Session "Hyprland (Smart GPU)" haette nichts mehr zu starten.

  # KDE Connect: siehe modules/meo/haertung.nix (nur über Tailscale).

  # Exit-Node (2026-10-27): meo bietet sich im Tailnet als Heim-VPN an.
  # Nur meo, nicht meo-work (sonst liefe privater Verkehr übers Firmennetz).
  # Freigabe zusätzlich in der Admin-Konsole: Machines → meo → Edit route
  # settings → "Use as exit node". Ergänzt die Liste aus modules/meo/tailscale.nix.
  services.tailscale.extraSetFlags = ["--advertise-exit-node"];

  # --- niri (Migration 2026-08-27) ---
  # Spec: docs/superpowers/specs/2026-08-27-niri-migration-design.md
  # Bewusst host-lokal statt in modules/upstream/core/packages.nix — dieselbe
  # Stelle importiert seit 2026-08-31 auch hosts/meo-work/default.nix
  # eigenstaendig, damit jeder Host seinen Session-Entscheid explizit selbst
  # trifft statt ihn zentral zu erben.
  # Das nixpkgs-Modul liefert Session-Datei, systemd-Units, xdg-Portals
  # (gnome + gtk) und gnome-keyring. Es setzt defaultSession selbst per
  # mkDefault "niri" — die Zuweisung unten ueberschreibt das mit mkForce auf
  # "niri-smart" (den GPU-Wrapper aus modules/meo/niri-gpu-smart.nix).
  programs.niri.enable = true;

  # MODIFIED 2026-08-27: von "hyprland-smart" auf "niri-smart" umgestellt
  # (Ende der Migration, Task 11). Rueckweg ohne Rebuild: in SDDM unten links
  # die Session "Hyprland (Smart GPU)" waehlen. Die Hyprland-Module bleiben
  # vollstaendig im Repo. mkForce bleibt noetig: das niri-Modul setzt
  # defaultSession selbst per mkDefault "niri" — mkForce nagelt hier
  # stattdessen "niri-smart" fest. Hyprland selbst setzt defaultSession nicht.
  services.displayManager.defaultSession = lib.mkForce "niri-smart";

  # --- AUTOMOUNTING ---
  services.udisks2.enable = true;
  environment.systemPackages = [
    pkgs.udiskie
    (pkgs.writeShellScriptBin "travel-power" ''
      case "''${1:-}" in
        on)
          echo quiet > /sys/firmware/acpi/platform_profile 2>/dev/null || true
          for cpu in /sys/devices/system/cpu/cpu*/cpufreq/scaling_max_freq; do
            echo 800000 > "$cpu" 2>/dev/null || true
          done
          echo auto > /sys/bus/pci/devices/0000:01:00.0/power/control 2>/dev/null || true
          ;;
        off)
          echo balanced > /sys/firmware/acpi/platform_profile 2>/dev/null || true
          for cpu in /sys/devices/system/cpu/cpu*/cpufreq/scaling_max_freq; do
            echo 4800000 > "$cpu" 2>/dev/null || true
          done
          ;;
        *) echo "Usage: travel-power {on|off}" >&2; exit 2 ;;
      esac
    '')
  ];
  systemd.user.services.udiskie = {
    description = "Udiskie Automount Service";
    wantedBy = [ "graphical-session.target" ];
    partOf = [ "graphical-session.target" ];
    serviceConfig.ExecStart = "${pkgs.udiskie}/bin/udiskie --no-notify --tray";
  };

  # --- AKKU: eDP-1 60Hz am Akku, 240Hz am Netz (2026-07-21) ---
  # 240Hz-Scanout kostet auf dem OLED spuerbar Strom (2-4W), und weil PSR wegen
  # des eDP-Freeze aus ist, laeuft die Display-Pipe wirklich permanent auf 240Hz.
  # Event-getrieben via `upower --monitor` (kein Polling). Fasst NUR eDP-1 an,
  # Werte muessen zu variables.nix extraMonitorSettings passen (0x0, scale 1.6).
  # Limitation: Hyprland-Config-Reload setzt wieder 240Hz; der naechste
  # AC-Wechsel korrigiert das.
  systemd.user.services.edp-refresh-switcher = {
    description = "eDP-1 refresh: 60Hz on battery, 240Hz on AC";
    wantedBy = [ "graphical-session.target" ];
    partOf = [ "graphical-session.target" ];
    serviceConfig = {
      Restart = "on-failure";
      RestartSec = 5;
      ExecStart = pkgs.writeShellScript "edp-refresh-switcher" ''
        export PATH=/run/current-system/sw/bin:$PATH
        # MODIFIED 2026-08-27 (niri-Migration): erkennt die laufende Session und
        # spricht entweder niri oder Hyprland an. Vorher hart auf hyprctl.
        #
        # Einschraenkung unveraendert: `niri msg output` ist laut --help
        # ausdruecklich temporaer und wird bei einer Config-Aenderung vergessen —
        # genau wie ein Hyprland-Config-Reload wieder 240Hz setzt. Der naechste
        # AC-Wechsel korrigiert das.
        set_rate() {
          rate="$1"
          # Fallback als Glob statt fixem Namen: niris Socket heisst
          # niri.<wayland-display>.<pid>.sock (src/ipc/server.rs), ein fest
          # notierter Name kann also nie matchen. Der Glob wurde dem Loeschen
          # vorgezogen, weil NIRI_SOCKET nur in der importierten Session-Env
          # steht — startet der Service je ausserhalb davon, greift der Glob.
          # Trifft er auf einen verwaisten Socket, scheitert `niri msg` und der
          # Hyprland-Zweig uebernimmt wie bisher.
          if [ -n "''${NIRI_SOCKET:-}" ] || ls "$XDG_RUNTIME_DIR"/niri.*.sock >/dev/null 2>&1; then
            niri msg output eDP-1 mode "2560x1600@$rate" >/dev/null 2>&1 && return 0
          fi
          HYPRLAND_INSTANCE_SIGNATURE=$(ls -t "$XDG_RUNTIME_DIR/hypr" 2>/dev/null | head -1)
          export HYPRLAND_INSTANCE_SIGNATURE
          [ -n "$HYPRLAND_INSTANCE_SIGNATURE" ] || return 0
          hyprctl keyword monitor "eDP-1,2560x1600@$rate,0x0,1.6" >/dev/null
        }
        apply() {
          if [ "$(cat /sys/class/power_supply/ACAD/online)" = "1" ]; then
            [ "$last" = ac ] || { last=ac; set_rate 240; }
          else
            [ "$last" = bat ] || { last=bat; set_rate 60; }
          fi
        }
        last=""
        apply
        upower --monitor | while read -r _; do apply; done
      '';
    };
  };

  # --- AUDIO FIX (Gegen das Klicken/Knallen) ---
  boot.kernelParams = [
    "snd_hda_intel.power_save=0"
    "snd_hda_intel.power_save_controller=N"
    # OLED-Brightness Fix für ASUS Zephyrus G16 GU605 (Intel Meteor Lake + NVIDIA)
    # MODIFIED 2026-07-21: =1 (VESA) -> =3 (Intel HDR Interface). Mit =1 war die
    # Helligkeit wirkungslos (Panel dauerhaft volle Luminanz, intel_backlight-
    # Writes ohne Effekt). Kernel-Log sagt es woertlich: "Panel is missing HDR
    # static metadata. ... If your backlight controls don't work try booting
    # with i915.enable_dpcd_backlight=3." -> Das GU605-OLED kann nur Intels
    # proprietaeres HDR-Backlight-AUX-Interface, auch fuer SDR-Brightness.
    "i915.enable_dpcd_backlight=3"
    # NVIDIA Backlight-Handler deaktivieren (blockiert sonst den Intel DPCD-Pfad)
    # HINWEIS 2026-07-21: Param existiert im aktuellen Treiber nicht mehr
    # ("unknown parameter ... ignored" im Kernel-Log), /sys/class/backlight/
    # nvidia_0 taucht daher wieder auf. Harmlos, aber Brightness-Tools koennen
    # das falsche Device erwischen -> ggf. explizit intel_backlight ansteuern.
    "nvidia.NVreg_EnableBacklightHandler=0"
    "nvidia.NVreg_RegistryDwords=EnableBrightnessControl=0"
    # PSR-Freeze-Fix (2026-06-21): internes OLED-eDP-1 Panel bleibt bei Idle/DPMS
    # im Intel Panel Self Refresh haengen (i915_psr_status: "PSR1 enabled",
    # Status SRDENT) -> eingefrorenes Lockscreen-Standbild, nur auf eDP, nie auf
    # externem DP-1. PSR komplett abschalten.
    "i915.enable_psr=0"
    # FBC-Freeze-Fix (2026-07-01): gleiches Symptom kehrte trotz PSR=0 zurueck.
    # Live-Diagnose bei eingefrorenem Panel: i915_psr_status "PSR mode: disabled"
    # (PSR sauber aus), aber i915_fbc_status "FBC enabled / Compressing: yes" ->
    # Framebuffer Compression bleibt beim DPMS-Wakeup auf einem komprimierten
    # Standbild haengen, nur eDP-1, nie externer DP. FBC abschalten.
    # Diagnose: sudo cat /sys/kernel/debug/dri/*/i915_fbc_status
    "i915.enable_fbc=0"
    # DC-State-Freeze-Fix (2026-07-01): Freeze kehrte trotz PSR=0 UND FBC=0
    # zurueck. Live-Analyse bei eingefrorenem Panel: KEIN Kernel-Fehler, Hyprland
    # haelt eDP-1 fuer gesund (dpms on), aber weder Modeset noch voller Output-
    # Neuaufbau holen das Bild zurueck -> Wedge sitzt in der i915-Pipe/Power-Well
    # unter dem Compositor. DC5/DC6 (Display Power Wells) sind das letzte
    # SW-unaware Stromsparfeature -> abschalten. Diagnose bei frozen Panel:
    # sudo cat /sys/kernel/debug/dri/*/i915_dmc_info  (DC5->DC6 count)
    "i915.enable_dc=0"
    # HINWEIS 2026-07-16 (Foren-/Upstream-Recherche): (a) Die PSR-Sync-Failures
    # sind laut Intel-Community bis in 2026er-Kernel ungeloest -> Workarounds
    # bleiben noetig. (b) Auf manchen Meteor-Lake-Geraeten half enable_psr=2
    # statt =0 (CachyOS-Forum) — Plan B, falls der Freeze je zurueckkehrt.
    # (c) WICHTIG: Neuere Kernel koennen MTL-Grafik an den `xe`-Treiber statt
    # i915 binden — dann sind ALLE drei i915.*-Params wirkungslos. Check auf meo:
    #   lspci -k | grep -A3 VGA   (Kernel driver in use: i915 oder xe?)
    # Falls xe: Params auf xe.enable_psr=0 etc. umstellen.
  ];

  # --- NVIDIA SUSPEND-FREEZE-FIX (2026-07-10) ---
  # Symptom: beim Zuklappen/Suspend wedged die Maschine auf blauem Konsolen-Screen:
  #   [nvidia-drm] *ERROR* ... Failed to register auto-value-update on pre-wait
  #                value for sync FD semaphore surface
  #   Freezing user space processes failed after 20s (2-3 tasks refusing to freeze)
  # Root Cause: ein GPU-Prozess haengt im uninterruptiblen NVIDIA-Fence-Wait
  # (__nv_drm_semsurf_wait_fence_work_cb). Der Kernel-Freezer kann ihn nicht
  # einfrieren -> Suspend bricht ab -> Hard-Reset noetig. VRAM-Preservation
  # (PreserveVideoMemoryAllocations=1) + nvidia-suspend/resume.service sind bereits
  # aktiv (upstream nvidia-drivers.nix), also NICHT die Ursache.
  # Fix Schritt 1: finegrained RTD3-Runtime-PM abschalten. Upstream markiert es
  # selbst als "Experimental, can cause sleep/suspend to fail" -> die RTD3-
  # Power-State-Uebergaenge racen mit dem Suspend-Freeze. Trade-off: dGPU bleibt
  # bei Idle unter Prime-Offload angeschaltet (etwas mehr Akkuverbrauch), dafuer
  # stabiler Suspend. mkForce, weil upstream finegrained=true hart setzt.
  # Wenn die semsurf-Fence-Fehler danach WEITER auftreten: Schritt 2 = auf das
  # NVIDIA open kernel module wechseln (RTX 4080/Ada wird voll unterstuetzt, ist
  # NVIDIAs empfohlener Pfad auf Treiber 555+ und hat die modernere Wayland-
  # Explicit-Sync-Implementierung):  hardware.nvidia.open = lib.mkForce true;
  hardware.nvidia.powerManagement.finegrained = lib.mkForce false;
  # Schritt 2 GESCHEITERT (2026-07-22): open kernel module (595.84) getestet,
  # Suspend haengte sich beim ZWEITEN Zyklus auf — anderes Muster als der alte
  # semsurf-Bug (1. Suspend/Resume ok; 2. Versuch hing VOR dem Userspace-Freeze,
  # System lief blind weiter, Hard-Reset noetig; journal des Boots: 09:42:31
  # "Starting System Suspend..." ohne jede Folgezeile). Verdacht: GPU-Prozess
  # nach Resume #1 in unkillbarem Wait, evtl. weil open+595 automatisch auf
  # powerManagement.kernelSuspendNotifier umschaltet (nvidia-suspend/resume-
  # Units mit VRAM-Preservation entfallen). Falls je nochmal probiert:
  # open=true + kernelSuspendNotifier=false waere die naechste Variante.
  # Bis dahin: proprietaeres Modul = known-good.
  # KORREKTUR 2026-10-14: das mkForce false schaltet RTD3 NICHT ab. Der
  # Treiber-Default NVreg_DynamicPowerManagement=3 aktiviert auf Ada fein-
  # granulares RTD3 von selbst (/proc/driver/nvidia/gpus/*/power: "Runtime D3
  # status: Enabled (fine-grained)", power/control=auto). finegrained=true
  # haette nur 0x02 + udev-Regeln ergaenzt. Der Fix kostet also keine Akku-
  # laufzeit; ob er je etwas am Freeze geaendert hat, ist damit offen (seit
  # der niri-Migration 27.08. kein Suspend-Fehler mehr im Journal, 46 Zyklen).
  # Bleibt so, um nichts anzufassen, was laeuft. Details + Werkzeuge
  # (dgpu-status, on-nvidia, supergfxctl): modules/meo/dgpu-power.nix.


  services.pipewire = {
    enable = true;
    alsa.enable = true;
    pulse.enable = true;
    # MODIFIED 2026-07-16: Audio-Knackser-Fix modernisiert. Der alte Block
    # (context.properties.node.pause-on-idle=false) betrifft nur Node-Scheduling,
    # NICHT das Device-Suspend, das die Pops verursacht — praktisch wirkungslos.
    # Der etablierte Fix ist die WirePlumber-Regel session.suspend-timeout-
    # seconds=0 (Sink wird nie suspendiert -> kein Knacksen beim Aufwachen).
    wireplumber.extraConfig."51-disable-suspend" = {
      "monitor.alsa.rules" = [
        {
          matches = [ { "node.name" = "~alsa_output.*"; } ];
          actions.update-props."session.suspend-timeout-seconds" = 0;
        }
      ];
    };
  };

  # --- WEITERE SERVICES ---
  services.gnome.gnome-keyring.enable = true;
  security.pam.services.login.enableGnomeKeyring = true;

  services.udev.extraRules = ''
    # Keychron Geräte (Vendor ID 3434)
    KERNEL=="hidraw*", SUBSYSTEM=="hidraw", ATTRS{idVendor}=="3434", TAG+="uaccess"
    # STM32 Bootloader
    SUBSYSTEM=="usb", ATTRS{idVendor}=="0483", ATTRS{idProduct}=="df11", TAG+="uaccess"
    # Keychron Link Dongle
    SUBSYSTEM=="usb", ATTRS{idVendor}=="3434", TAG+="uaccess"
    # Akku-Ladelimit 80% (2026-07-21): Akku ist bereits auf 80.5% Design-Kapazitaet
    # (72.5/90 Wh) degradiert. Limit bremst weitere Alterung; asus-wmi setzt das
    # Attribut beim Boot auf 100 zurueck, daher per udev bei jedem BAT1-Event neu.
    ACTION=="add|change", SUBSYSTEM=="power_supply", KERNEL=="BAT1", ATTR{charge_control_end_threshold}="80"
  '';

  # hypridle: seit 2026-10-27 zentral abgeschaltet, siehe
  # services.hypridle.enable in modules/upstream/core/packages.nix.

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
  # MODIFIED 2026-10-06: lidSwitchDocked "ignore" -> "suspend". Das revidiert
  # bewusst die Entscheidung vom 2026-07-01, die unten noch einmal steht.
  #
  # WAS "DOCKED" WIRKLICH HEISST — der Grund, warum die alte Regel in der
  # Praxis fast immer griff: nicht "in einer Dockingstation", sondern laut
  # `man 5 logind.conf` woertlich "if the system is inserted in a docking
  # station, OR IF MORE THAN ONE DISPLAY IS CONNECTED". Am Schreibtisch haengt
  # immer mindestens ein externer Schirm, also war der Lid-Handler dort
  # dauerhaft "ignore". Zuklappen tat schlicht nichts; was man sah, war der
  # Idle-Lock der Shell, der irgendwann spaeter den Lockscreen auf alle
  # Schirme legte und sie dabei anliess.
  #
  # Reihenfolge laut derselben Manpage: Docked > ExternalPower > LidSwitch.
  # Docked gewinnt, sobald ein zweiter Schirm haengt — deshalb nuetzten die
  # beiden anderen Zeilen am Schreibtisch gar nichts.
  #
  # ALTE BEGRUENDUNG (2026-07-01), zur Einordnung: damals war "docked ->
  # ignore" gewollt, damit Maschine und externer Monitor weiterlaufen, und der
  # interne Panel durfte NICHT per DPMS abgeschaltet werden (eDP-OLED-Freeze,
  # siehe kernelParams i915.enable_dc=0). Der Freeze-Punkt gilt unveraendert —
  # er betrifft aber DPMS-off/on, nicht Suspend/Resume. Suspend macht einen
  # vollen Modeset und ist auf diesem Host seit jeher der Weg ohne externen
  # Schirm; er war nie das Problem.
  #
  # Das "weiterlaufen lassen" ist nicht verloren, es ist nur nicht mehr der
  # Default: modules/meo/scripts/clamshell-toggle.nix haengt den Lid-Handler
  # auf Zuruf per Inhibitor aus (Mod+Alt+D).
  services.logind = {
    lidSwitch = "suspend"; # Akku: schlafen
    lidSwitchDocked = "lock"; # >1 Schirm: nur sperren, weiterlaufen
    lidSwitchExternalPower = "lock"; # am Strom: nur sperren, weiterlaufen
  };

  # --- LOCK VOR SUSPEND ---
  # Unit ausgelagert nach modules/meo/lock-before-sleep.nix (geteilt mit
  # meo-work), siehe dort fuer die Begruendung.

  # --- LOCALE: en_GB fuer Bambu Studio (2026-07-04) ---
  # Bambu Studio (AppImage, wxWidgets) versucht die UI-Sprache "English" auf das
  # glibc-Locale en_GB.UTF-8 zu setzen und wirft sonst "Switching Bambu Studio to
  # language en_GB failed". Der Ubuntu-Rat (locale-gen/dpkg-reconfigure) gilt auf
  # NixOS nicht — Locales sind deklarativ. supportedLocales ersetzt den Default
  # komplett, daher die bestehenden 3 (C, en_US, de_CH aus system.nix) explizit
  # mituebernehmen + en_GB.UTF-8 ergaenzen. Nur meo, weil Bambu nur hier laeuft.
  i18n.supportedLocales = [
    "C.UTF-8/UTF-8"
    "en_US.UTF-8/UTF-8"
    "de_CH.UTF-8/UTF-8"
    "en_GB.UTF-8/UTF-8"
  ];

  # --- TRAVEL-MODE: root-helper für CPU/GPU Power-Knobs ---
  security.sudo.extraRules = [{
    users = [ "meo" ];
    commands = [
      { command = "/run/current-system/sw/bin/travel-power"; options = [ "NOPASSWD" ]; }
    ];
  }];

  # --- DISK-SWAP als Überlauf hinter zram (Notnetz gegen OOM-Kills) ---
  # Gleiches Muster wie auf meo-work: zram (50% ≈ 15 GB, Prio 5) füllt sich
  # zuerst, kalte Seiten laufen danach in die Swap-Datei über (Prio negativ).
  # Anlass 2026-08-14: Blender in 3 der letzten 4 Boots per OOM-Killer
  # abgeschossen (bis 24 GB RSS, Mondlampen-Szene), Bambu Studio 2× beim
  # Slicen (18-23 GB RSS) — 30 GB RAM + zram allein reichen für die Peaks
  # nicht. 32 GiB Puffer; Root (ext4, NVMe) hat >600 GB frei.
  swapDevices = [{
    device = "/swapfile";
    size = 32 * 1024;   # 32 GiB
  }];
  # zram mag Einzelseiten (kein Read-ahead beim Swap-In) — wie auf meo-work.
  boot.kernel.sysctl."vm.page-cluster" = 0;

  # --- BENUTZER & GRUPPEN ---
  # "input"/"uinput" entfernt (17.11.2026): damit konnte jedes Programm unter
  # meo Tastatureingaben mitlesen und einschleusen. kanata braucht das nicht,
  # der Dienst bringt die Gruppen selbst mit (SupplementaryGroups).
  users.users."meo".extraGroups = [ "dialout" ];

  # --- STANDARD ANWENDUNGEN ---
  xdg.mime.defaultApplications = {
    "text/html" = "vivaldi-stable.desktop";
    "x-scheme-handler/http" = "vivaldi-stable.desktop";
    "x-scheme-handler/https" = "vivaldi-stable.desktop";
    "x-scheme-handler/about" = "vivaldi-stable.desktop";
    "x-scheme-handler/unknown" = "vivaldi-stable.desktop";
  };
}
