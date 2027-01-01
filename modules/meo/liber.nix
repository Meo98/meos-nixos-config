{
  config,
  lib,
  pkgs,
  inputs,
  ...
}: let
  # Liber (bis 0.6.0 «Dogear», umbenannt 2026-12-28; Probelauf nur auf meo):
  # eigener Lese-Server vor Audiobookshelf für Handy-App und Web. Ab 0.9.0 scannt
  # Liber die Bibliothek selbst (/srv/medien nur lesend; Index, Cover und
  # Comic-Seiten in State/Cache). Anmeldung und Fortschritt bleiben bis zur
  # Ablösung in ABS.
  # Code und Paket: ~/Dokumente/Private/buecherei (Flake-Input `liber`).
  #
  #   Handy -> https://meo.tailec8a46.ts.net:8924 (tailscale serve)
  #         -> 127.0.0.1:8095 (dieser Dienst) -> ABS 127.0.0.1:13378
  #
  # Geheimnis: nur der Lese-Schlüssel für den ID-Abgleich (LoadCredential unten);
  # sonst bringt jede Anfrage ihr ABS-Token selbst mit.
  # callPackage mit den System-pkgs: unrar ist unfrei, allowUnfree gilt hier.
  paket = pkgs.callPackage "${inputs.liber}/nix/server.nix" {};
  port = 8095;
  medien = "/srv/medien";

  # Umschalter Etappe 3 (Entscheid 18): false = Hybrid wie heute (Anmeldung und
  # Fortschritt in ABS, ABS läuft). true = eigene Konten (LIBER_KONTEN=eigen),
  # Liber darf in die Medienwurzeln schreiben, ABS startet nicht mehr.
  # Rückfall: wieder false und `fr` (der Hybrid ist der Stand vor dem Umschalten).
  # Ablauf: ~/Dokumente/Private/buecherei/docs/umschalten-von-abs.md
  eigen = false;

  # = StateDirectory/CacheDirectory unten (systemd legt beide an).
  stateDir = "/var/lib/liber";
  cacheDir = "/var/cache/liber";
  # Tägliche Stände von liber.db + Cover (enthalten Passwort-Hashes: 0700).
  sicherungDir = "/var/backup/liber";
  # Datenordner von ABS (WorkingDirectory; CONFIG_PATH/METADATA_PATH sind
  # dort die Vorgaben ./config und ./metadata).
  absDir = "/var/lib/${config.services.audiobookshelf.dataDir}";
  absUser = config.services.audiobookshelf.user;

  # Sicherungsskript aus dem Liber-Repo (nix/sicherung.nix, nur sqlite3 +
  # coreutils): liber-sicherung <state-dir> <ziel-dir> [behalten=14].
  sicherung = pkgs.callPackage "${inputs.liber}/nix/sicherung.nix" {};

  # Gemeinsame Umgebung für den Dienst und das Werkzeug liber-uebernahme, damit
  # beide dieselbe Instanz sehen. Keine Geheimnisse hier: die Werte landen im
  # Store und (beim Werkzeug) auf der systemd-run-Kommandozeile.
  umgebung =
    {
      LIBER_PORT = toString port;
      ABS_URL = "http://127.0.0.1:${toString config.services.audiobookshelf.port}";
      # Suche und Anfragen (Teil 3) laufen über Shelfmark; Port aus dessen Modul.
      SHELFMARK_URL = "http://127.0.0.1:${config.services.shelfmark.environment.FLASK_PORT}";
      MEDIEN_DIR = medien;
      # Web-Oberfläche (Teil 6): öffentliche Origin hinter tailscale serve,
      # falls der Host-Header dort nicht unverändert ankommt (CSRF-Prüfung).
      LIBER_ORIGIN = "https://meo.tailec8a46.ts.net:8924";
      # Verwaltung (Teil 7): Knopf «In Audiobookshelf öffnen» zeigt hierhin.
      ABS_WEB_URL = "https://meo.tailec8a46.ts.net:8922/audiobookshelf";
      # Eigene Bibliothek (ab 0.9.0, abgenommen 2026-12-29), Hybrid: Anmeldung und
      # Fortschritt bleiben in ABS. Rückfall: LIBER_BACKEND = "abs".
      LIBER_BACKEND = "nativ";
      # Audible-Katalog der eigenen Anbieter (Etappe 3). Kein Google-Books-Key.
      AUDIBLE_REGION = "de";
      CACHE_DIR = cacheDir;
      STATE_DIR = stateDir;
      UNRAR = lib.getExe pkgs.unrar;
      # Ohne UTF-8-Locale kodiert die JVM Dateinamen als ASCII: Umlaute in
      # Pfaden (Argumente an unrar, Dateizugriff) würden zu "?".
      LANG = "C.UTF-8";
      LC_ALL = "C.UTF-8";
    }
    // lib.optionalAttrs eigen {
      # Konten und Fortschritt in liber.db statt in ABS (nach der Übernahme).
      LIBER_KONTEN = "eigen";
    };

  # sudo liber-uebernahme --hilfe | --probe [--json] | --echt | --zurueck | …
  # Startet `liber-server uebernahme` als Benutzer liber mit derselben Umgebung
  # und ähnlicher Sandbox wie der Dienst: /srv/medien nur lesen (--neu-lesen
  # braucht die Gruppe medien), schreiben nur in State/Cache, eigenes /tmp
  # (sqlite-jdbc entpackt dort seine native Bibliothek), kein Netz und keine
  # Geräte (das Werkzeug macht keine Netzaufrufe). Der Dienst muss dafür
  # gestoppt sein, sonst endet das Werkzeug mit Exit 3. Der Exit-Code kommt
  # über --wait durch.
  liber-uebernahme = pkgs.writeShellApplication {
    name = "liber-uebernahme";
    runtimeInputs = [config.systemd.package pkgs.coreutils];
    text = ''
      if [ "$(id -u)" -ne 0 ]; then
        echo "liber-uebernahme: nur als root, also «sudo liber-uebernahme …»" >&2
        exit 2
      fi
      exec systemd-run --uid=liber --gid=liber --pipe --wait --collect --quiet \
        -p ProtectSystem=strict \
        -p ProtectHome=yes \
        -p PrivateTmp=yes \
        -p NoNewPrivileges=yes \
        -p PrivateNetwork=yes \
        -p PrivateDevices=yes \
        -p UMask=0077 \
        -p SupplementaryGroups=medien \
        -p ReadOnlyPaths=${medien} \
        -p "ReadWritePaths=${stateDir} ${cacheDir}" \
        ${lib.concatMapStringsSep " " (n: "--setenv=${lib.escapeShellArg "${n}=${umgebung.${n}}"}") (lib.attrNames umgebung)} \
        ${paket}/bin/liber-server uebernahme "$@"
    '';
  };

  # sudo liber-uebernahme-kopie: legt die ABS-Kopie an den festen Ort
  # ${stateDir}/uebernahme/ (absdatabase.sqlite + cover/<item-id>/), den das
  # Werkzeug erwartet: Ordner 0700, alles darin liber und 0600/0700.
  # Die Kopie enthält Passwort-Hashes und Tokens: nie ins Repo, nie in
  # Syncthing, nach dem Umschalten mit «liber-uebernahme --aufraeumen» löschen.
  #
  # Vertrauensfluss: root öffnet nie einen Pfad, den ein anderer Benutzer
  # verändern kann.
  #   1. root legt in /run einen eigenen Ordner an (0711, nur durchgehen) und
  #      darin abs/ für den ABS-Benutzer.
  #   2. Als ABS-Benutzer: Online-Backup der Live-DB und Cover nach abs/. Auch
  #      `sqlite3 -readonly` legt -wal/-shm neben der Quelle an; als ABS-Benutzer
  #      gehören die ABS, nicht root.
  #   3. root sperrt abs/ (Besitz root, 0700, dann alles darin root und
  #      go=, ohne Symlinks zu folgen) und prüft: nur gewöhnliche Dateien und
  #      Ordner, alles root, keine Datei mit weiteren harten Links.
  #   4. root übergibt abs/ an liber (erst chmod go=, dann chown -P).
  #   5. Als liber: Integritätsprüfung und alle Schreibzugriffe in
  #      ${stateDir}/uebernahme/ (eigener Baum von liber).
  liber-uebernahme-kopie-abs = pkgs.writeShellApplication {
    name = "liber-uebernahme-kopie-abs";
    runtimeInputs = [pkgs.sqlite pkgs.coreutils pkgs.findutils];
    text = ''
      # Läuft als ABS-Benutzer: <quelle> <items> <ablage>
      quelle=$1 items=$2 ablage=$3
      umask 077
      [ -f "$quelle" ] || { echo "liber-uebernahme-kopie: keine ABS-Datenbank unter $quelle" >&2; exit 1; }
      # Online-Backup über eine Lese-Verbindung (konsistent, auch neben dem laufenden ABS).
      sqlite3 -readonly -bail "$quelle" ".backup '$ablage/absdatabase.sqlite'"
      # Cover aus metadata/items/<id>/cover.* nach cover/<id>/; nur IDs ohne Sonderzeichen.
      mkdir -- "$ablage/cover"
      if [ -d "$items" ]; then
        while IFS= read -r -d "" datei; do
          id=$(basename -- "$(dirname -- "$datei")")
          [[ $id =~ ^[A-Za-z0-9_-]+$ ]] || continue
          mkdir -p -- "$ablage/cover/$id"
          cp -- "$datei" "$ablage/cover/$id/"
        done < <(find "$items" -mindepth 2 -maxdepth 2 -type f -name 'cover.*' -print0)
      fi
    '';
  };
  liber-uebernahme-kopie = pkgs.writeShellApplication {
    name = "liber-uebernahme-kopie";
    runtimeInputs = [config.systemd.package pkgs.sqlite pkgs.coreutils pkgs.findutils pkgs.util-linux];
    text = ''
      abbruch() { echo "liber-uebernahme-kopie: $*" >&2; exit 1; }
      als_liber() { runuser -u liber -- "$@"; }
      [ "$(id -u)" -eq 0 ] || abbruch "nur als root, also «sudo liber-uebernahme-kopie»"

      quelle=${absDir}/config/absdatabase.sqlite
      items=${absDir}/metadata/items
      ziel=${stateDir}/uebernahme
      umask 077

      if systemctl is-active --quiet audiobookshelf.service; then
        echo "liber-uebernahme-kopie: Audiobookshelf läuft noch. Für den letzten Lauf ABS zuerst stoppen («systemctl stop audiobookshelf»)." >&2
      fi
      [ -d ${stateDir} ] || abbruch "${stateDir} fehlt (Liber einmal starten)"

      # 1. Zwischenablage: Ordner gehört root (0711), nur abs/ dem ABS-Benutzer.
      zwischen=$(mktemp -d /run/liber-kopie.XXXXXX)
      aufraeumen() {
        rm -rf -- "$zwischen"
        als_liber rm -rf -- "$ziel/absdatabase.sqlite.teil" "$ziel/cover.teil" || true
      }
      trap aufraeumen EXIT
      chmod 0711 "$zwischen"
      ablage=$zwischen/abs
      install -d -m 0700 -o ${absUser} "$ablage"

      # 2. Lesen als ABS-Benutzer.
      runuser -u ${absUser} -- ${lib.getExe liber-uebernahme-kopie-abs} "$quelle" "$items" "$ablage" \
        || abbruch "Kopie der ABS-Daten fehlgeschlagen"

      # 3. Sperren: erst der Ordner selbst, dann alles darin; nie Symlinks folgen.
      chown -P root:root "$ablage"
      chmod 0700 "$ablage"
      chown -R -P root:root "$ablage"
      chmod -R go= "$ablage"
      # Abbruch bei: weder Datei noch Ordner, nicht root, Datei mit weiteren harten Links.
      fremd=$(find "$ablage" \( \( ! -type f ! -type d \) -o ! -user root -o \( -type f -links +1 \) \) -print -quit)
      [ -z "$fremd" ] || abbruch "unerwarteter Eintrag in der Zwischenablage (kein Ordner oder keine Datei, nicht root, oder harter Link)"
      [ -f "$ablage/absdatabase.sqlite" ] || abbruch "Backup fehlt in der Zwischenablage"
      anzahl=$(find "$ablage/cover" -type f | wc -l)

      # 4. Übergabe an liber.
      chmod -R go= "$ablage"
      chown -R -P liber:liber "$ablage"

      # 5. Prüfen und Schreiben nur als liber.
      pruefung=$(als_liber sqlite3 -readonly "$ablage/absdatabase.sqlite" "PRAGMA integrity_check") \
        || abbruch "integrity_check nicht lesbar"
      [ "$pruefung" = ok ] || abbruch "integrity_check: $pruefung"
      als_liber install -d -m 0700 "$ziel"
      als_liber cp -- "$ablage/absdatabase.sqlite" "$ziel/absdatabase.sqlite.teil"
      als_liber mv -f -T -- "$ziel/absdatabase.sqlite.teil" "$ziel/absdatabase.sqlite"
      als_liber rm -rf -- "$ziel/cover.teil"
      als_liber cp -R -P -- "$ablage/cover" "$ziel/cover.teil"
      als_liber rm -rf -- "$ziel/cover"
      als_liber mv -T -- "$ziel/cover.teil" "$ziel/cover"
      als_liber chmod -R go= "$ziel"

      echo "liber-uebernahme-kopie: Kopie in $ziel (Datenbank, $anzahl Cover)"
      echo "liber-uebernahme-kopie: Die Kopie enthält Passwort-Hashes und Tokens: nie ins Repo, nie in Syncthing, nach dem Umschalten mit «sudo liber-uebernahme --aufraeumen» löschen."
    '';
  };
