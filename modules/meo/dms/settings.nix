# DMS-Einstellungen: EINMALIGE ERSTBEFUELLUNG, danach gehoert die Datei DMS.
#
# MODIFIED 2026-09-01. Vorher setzte diese Datei die Modul-Option
# programs.dank-material-shell.settings. Das war ein Fehler mit Folgen:
#
#   Das DMS-Modul schreibt diese Option per `xdg.configFile … source = …`.
#   `source` heisst in home-manager IMMER Symlink in den Nix-Store, und der
#   Store gehoert root und ist schreibgeschuetzt. Sobald EIN Schluessel
#   gesetzt war, wurde die GANZE Datei unveraenderlich — und settings.json
#   kennt 353 Schluessel. Elf davon kamen aus Nix (plus sechs aus dem
#   Stylix-Ziel), die uebrigen 342 fielen bei jedem Start auf DMS'
#   Werkseinstellung zurueck. In der Oberflaeche vorgenommene Aenderungen
#   lebten nur im Arbeitsspeicher und waren nach jedem Neustart weg.
#   Dasselbe galt fuer ~/.local/state/DankMaterialShell/session.json, das
#   ueber programs.dank-material-shell.session am Stylix-Ziel hing
#   (Hell/Dunkel-Modus, Nachtmodus, angeheftete Programme, Wetterort …).
#
# Bei einer Datei, die die Anwendung selbst schreibt, ist die Frage nicht
# „setzt Nix den richtigen Wert", sondern WEM DIE DATEI GEHOERT. Genau eine
# Partei kann sie besitzen. Hier ist es DMS; Nix legt sie nur an, wenn sie
# fehlt, und fasst sie danach nie wieder an.
#
# Konsequenz, bewusst in Kauf genommen: Der Ist-Zustand der Oberflaeche
# steht nicht mehr im Repo und wandert nicht automatisch auf meo-work.
# Reproduzierbar bleibt der ERSTE Start — die sicherheits- und
# hardwarerelevanten Werte unten.
{
  config,
  lib,
  pkgs,
  host,
  ...
}: let
  vars = import ../../../hosts/${host}/variables.nix;

  # Darf DMS die Schirme per DPMS abschalten? Auf meo nein (eDP-OLED-Freeze).
  screenOff = vars.dmsScreenOff or false;

  # Werte, die IMMER gelten — sie werden bei jeder Aktivierung in eine
  # bestehende settings.json hineingemischt, nicht nur beim ersten Start.
  # Alles, was hier NICHT steht, gehoert weiterhin DMS (Widget-Layouts,
  # Theme-Zustand, was der User in der GUI klickt).
  overrides = {
    # Sperre nach 10 Minuten Untaetigkeit, wie zuvor unter Noctalia.
    # DMS' Werkseinstellung ist 0 = NIE sperren.
    acLockTimeout = 600;
    batteryLockTimeout = 600;

    # --- Bildschirm-Abschaltung ---
    # MODIFIED 2026-10-07. Bis hierher stand hier NUR fadeToDpmsEnabled, und
    # das war der falsche Schalter: die Schirme gingen nie aus (bemerkt, als
    # die Kiste eine Mittagspause lang mit Lockscreen durchleuchtete).
    #
    # DMS' Kette, nachgelesen in der Quelle von dms-shell 1.7-beta:
    #   IdleService.qml:20  monitorTimeout = isOnBattery ? batteryMonitorTimeout
    #                                                    : acMonitorTimeout
    #   IdleService.qml:43  monitorOffMonitor.enabled = base
    #                                 && monitorTimeout > 0 && ...
    #   IdleService.qml:86  erst DANN wird fadeToDpmsEnabled ueberhaupt gelesen
    #
    # fadeToDpmsEnabled entscheidet also nur, ob vor dem Abschalten
    # ueberblendet wird. Der EINSCHALTER sind die *MonitorTimeout-Werte, und
    # deren Werkseinstellung ist 0 = nie (SettingsSpec.js:915/933). Ein
    # Timeout von 0 laesst den IdleMonitor gar nicht erst scharf werden.
    #
    # 660 liegt bewusst HINTER acLockTimeout (600): erst sperren, dann dunkel.
    # Auf Akku frueher, da zaehlt jede Minute Panel.
    #
    # Auf meo bleiben beide auf 0 — dmsScreenOff ist dort false wegen des
    # eDP-OLED-Freeze (DPMS-off->on wedged die i915-Pipe, nur Reboot hilft).
    # Das ist dieselbe Sperre wie bei idleScreenOff, siehe variables.nix.
    acMonitorTimeout =
      if screenOff
      then 660
      else 0;
    batteryMonitorTimeout =
      if screenOff
      then 300
      else 0;

    # Nur Kosmetik: sanftes Abblenden statt hartem Schwarz, bevor DPMS greift.
    fadeToDpmsEnabled = screenOff;
    fadeToDpmsGracePeriod = 5;

    # ADDED 2026-12-27. DMS schaltet sonst beim Sperren sofort alle Monitore
    # ab. Ist dabei der Laptop-Deckel zu (eDP-1 abgemeldet), waechst der
    # Grafikspeicher von niri 26.04 um rund 1 GB/min, bis RAM und Swap voll
    # sind und der Kernel niri beendet (sah aus wie ein Neustart ueber Nacht).
    # Gemessen: gesperrt + eDP-1 weg + Monitore aus = Leck; fehlt eine der
    # drei Bedingungen, bleibt der Speicher flach. Erst wieder einschalten,
    # wenn der Deckel-Test (3 min zu, `drm-total` von niri in fdinfo) flach ist.
    lockScreenPowerOffMonitorsOnLock = false;

    # DMS' Dock ist per Default AUS; Noctalia hatte eines.
    showDock = true;

    # Schriften aus Stylix, damit DMS beim ersten Start zum Rest des Systems
    # passt. Bewusst NICHT die frueher hier gesetzte Nerd-Font als
    # UI-Schrift: DMS ist Quickshell, also Qt, und Qt-Schriftmetriken waren
    # in dieser Konfiguration schon einmal die Ursache abgeschnittener
    # Popups (siehe qt-apps-need-rejectfont-not-substitution).
    fontFamily = config.stylix.fonts.sansSerif.name;
    monoFontFamily = config.stylix.fonts.monospace.name;
  };

  overrideFile = (pkgs.formats.json {}).generate "dms-settings-overrides.json" overrides;

  # ADDED 2026-12-25. Wechselnde Hintergruende als Einbrennschutz fuer das OLED.
  # 0 oder fehlend = aus. Hostlokal (variables.nix), weil der Grund Hardware
  # ist und weil DMS den Ordner aus dem aktuellen Bild ableitet: liegt das
  # Bild im Nix-Store, waere der "Ordner" /nix/store.
  #
  # Diese Schluessel leben in session.json, nicht in settings.json
  # (SessionSpec.js: wallpaperCycling*). Zufaellig statt der Reihe nach, damit
  # nicht jeden Morgen dasselbe Bild zuerst steht.
  cycleSecs = vars.dmsWallpaperCycleSecs or 0;
  sessionOverrides = lib.optionalAttrs (cycleSecs > 0) {
    wallpaperCyclingEnabled = true;
    wallpaperCyclingMode = "interval";
    wallpaperCyclingInterval = cycleSecs;
    wallpaperCyclingRandom = true;
  };
  sessionOverrideFile = (pkgs.formats.json {}).generate "dms-session-overrides.json" sessionOverrides;

  # Wallpaper fuer die Erstbefuellung. Bevorzugt die Datei im Repo statt des
  # Store-Pfads: der Store-Pfad ueberlebt keine Garbage Collection, das Repo
  # schon, und DMS soll das Bild spaeter selbst wechseln koennen.
  repoWallpaper = "${config.home.homeDirectory}/nixos-config/wallpapers/${baseNameOf vars.stylixImage}";
  storeWallpaper = "${config.stylix.image}";

  jq = lib.getExe pkgs.jq;
