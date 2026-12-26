{pkgs, ...}: {
  # Netflix-artige Reihen auf der Jellyfin-Startseite (2026-12-26).
  #
  #   Seerr (Trends, beliebt pro Streamingdienst)
  #     -> scripts/medien-reihen.py füllt Jellyfin-Sammlungen
  #     -> Plugin «Collection Sections» zeigt sie als Reihen (über Home Screen Sections)
  #
  # Die Titel in den Reihen sind echte Filme/Serien oder Platzhalter von JellyBridge
  # (Bibliotheken Netflix, Disney+, … unter /var/lib/jellyfin/JellyBridge).
  # Welche Sammlung als Reihe erscheint, steht in den Plugin-Einstellungen in Jellyfin,
  # nicht hier.
  #
  # Läuft als root: liest den Seerr-Schlüssel aus dessen settings.json und den
  # Jellyfin-Schlüssel aus jellyfin.db. So steht kein Schlüssel im (öffentlichen) Repo.
  # Von Hand starten: sudo systemctl start medien-reihen; Ausgabe: journalctl -u medien-reihen
  systemd.services.medien-reihen = {
    description = "Jellyfin-Sammlungen für die Startseiten-Reihen aus Seerr füllen";
    after = ["jellyfin.service" "seerr.service"];
    wants = ["jellyfin.service" "seerr.service"];
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${pkgs.python3}/bin/python3 -I ${./scripts/medien-reihen.py}";
    };
  };

  # Täglich am frühen Morgen; Persistent holt einen verpassten Lauf nach dem Einschalten nach.
  systemd.timers.medien-reihen = {
    wantedBy = ["timers.target"];
    timerConfig = {
      OnCalendar = "*-*-* 05:30";
      Persistent = true;
      RandomizedDelaySec = "10min";
    };
  };
}
