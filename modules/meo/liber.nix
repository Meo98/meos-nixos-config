{
  config,
  lib,
  pkgs,
  inputs,
  ...
}: let
  # Liber (bis 0.6.0 «Dogear», umbenannt 2026-12-28; Probelauf nur auf meo):
  # eigener Lese-Server vor Audiobookshelf für die Handy-App. ABS bleibt Quelle
  # der Wahrheit für Bibliothek und Fortschritt; Liber liest nur die Dateien in
  # /srv/medien und rendert Comic-Seiten (CBR/CBZ) in ihren Cache.
  # Code und Paket: ~/Dokumente/Private/buecherei (Flake-Input `liber`).
  #
  #   Handy -> https://meo.tailec8a46.ts.net:8924 (tailscale serve)
  #         -> 127.0.0.1:8095 (dieser Dienst) -> ABS 127.0.0.1:13378
  #
  # Kein eigenes Geheimnis: das ABS-Token bringt jede Anfrage selbst mit.
  # callPackage mit den System-pkgs: unrar ist unfrei, allowUnfree gilt hier.
  paket = pkgs.callPackage "${inputs.liber}/nix/server.nix" {};
  port = 8095;
  medien = "/srv/medien";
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
    environment = {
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
      # = CacheDirectory unten (systemd legt /var/cache/liber an).
      CACHE_DIR = "/var/cache/liber";
      # = StateDirectory unten (systemd legt /var/lib/liber an).
      STATE_DIR = "/var/lib/liber";
      UNRAR = lib.getExe pkgs.unrar;
      # Ohne UTF-8-Locale kodiert die JVM Dateinamen als ASCII: Umlaute in
      # Pfaden (Argumente an unrar, Dateizugriff) würden zu "?".
      LANG = "C.UTF-8";
      LC_ALL = "C.UTF-8";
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
      ProtectSystem = "strict";
      ReadOnlyPaths = [medien];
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
