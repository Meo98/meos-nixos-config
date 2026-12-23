{
  config,
  pkgs,
  ...
}: let
  # Jellyfin + TorBox-Mount (2026-12-23, Probelauf auf meo).
  #
  # Host-lokal wie matrix.nix: Server-Rolle, zieht später auf meo-server um
  # (Import in hosts/<server>/default.nix verschieben, sonst nichts).
  #
  # Kette: TorBox-WebDAV --rclone mount--> /srv/torbox (nur lesen) --> Jellyfin.
  # Gesehen-Status und Fortschritt liegen in Jellyfin selbst (/var/lib/jellyfin),
  # darum sind alle Geräte automatisch synchron.

  # rclone.conf mit dem TorBox-Zugang liegt NICHT im (öffentlichen) Repo.
  # Anlegen: siehe "Einrichten" unten. Fehlt die Datei, startet der Mount
  # einfach nicht (ConditionPathExists), Jellyfin läuft trotzdem.
  geheim = "/var/lib/torbox-geheim";
  mountPunkt = "/srv/torbox";

  # Einrichten (einmalig, API-Key von https://torbox.app/settings):
  #   sudo install -d -m 0700 ${geheim}
  #   sudo rclone config create torbox webdav \
  #     url=https://webdav.torbox.app vendor=other user=torbox pass=DEIN_API_KEY \
  #     --config ${geheim}/rclone.conf
  #   sudo systemctl start torbox-mount
  # `config create` verschleiert das Passwort selbst (rclone obscure).
in {
  services.jellyfin.enable = true;

  # rclone auch im PATH, für `sudo rclone config …` und zum Nachschauen.
  environment.systemPackages = [pkgs.rclone];

  systemd.services.torbox-mount = {
    description = "TorBox-WebDAV nach ${mountPunkt} einhängen (rclone)";
    wantedBy = ["multi-user.target"];
    wants = ["network-online.target"];
    after = ["network-online.target"];
    before = ["jellyfin.service"];
    unitConfig.ConditionPathExists = "${geheim}/rclone.conf";
    # rclone ruft fusermount3 auf; auf NixOS liegt das setuid-Wrapper hier.
    path = ["/run/wrappers"];
    serviceConfig = {
      # rclone meldet systemd selbst, wenn der Mount steht.
      Type = "notify";
      ExecStartPre = "${pkgs.coreutils}/bin/mkdir -p ${mountPunkt}";
      ExecStart = builtins.concatStringsSep " " [
        "${pkgs.rclone}/bin/rclone mount torbox: ${mountPunkt}"
        "--config ${geheim}/rclone.conf"
        # TorBox-WebDAV ist ohnehin nur lesbar; schützt vor Löschen aus Jellyfin.
        "--read-only"
        # Dienst läuft als root, Jellyfin (eigener User) muss mitlesen dürfen.
        "--allow-other --umask 022"
        # TorBox aktualisiert die Liste alle 15 min; öfter fragen bringt nichts
        # und frisst API-Anfragen.
        "--dir-cache-time 15m --poll-interval 0"
        # Gelesene Teile lokal puffern: Spulen und erneutes Abspielen gehen schneller.
        "--vfs-cache-mode full --vfs-cache-max-size 20G --vfs-cache-max-age 24h"
        "--cache-dir /var/cache/torbox-rclone"
        "--vfs-read-chunk-size 32M"
      ];
      ExecStop = "/run/wrappers/bin/fusermount3 -uz ${mountPunkt}";
      Restart = "on-failure";
      RestartSec = 30;
    };
  };

  # Jellyfin soll den Mount sehen, aber nicht ohne ihn ausfallen.
  systemd.services.jellyfin = {
    wants = ["torbox-mount.service"];
    after = ["torbox-mount.service"];
  };

  # Nur im Tailnet: https://<host>.tailec8a46.ts.net:8920 -> Jellyfin (8096).
  # 443 gehört schon Matrix. Abbauen mit `tailscale serve --https=8920 off`.
  systemd.services.jellyfin-tailscale-serve = {
    description = "Jellyfin: HTTPS über tailscale serve";
    wantedBy = ["multi-user.target"];
    after = ["tailscaled.service" "jellyfin.service"];
    wants = ["tailscaled.service"];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };
    script = ''
      ${config.services.tailscale.package}/bin/tailscale serve --bg --https=8920 http://127.0.0.1:8096
    '';
  };
}
