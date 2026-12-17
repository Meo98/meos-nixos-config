{ pkgs, lib, ... }:
# Handy-Apps als eigene Fenster auf dem Desktop (scrcpy, kabellos über adb).
#
# Die App läuft weiter auf dem Handy; scrcpy legt dort ein virtuelles zweites
# Display an und zeigt es hier als Fenster. Auf dem Rechner braucht es darum
# kein eigenes Telegram/Signal/WhatsApp.
#
# Einmalig am Handy: Entwickleroptionen → Wireless Debugging einschalten und
# den Rechner dauerhaft erlauben (per USB-Debugging oder Kopplungscode).
#
# Der Port von Wireless Debugging wechselt, sobald es am Handy neu angeht.
# `handy-app` sucht ihn darum selbst:
#   1. ist schon ein Gerät verbunden (USB oder WLAN), nimmt es das;
#   2. sonst fragt es im lokalen Netz per mDNS (avahi) nach dem Port;
#   3. sonst probiert es den zuletzt benutzten Port (unterwegs über Tailscale).
# Verbunden wird immer über den Tailscale-Namen, damit dieselbe Adresse im
# Heimnetz und unterwegs gilt.
#
# Neue App: unten in `apps` eine Zeile ergänzen. Paketnamen zeigt
# `scrcpy --list-apps`.
let
  handy = "meos-oneplus"; # Tailscale-Name des Handys

  apps = {
    telegram = { name = "Telegram"; paket = "org.telegram.messenger"; };
    signal = { name = "Signal"; paket = "org.thoughtcrime.securesms"; };
    threema = { name = "Threema"; paket = "ch.threema.app"; };
    whatsapp = { name = "WhatsApp"; paket = "com.whatsapp"; };
  };

  handy-app = pkgs.writeShellApplication {
    name = "handy-app";
    runtimeInputs = with pkgs; [ android-tools scrcpy avahi libnotify gawk coreutils ];
    text = ''
      if [ $# -lt 1 ]; then
        echo "Aufruf: handy-app <paketname> [fenstertitel]" >&2
        exit 2
      fi
      PAKET="$1"
      TITEL="''${2:-$1}"
      HANDY="''${HANDY_HOST:-${handy}}"
      MERKER="''${XDG_CACHE_HOME:-$HOME/.cache}/handy-app/port"

      melde() {
        echo "handy-app: $1" >&2
        notify-send -a handy-app "Handy" "$1" 2>/dev/null || true
      }

      # Erstes Gerät, das adb als benutzbar ("device") führt.
      verbunden() {
        adb devices | awk 'NR > 1 && $2 == "device" { print $1; exit }'
      }

      # Port von Wireless Debugging im lokalen Netz erfragen.
      port_per_mdns() {
        timeout 5 avahi-browse -rpt _adb-tls-connect._tcp 2>/dev/null \
          | awk -F';' '$1 == "=" && $3 == "IPv4" { print $9; exit }' || true
      }

      versuche() {
        local port="$1"
        [ -n "$port" ] || return 1
        adb connect "$HANDY:$port" >/dev/null 2>&1 || true
        for _ in 1 2 3 4 5 6; do
          if adb devices | awk -v s="$HANDY:$port" '$1 == s && $2 == "device" { ok = 1 } END { exit !ok }'; then
            mkdir -p "$(dirname "$MERKER")"
            echo "$port" > "$MERKER"
            return 0
          fi
          sleep 0.5
        done
        adb disconnect "$HANDY:$port" >/dev/null 2>&1 || true
        return 1
      }

      GERAET="$(verbunden)"
      if [ -z "$GERAET" ]; then
        if versuche "$(port_per_mdns)" || { [ -f "$MERKER" ] && versuche "$(cat "$MERKER")"; }; then
          GERAET="$(verbunden)"
        fi
      fi

      if [ -z "$GERAET" ]; then
        melde "Nicht erreichbar. Am Handy Wireless Debugging einschalten (oder USB anstecken)."
        exit 1
      fi

      # --no-audio: der Ton bleibt am Handy, sonst spielt ihn jedes Fenster doppelt.
      exec scrcpy --serial "$GERAET" --new-display \
        --start-app="$PAKET" --window-title="$TITEL" --no-audio
    '';
  };
in {
  home.packages = [ handy-app ];

  # Pro App ein Eintrag im Launcher: "Telegram (Handy)" usw.
  xdg.desktopEntries = lib.mapAttrs' (kurz: app:
    lib.nameValuePair "handy-${kurz}" {
      name = "${app.name} (Handy)";
      comment = "${app.name} vom Handy als Fenster öffnen";
      icon = "phone";
      exec = ''handy-app ${app.paket} "${app.name} (Handy)"'';
      terminal = false;
      type = "Application";
      categories = [ "Network" "InstantMessaging" ];
    })
  apps;
}
