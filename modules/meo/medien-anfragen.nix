{
  config,
  lib,
  pkgs,
  ...
}: let
  # Anfrage-Kette für Jellyfin (2026-12-23, Probelauf auf meo, siehe jellyfin.nix).
  #
  #   Seerr (Wunschliste, Trending, "anfordern")
  #     -> Sonarr (Serien) / Radarr (Filme), Suche über Prowlarr
  #     -> Decypharr (gibt sich als qBittorrent aus, schickt an TorBox)
  #     -> Symlinks unter ${medien}/{filme,serien} -> Jellyfin-Bibliothek
  #
  # Alle Weboberflächen hören auf meo; nur Seerr geht zusätzlich ins Tailnet,
  # damit das Handy Wünsche schicken kann. Der Rest bleibt auf localhost:
  #   Seerr 5055 (Tailnet 8921), Audiobookshelf 13378 (Tailnet 8922), Shelfmark 8084 (Tailnet 8923), SABnzbd 8085,
  #   Sonarr 8989, Radarr 7878, Prowlarr 9696, Liber 8095 (Tailnet 8924, liber.nix).
  medien = "/srv/medien";
  decypharrMount = "/srv/decypharr";
  # Fest, weil der Decypharr-Container die Zahl als PGID braucht
  # (976 = was NixOS beim ersten Anlegen vergeben hat).
  medienGid = 976;
  sabPort = 8085;
  # Schlüssel und Zugangsdaten zur Laufzeit, ausserhalb des Nix-Stores (Repo ist öffentlich).
  geheim = "/var/lib/medien-geheimnisse";

  nurLokal = {
    enable = true;
    settings = {
      server.bindaddress = "127.0.0.1";
      auth.method = "External";
    };
  };