in {
  users.users.liber = {
    isSystemUser = true;
    group = "liber";
  };
  users.groups.liber = {};

  systemd.services.liber = {
    description = "Liber: Lese-Server vor Audiobookshelf";
    wantedBy = ["multi-user.target"];
    after = ["network.target" "audiobookshelf.service" "shelfmark.service"];
    wants = ["shelfmark.service"];
    environment =
      umgebung
      // {
        # API-Schlüssel des ABS-Kontos «liber-dienst» (Typ User, nur lesen) für den
        # ID-Abgleich. systemd liest ~/.liber-abs-token als root und legt ihn 0400
        # nur für diesen Dienst unter $CREDENTIALS_DIRECTORY ab; nicht im Repo.
        ABS_ADMIN_TOKEN_FILE = "/run/credentials/liber.service/abs-token";
      };
    serviceConfig = {
      # Einmaliger Umzug aus der Dogear-Zeit: alte Daten (Anfragen-DB,
      # Cover-Schlüssel) nach /var/lib/liber kopieren, solange dort noch
      # nichts liegt. Der Server benennt dogear.db danach selbst in liber.db
      # um. /var/lib/dogear bleibt als Sicherung liegen ("+" = als root).
      ExecStartPre = "+${pkgs.writeShellScript "liber-umzug" ''
        alt=/var/lib/dogear neu=/var/lib/liber
        if [ -d "$alt" ] && [ ! -e "$neu/liber.db" ] && [ ! -e "$neu/dogear.db" ]; then
          cp -a "$alt/." "$neu/"
          chown -R liber:liber "$neu"
        fi
      ''}";
      ExecStart = lib.getExe paket;
      LoadCredential = ["abs-token:/home/meo/.liber-abs-token"];
      User = "liber";
      Group = "liber";
      # Bücher gehören der Gruppe "medien" (siehe medien-anfragen.nix).
      SupplementaryGroups = ["medien"];
      CacheDirectory = "liber";
      StateDirectory = "liber";
      # DB und Cover-Schlüssel nur für den Dienst lesbar.
      StateDirectoryMode = "0700";
      Restart = "on-failure";
      RestartSec = 5;
      # Einsperren: nur lesen in /srv/medien, schreiben nur in Cache/State.
      # Mit eigenen Konten (eigen = true) schreibt Liber in die beiden
      # Medienwurzeln (Hochladen, Löschen), sonst nichts in /srv/medien.
      ProtectSystem = "strict";
      ReadOnlyPaths = lib.optionals (!eigen) [medien];
      # «-»: fehlt eine Wurzel, startet der Dienst trotzdem (systemd überspringt sie).
      ReadWritePaths = lib.optionals eigen ["-${medien}/buecher" "-${medien}/hoerbuecher"];
      ProtectHome = true;
      PrivateTmp = true;
      PrivateDevices = true;
      NoNewPrivileges = true;
      ProtectKernelTunables = true;
      ProtectKernelModules = true;
      ProtectControlGroups = true;
      RestrictAddressFamilies = ["AF_INET" "AF_INET6" "AF_UNIX"];
      # Kein MemoryDenyWriteExecute: der JIT der JVM braucht W+X-Speicher.
    };
  };

  # Nach dem Umschalten (eigen = true) startet ABS nicht mehr von selbst; die
  # Daten bleiben für den Rückfall liegen (Abschalten erst nach 14 Tagen).
  systemd.services.audiobookshelf.wantedBy = lib.mkIf eigen (lib.mkForce []);

  # Werkzeuge der Übernahme (nur für root sinnvoll, siehe oben).
  environment.systemPackages = [liber-uebernahme liber-uebernahme-kopie];

  # Tägliche Sicherung (Entscheid 17) als Benutzer liber: als root entstünden
  # root-eigene -wal/-shm neben der Live-DB. Liest liber.db über eine
  # Lese-Verbindung (VACUUM INTO), behält 14 Stände unter /var/backup/liber.
  systemd.services.liber-sicherung = {
    description = "Liber: Sicherung von liber.db und Cover";
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${lib.getExe sicherung} ${stateDir} ${sicherungDir}";
      User = "liber";
      Group = "liber";
      UMask = "0077";
      ProtectSystem = "strict";
      # State schreibbar, weil die Lese-Verbindung -shm anlegen darf.
      ReadWritePaths = [stateDir sicherungDir];
      ProtectHome = true;
      PrivateTmp = true;
      PrivateDevices = true;
      NoNewPrivileges = true;
      Nice = 10;
      IOSchedulingClass = "idle";
    };
  };
  systemd.timers.liber-sicherung = {
    wantedBy = ["timers.target"];
    timerConfig = {
      OnCalendar = "*-*-* 04:15:00";
      Persistent = true;
    };
  };
  # Ziel muss vor dem Start da sein (ReadWritePaths) und 0700 sein (sonst
  # bricht liber-sicherung ab).
  systemd.tmpfiles.rules = ["d ${sicherungDir} 0700 liber liber -"];

  # Liber übers Tailnet (Handy-App): https://<host>.tailec8a46.ts.net:8924
  systemd.services.liber-tailnet = {
    description = "Liber: HTTPS über tailscale serve";
    wantedBy = ["multi-user.target"];
    after = ["tailscaled.service" "liber.service"];
    wants = ["tailscaled.service"];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };
    script = ''
      ${config.services.tailscale.package}/bin/tailscale serve --bg --https=8924 http://127.0.0.1:${toString port}
    '';
  };
}
