{pkgs, ...}: {
  # Sonarr und Radarr melden jeden Import an diesen Dienst (Connect -> Webhook
  # auf http://127.0.0.1:8097, in beiden Programmen von Hand bzw. per API
  # eingetragen). Er lässt Jellyfin die Bibliothek sofort einlesen und Seerr
  # abgleichen, damit ein angefragter Titel ohne Wartezeit als verfügbar erscheint.
  #
  # Läuft als root, weil er die Schlüssel zur Laufzeit aus Seerrs settings.json
  # und Jellyfins Datenbank liest (Repo ist öffentlich, darum nichts davon hier).
  # Hört nur auf 127.0.0.1 und führt nur diese zwei festen Aktionen aus.
  systemd.services.medien-import = {
    description = "Nach Importen von Sonarr/Radarr Jellyfin und Seerr aktualisieren";
    wantedBy = ["multi-user.target"];
    after = ["jellyfin.service" "seerr.service"];
    serviceConfig = {
      # -I: isolierter Modus, ignoriert PYTHON*-Variablen und Benutzerpfade.
      ExecStart = "${pkgs.python3}/bin/python3 -I ${./scripts/medien-import.py}";
      Restart = "on-failure";
      RestartSec = 10;
      # Netz nur zu sich selbst, kein Schreiben ausserhalb von /var.
      IPAddressDeny = "any";
      IPAddressAllow = "localhost";
      RestrictAddressFamilies = ["AF_INET" "AF_INET6" "AF_UNIX"];
      NoNewPrivileges = true;
      ProtectSystem = "full";
      ProtectHome = true;
      PrivateTmp = true;
      PrivateDevices = true;
      ProtectKernelModules = true;
      ProtectKernelTunables = true;
      ProtectControlGroups = true;
    };
  };
}
