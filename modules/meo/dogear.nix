{
  config,
  lib,
  pkgs,
  inputs,
  ...
}: let
  # Dogear (2026-12-26, Probelauf nur auf meo): eigener Lese-Server vor
  # Audiobookshelf für die Handy-App. ABS bleibt Quelle der Wahrheit für
  # Bibliothek und Fortschritt; Dogear liest nur die Dateien in
  # /srv/medien und rendert Comic-Seiten (CBR/CBZ) in ihren Cache.
  # Code und Paket: ~/Dokumente/Private/buecherei (Flake-Input `dogear`).
  #
  #   Handy -> https://meo.tailec8a46.ts.net:8924 (tailscale serve)
  #         -> 127.0.0.1:8095 (dieser Dienst) -> ABS 127.0.0.1:13378
  #
  # Kein eigenes Geheimnis: das ABS-Token bringt jede Anfrage selbst mit.
  # callPackage mit den System-pkgs: unrar ist unfrei, allowUnfree gilt hier.
  paket = pkgs.callPackage "${inputs.dogear}/nix/server.nix" {};
  port = 8095;
  medien = "/srv/medien";
in {
  users.users.dogear = {
    isSystemUser = true;
    group = "dogear";
  };
  users.groups.dogear = {};

  systemd.services.dogear = {
    description = "Dogear: Lese-Server vor Audiobookshelf";
    wantedBy = ["multi-user.target"];
    after = ["network.target" "audiobookshelf.service" "shelfmark.service"];
    wants = ["shelfmark.service"];
    environment = {
      DOGEAR_PORT = toString port;
      ABS_URL = "http://127.0.0.1:${toString config.services.audiobookshelf.port}";
      # Suche und Anfragen (Teil 3) laufen über Shelfmark; Port aus dessen Modul.
      SHELFMARK_URL = "http://127.0.0.1:${config.services.shelfmark.environment.FLASK_PORT}";
      MEDIEN_DIR = medien;
      # = CacheDirectory unten (systemd legt /var/cache/dogear an).
      CACHE_DIR = "/var/cache/dogear";
      # = StateDirectory unten (systemd legt /var/lib/dogear an).
      STATE_DIR = "/var/lib/dogear";
      UNRAR = lib.getExe pkgs.unrar;
      # Ohne UTF-8-Locale kodiert die JVM Dateinamen als ASCII: Umlaute in
      # Pfaden (Argumente an unrar, Dateizugriff) würden zu "?".
      LANG = "C.UTF-8";
      LC_ALL = "C.UTF-8";
    };
    serviceConfig = {
      ExecStart = lib.getExe paket;
      User = "dogear";
      Group = "dogear";
      # Bücher gehören der Gruppe "medien" (siehe medien-anfragen.nix).
      SupplementaryGroups = ["medien"];
      CacheDirectory = "dogear";
      StateDirectory = "dogear";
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

  # Dogear übers Tailnet (Handy-App): https://<host>.tailec8a46.ts.net:8924
  systemd.services.dogear-tailnet = {
    description = "Dogear: HTTPS über tailscale serve";
    wantedBy = ["multi-user.target"];
    after = ["tailscaled.service" "dogear.service"];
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