in {
  services.seerr.enable = true;
  # Sonarr, Radarr, Prowlarr: gleiche Grundeinstellung, darum eine Funktion.
  # Nur auf 127.0.0.1 -> nur meo selbst kommt dran, also ohne eigenes Login
  # ("External" = Anmeldung übernimmt jemand anders; hier: niemand nötig).
  # Landet als Umgebungsvariablen (SONARR__AUTH__METHOD …) im Dienst.
  services.sonarr = nurLokal;
  services.radarr = nurLokal;
  services.prowlarr = nurLokal;

  # Bücher + Hörbücher: Audiobookshelf (eigene Apps, Fortschritt pro Gerät
  # synchron, liest auch EPUB). Jellyfin kann das nur schlecht. Kein Readarr:
  # Projekt seit 2025 eingestellt, Metadaten-Server tot. Dateien kommen über
  # Shelfmark (unten) nach ${medien}/{buecher,hoerbuecher}.
  services.audiobookshelf = {
    enable = true;
    host = "127.0.0.1";
    port = 13378;
    group = "medien";
  };
  # Die ABS-Datenbank enthält Passwort-Hashes und Anmelde-Token, die nie
  # ablaufen: Datenordner nur für den Dienst lesbar, neue Dateien privat.
  systemd.services.audiobookshelf.serviceConfig = {
    StateDirectoryMode = lib.mkForce "0700";
    UMask = lib.mkForce "0077";
  };

  # Shelfmark: Suchen + Herunterladen von Büchern und Hörbüchern (Port 8084).
  # Legt fertige Dateien direkt in die Ordner, die Audiobookshelf und Jellyfin lesen.
  services.shelfmark = {
    enable = true;
    environment = {
      INGEST_DIR = "${medien}/buecher";
      DESTINATION_AUDIOBOOK = "${medien}/hoerbuecher";
      BOOK_LANGUAGE = "de,en";
      # Ein Ordner pro Buch (Autor/Titel). Ohne das landen alle Dateien lose im
      # Zielordner und mehrere Hörbücher vermischen sich. {PartNumber} nummeriert
      # Mehrdatei-Downloads in Pfadreihenfolge durch (CD 1, CD 2, …).
      FILE_ORGANIZATION = "organize";
      TEMPLATE_ORGANIZE = "{Author}/{Title}/{Title}";
      FILE_ORGANIZATION_AUDIOBOOK = "organize";
      TEMPLATE_AUDIOBOOK_ORGANIZE = "{Author}/{Title}/{PartNumber - }{Title}";
      # Quelle: die eigenen Prowlarr-Indexer; Download über SABnzbd (unten).
      # PROWLARR_API_KEY und SABNZBD_API_KEY kommen aus ${geheim}/shelfmark.env.
      PROWLARR_ENABLED = "true";
      PROWLARR_URL = "http://127.0.0.1:9696";
      PROWLARR_USENET_CLIENT = "sabnzbd";
      # Treasure Maps führt Hörbücher oft unter «Audio/Other» statt «Audio/Audiobook».
      # Ohne Treffer in der Buchkategorie sucht Shelfmark darum von selbst ohne Kategorie.
      PROWLARR_AUTO_EXPAND = "true";
      SABNZBD_URL = "http://127.0.0.1:${toString sabPort}";
    };
  };

  # SABnzbd: echter Usenet-Downloader nur für Bücher/Hörbücher. Decypharr taugt
  # dafür nicht (kennt nur die Kategorien sonarr/radarr und prüft auf Videodateien).
  # Platzhalter @…@ ersetzt das Modul beim Start durch den Inhalt der Dateien.
  services.sabnzbd = {
    enable = true;
    group = "medien";
    # Bei stateVersion < 26.05 zeigt configFile standardmässig auf die alte ini.
    # Dann ignoriert das Modul `settings` und `secretValues` stillschweigend.
    configFile = null;
    settings = {
      misc = {
        host = "127.0.0.1";
        port = sabPort;
        complete_dir = "${medien}/downloads/buecher";
        permissions = "775";
        api_key = "@sab_api@";
        nzb_key = "@sab_nzb@";
      };
      servers.eweka = {
        name = "news.eweka.nl";
        displayname = "Eweka";
        host = "news.eweka.nl";
        port = 563;
        ssl = true;
        # Eweka erlaubt 50; Decypharr nutzt bis 15, hier bleibt Luft.
        connections = 10;
        username = "@eweka_user@";
        password = "@eweka_pass@";
      };
    };
    secretValues = {
      "@sab_api@" = "${geheim}/sab-api";
      "@sab_nzb@" = "${geheim}/sab-nzb";
      "@eweka_user@" = "${geheim}/eweka-user";
      "@eweka_pass@" = "${geheim}/eweka-pass";
    };
  };

  # Sammelt die Geheimnisse ein, statt sie von Hand einzutragen:
  # SABnzbd-Schlüssel werden einmal gewürfelt, die Eweka-Daten stehen schon in
  # Decypharrs config.json, der Prowlarr-Schlüssel in dessen config.xml.
  systemd.services.medien-geheimnisse = {
    description = "Schlüssel für SABnzbd und Shelfmark bereitstellen";
    wantedBy = ["multi-user.target"];
    requiredBy = ["sabnzbd.service" "shelfmark.service"];
    before = ["sabnzbd.service" "shelfmark.service"];
    after = ["prowlarr.service"];
    path = [pkgs.jq pkgs.coreutils pkgs.gnused];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };
    script = ''
      set -euo pipefail
      umask 077
      mkdir -p ${geheim}
      chmod 0711 ${geheim}
      cd ${geheim}
      for f in sab-api sab-nzb; do
        [ -s "$f" ] || od -An -N16 -tx1 /dev/urandom | tr -d ' \n' > "$f"
      done
      jq -j '.usenet.providers[0].username' /var/lib/decypharr/config.json > eweka-user
      jq -j '.usenet.providers[0].password' /var/lib/decypharr/config.json > eweka-pass
      chown sabnzbd sab-api sab-nzb eweka-user eweka-pass
      prowlarr=$(sed -n 's:.*<ApiKey>\(.*\)</ApiKey>.*:\1:p' /var/lib/prowlarr/config.xml)
      printf 'PROWLARR_API_KEY=%s\nSABNZBD_API_KEY=%s\n' "$prowlarr" "$(cat sab-api)" > shelfmark.env
    '';
  };
  # Das nixpkgs-Modul sperrt den Dienst ein (ProtectSystem=strict, UMask 0077):
  # Zielordner freigeben, Gruppe "medien" mitgeben und Dateien gruppenlesbar anlegen.
  systemd.services.shelfmark.serviceConfig = {
    SupplementaryGroups = ["medien"];
    # downloads/buecher: fertige SABnzbd-Downloads von dort wegverschieben.
    ReadWritePaths = ["${medien}/buecher" "${medien}/hoerbuecher" "${medien}/downloads/buecher"];
    EnvironmentFile = "${geheim}/shelfmark.env";
    UMask = lib.mkForce "0002";
    # Eigener User-Namespace würde die Gruppe "medien" auf "nobody" abbilden.
    PrivateUsers = lib.mkForce false;
  };

  # Gemeinsame Gruppe: Sonarr/Radarr legen Ordner an, Jellyfin liest sie.
  users.groups.medien.gid = medienGid;
  users.users.sonarr.extraGroups = ["medien"];
  users.users.radarr.extraGroups = ["medien"];
  users.users.jellyfin.extraGroups = ["medien"];

  # 2775: Gruppe "medien" erbt sich auf alles darunter (setgid).
  systemd.tmpfiles.rules = [
    "d ${medien} 2775 root medien - -"
    "d ${medien}/filme 2775 root medien - -"
    "d ${medien}/serien 2775 root medien - -"
    "d ${medien}/downloads 2775 root medien - -"
    # Pro Kategorie ein Unterordner; fehlt er, melden Sonarr/Radarr "cannot see this directory".
    "d ${medien}/downloads/sonarr 2775 1000 medien - -"
    "d ${medien}/downloads/radarr 2775 1000 medien - -"
    "d ${medien}/downloads/buecher 2775 sabnzbd medien - -"
    "d ${medien}/buecher 2775 root medien - -"
    "d ${medien}/hoerbuecher 2775 root medien - -"
    # rclone im Container (UID 1000) muss hier einhängen dürfen.
    "d ${decypharrMount} 0755 1000 ${toString medienGid} - -"
    # Gehört dem Container-Benutzer (UID 1000), sonst kann Decypharr seine
    # config.json nicht speichern ("chmod /app/config.json: permission denied").
    "d /var/lib/decypharr 0700 1000 ${toString medienGid} - -"
  ];

  # Decypharr (nicht in nixpkgs, darum Container). Gibt sich für Sonarr/Radarr
  # als qBittorrent aus (localhost:8282, Benutzer = Arr-URL, Passwort = Arr-API-Key),
  # schickt Wünsche an TorBox und hängt TorBox selbst unter ${decypharrMount} ein.
  # Die fertigen "Downloads" sind Symlinks in ${medien}/downloads, die dorthin zeigen.
  # Darum gleiche Pfade innen wie aussen, sonst zeigen die Symlinks ins Leere.
  # TorBox-API-Key und Mount-Art (rclone, Pfad ${decypharrMount}) im Web-Assistenten
  # auf http://localhost:8282 eintragen; landet in /var/lib/decypharr/config.json.
  # Podman ist auf meo bewusst aus, Docker läuft schon.
  virtualisation.oci-containers.backend = "docker";
  virtualisation.oci-containers.containers.decypharr = {
    image = "cy01/blackhole:v2.7.2";
    # Host-Netz statt Portweiterleitung: Decypharr muss Sonarr/Radarr auf
    # 127.0.0.1 erreichen (im Bridge-Netz wäre das der Container selbst).
    # 8282 bleibt trotzdem nur lokal: die Firewall öffnet ihn nirgends.
    environment = {
      # Läuft als UID 1000 (= meo auf dem Host), Gruppe "medien", damit
      # Sonarr/Radarr die Symlinks verschieben und Jellyfin sie lesen kann.
      PUID = "1000";
      PGID = toString medienGid;
      # 002: Download-Ordner gruppenschreibbar, sonst dürfen Sonarr/Radarr die
      # Symlinks nicht herausverschieben ("Permission denied" beim Import).
      UMASK = "002";
      # "Hearsay": P2P-Netz, in dem Decypharr veröffentlicht, welche Torrents
      # im eigenen TorBox-Konto liegen. Standard an. Aus: verrät den Bestand an
      # Fremde, und die TorBox-AGB verbieten Teilen.
      HEARSAY__PUBLISH = "false";
      HEARSAY__PARTICIPATE = "false";
    };
    volumes = [
      "/var/lib/decypharr:/app"
      # rshared: der FUSE-Mount im Container wird auch auf dem Host sichtbar.
      "${decypharrMount}:${decypharrMount}:rshared"
      "${medien}:${medien}"
    ];
    extraOptions = [
      "--network=host"
      "--device=/dev/fuse"
      "--cap-add=SYS_ADMIN"
      "--security-opt=apparmor=unconfined"
    ];
  };

  # Stirbt der Container, bleibt sein FUSE-Mount tot hängen ("transport endpoint
  # is not connected"); Docker scheitert dann mit "mkdir /srv/decypharr: file
  # exists". Darum vor dem Start und nach dem Stopp still aushängen.
  systemd.services.docker-decypharr = let
    aushaengen = "/run/wrappers/bin/fusermount3 -uz ${decypharrMount} || true";
  in {
    preStart = aushaengen;
    postStop = aushaengen;
  };

  # Jellyfin erst starten, wenn der TorBox-Mount von Decypharr da sein kann.
  systemd.services.jellyfin = {
    wants = ["docker-decypharr.service"];
    after = ["docker-decypharr.service"];
  };

  # Audiobookshelf übers Tailnet (Handy-App): https://<host>.tailec8a46.ts.net:8922
  systemd.services.audiobookshelf-tailscale-serve = {
    description = "Audiobookshelf: HTTPS über tailscale serve";
    wantedBy = ["multi-user.target"];
    after = ["tailscaled.service" "audiobookshelf.service"];
    wants = ["tailscaled.service"];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };
    script = ''
      ${config.services.tailscale.package}/bin/tailscale serve --bg --https=8922 http://127.0.0.1:${toString config.services.audiobookshelf.port}
    '';
  };

  # Shelfmark übers Tailnet: https://<host>.tailec8a46.ts.net:8923
  systemd.services.shelfmark-tailscale-serve = {
    description = "Shelfmark: HTTPS über tailscale serve";
    wantedBy = ["multi-user.target"];
    after = ["tailscaled.service" "shelfmark.service"];
    wants = ["tailscaled.service"];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };
    script = ''
      ${config.services.tailscale.package}/bin/tailscale serve --bg --https=8923 http://127.0.0.1:${config.services.shelfmark.environment.FLASK_PORT}
    '';
  };

  # Seerr übers Tailnet: https://<host>.tailec8a46.ts.net:8921
  # NICHT 5055: tailscale serve belegt den Port auf der Tailnet-Adresse selbst,
  # Seerr hört auf allen Adressen -> EADDRINUSE (passiert am 23.12.).
  systemd.services.seerr-tailscale-serve = {
    description = "Seerr: HTTPS über tailscale serve";
    wantedBy = ["multi-user.target"];
    after = ["tailscaled.service" "seerr.service"];
    wants = ["tailscaled.service"];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };
    script = ''
      ${config.services.tailscale.package}/bin/tailscale serve --https=5055 off || true
      ${config.services.tailscale.package}/bin/tailscale serve --bg --https=8921 http://127.0.0.1:${toString config.services.seerr.port}
    '';
  };
}
