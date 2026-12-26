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
  # Kette: TorBox --Decypharr (medien-anfragen.nix) hängt ein--> /srv/decypharr
  #   --Symlinks--> /srv/medien/{filme,serien} --> Jellyfin.
  # Gesehen-Status und Fortschritt liegen in Jellyfin selbst (/var/lib/jellyfin),
  # darum sind alle Geräte automatisch synchron.
  #
  # Früher hängte hier ein eigener rclone-Dienst TorBox direkt ein (bis 23.12.);
  # doppelt zu Decypharr, darum entfernt (git log).
in {
  services.jellyfin.enable = true;

  # rclone im PATH, zum Nachschauen (z. B. `rclone lsd`).
  environment.systemPackages = [pkgs.rclone];

  # Heimnetz (2026-12-26, für den TV-Stick im Wohnzimmer): 8096 (HTTP) und 7359/udp
  # (Server-Suche der Apps) nur auf wlo1 und nur aus 192.168.178.0/24. In fremden WLANs
  # bleibt alles zu. Achtung: Fritzboxen nutzen oft dasselbe Netz, dort wäre es auch offen
  # (Jellyfin verlangt trotzdem Login). Läuft vor der Schluss-Ablehnung von nixos-fw.
  networking.firewall.extraCommands = ''
    iptables -A nixos-fw -i wlo1 -s 192.168.178.0/24 -p tcp --dport 8096 -j nixos-fw-accept
    iptables -A nixos-fw -i wlo1 -s 192.168.178.0/24 -p udp --dport 7359 -j nixos-fw-accept
    # Seerr (5055) für Moonfin am TV: Anfragen direkt vom Fernseher aus.
    iptables -A nixos-fw -i wlo1 -s 192.168.178.0/24 -p tcp --dport 5055 -j nixos-fw-accept
  '';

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
