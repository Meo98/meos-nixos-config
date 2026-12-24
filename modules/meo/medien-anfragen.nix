{
  config,
  lib,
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
  #   Seerr 5055 (Tailnet 8921), Audiobookshelf 13378 (Tailnet 8922), Shelfmark 8084 (Tailnet 8923),
  #   Sonarr 8989, Radarr 7878, Prowlarr 9696.
  medien = "/srv/medien";
  decypharrMount = "/srv/decypharr";
  # Fest, weil der Decypharr-Container die Zahl als PGID braucht
  # (976 = was NixOS beim ersten Anlegen vergeben hat).
  medienGid = 976;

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

  # Shelfmark: Suchen + Herunterladen von Büchern und Hörbüchern (Port 8084).
  # Legt fertige Dateien direkt in die Ordner, die Audiobookshelf und Jellyfin lesen.
  services.shelfmark = {
    enable = true;
    environment = {
      INGEST_DIR = "${medien}/buecher";
      DESTINATION_AUDIOBOOK = "${medien}/hoerbuecher";
      BOOK_LANGUAGE = "de,en";
    };
  };
  # Das nixpkgs-Modul sperrt den Dienst ein (ProtectSystem=strict, UMask 0077):
  # Zielordner freigeben, Gruppe "medien" mitgeben und Dateien gruppenlesbar anlegen.
  systemd.services.shelfmark.serviceConfig = {
    SupplementaryGroups = ["medien"];
    ReadWritePaths = ["${medien}/buecher" "${medien}/hoerbuecher"];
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