in {
  # Das Stylix-Ziel schreibt in dieselbe Option und wuerde die Datei erneut
  # zum Store-Symlink machen. DMS faerbt sich stattdessen selbst aus dem
  # Wallpaper (matugen, currentThemeName = "dynamic") — aus demselben Bild,
  # aus dem Stylix seine base16-Palette zieht, die Ergebnisse liegen also
  # nah beieinander.
  stylix.targets.dank-material-shell.enable = false;

  home.activation.dmsSeedConfig = lib.hm.dag.entryAfter ["linkGeneration"] ''
    if [[ -v DRY_RUN ]]; then
      echo "Wuerde DMS-Konfiguration erstbefuellen, falls sie fehlt"
    else
      dmsSeed() {
        local target="$1" json="$2"
        local base="$target.backup"

        # Echte Datei vorhanden -> sie gehoert DMS. Nicht anfassen.
        if [[ -f "$target" && ! -L "$target" ]]; then
          return 0
        fi

        # Ein Symlink kann nur ein Ueberbleibsel einer frueheren Generation
        # sein, in der Nix die Datei noch geschrieben hat.
        [[ -L "$target" ]] && rm -f "$target"
        mkdir -p "$(dirname "$target")"

        # Als Grundlage die von home-manager beiseitegeschobene aeltere
        # Konfiguration nehmen, sofern sie existiert UND gueltiges JSON ist.
        if [[ -f "$base" ]] && ${jq} -e . "$base" >/dev/null 2>&1; then
          ${jq} --argjson ov "$json" '. * $ov' "$base" > "$target"
          echo "DMS: $target aus $base uebernommen"
        else
          printf '%s\n' "$json" > "$target"
          echo "DMS: $target neu angelegt"
        fi
      }

      # Wie dmsSeed, aber fuer Werte, die bei JEDER Aktivierung gelten sollen.
      #
      # ADDED 2026-10-07. dmsSeed allein war zu wenig und das auf die
      # unauffaelligste denkbare Art: es steigt bei einer bestehenden echten
      # Datei sofort aus. DMS legt seine settings.json aber schon beim ersten
      # Start selbst an (hier: .firstlaunch vom 2026-10-05 17:15). Jeder Wert,
      # der NACH diesem Zeitpunkt in overrides landete, erreichte die Datei
      # also nie — ohne Fehler, ohne Warnung, ohne Spur. Genau so blieb die
      # Bildschirm-Abschaltung monatelang unbemerkt wirkungslos.
      #
      # Gemischt wird mit `. * $ov`: NUR die Schluessel aus overrides werden
      # gesetzt, alles andere in der Datei bleibt unangetastet (Widget-
      # Layouts, Theme-Zustand, GUI-Klicks). Der Preis ist ehrlich: was in
      # overrides steht, gehoert ab jetzt Nix — eine Aenderung in der
      # DMS-Oberflaeche daran haelt bis zum naechsten `fr`. Wer einen Wert
      # beweglich haben will, nimmt ihn aus overrides raus.
      #
      # Der Vergleich vorweg verhindert, dass die Datei bei jedem Rebuild neu
      # geschrieben wird — DMS beobachtet sie und wuerde sonst grundlos neu
      # laden.
      dmsEnforce() {
        local target="$1" json="$2"
        local tmp="$target.hm-new"

        mkdir -p "$(dirname "$target")"
        if [[ -L "$target" ]]; then
          rm -f "$target"
        fi

        if [[ -f "$target" ]] && ${jq} -e . "$target" >/dev/null 2>&1; then
          if ${jq} --argjson ov "$json" -e '. * $ov == .' "$target" >/dev/null 2>&1; then
            return 0
          fi
          ${jq} --argjson ov "$json" '. * $ov' "$target" > "$tmp"
          mv "$tmp" "$target"
          echo "DMS: erzwungene Werte in $target aktualisiert"
        else
          printf '%s\n' "$json" > "$target"
          echo "DMS: $target neu angelegt"
        fi
      }

      # ---- settings.json ----
      # dmsEnforce statt dmsSeed, Begruendung direkt darueber.
      dmsEnforce "$HOME/.config/DankMaterialShell/settings.json" "$(cat ${overrideFile})"

      # ---- session.json ----
      wp="${repoWallpaper}"
      [[ -f "$wp" ]] || wp="${storeWallpaper}"
      dmsSeed "$HOME/.local/state/DankMaterialShell/session.json" \
        "$(${jq} -n --arg wp "$wp" '{wallpaperPath:$wp, wallpaperPathDark:$wp, wallpaperPathLight:$wp}')"
      # NACH dmsSeed: dmsEnforce legt eine fehlende Datei selbst an, dann
      # wuerde dmsSeed sie fuer befuellt halten und das Wallpaper auslassen.
      dmsEnforce "$HOME/.local/state/DankMaterialShell/session.json" "$(cat ${sessionOverrideFile})"
    fi
  '';
}
