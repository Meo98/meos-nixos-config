{pkgs}:
# ADDED 2026-11-28: Gegenstueck zu artcraft-update fuer die uebrigen per
# Overlay gepinnten Programme (Orca Slicer, Bambu Studio, JLCONE). Haelt modules/meo/app-versions.json auf dem neuesten stabilen
# Upstream-Release; die Overlays lesen version/url/hash von dort.
#
# Quelltypen (Feld "source" pro Eintrag):
#   github   - releases/latest ueber die API (liefert keine Pre-releases),
#              Asset per Regex "asset", Hash aus dem Asset-Feld "digest".
#   electron - electron-builder-Feed (latest-linux.yml), Datei per Regex
#              "asset", Hash = sha512 aus dem Feed (kein Download noetig).
#
# Nur wenn Version, URL UND Hash sauber da sind, wird der Eintrag ersetzt;
# sonst bleibt die alte Version (Warnung, kein Abbruch). Nie Downgrades.
# Ob die neue Version baut, prueft danach `fu` bzw. update-prewarm.
#
# Programme, die bewusst NICHT hier stehen: masterpdfeditor (nixpkgs ist
# aktuell; Download-Seite nennt keine Dateinamen mehr), realvnc (8.x verlangt Bezahlplan),
# niri-pip/micropython (eigene Git-Staende), alles aus nixpkgs (kommt mit der
# flake.lock).
#
# GitHub-API ohne Token: 60 Anfragen/h, hier 2 pro Lauf. Ist GITHUB_TOKEN
# gesetzt, wird es mitgeschickt.
#
# Aufruf: app-update [REPO]   (Default ~/nixos-config)
pkgs.writeShellApplication {
  name = "app-update";
  runtimeInputs = with pkgs; [curl jq coreutils gnugrep gnused nix];
  text = ''
    repo="''${1:-$HOME/nixos-config}"
    json="$repo/modules/meo/app-versions.json"
    [ -f "$json" ] || { echo "✗ $json fehlt" >&2; exit 1; }

    tmp="$(mktemp)"
    trap 'rm -f "$tmp" "$tmp.new"' EXIT
    cp "$json" "$tmp"
    changed=0

    auth=()
    [ -n "''${GITHUB_TOKEN:-}" ] && auth=(-H "Authorization: Bearer $GITHUB_TOKEN")

    field() { jq -r --arg a "$1" --arg f "$2" '.[$a][$f] // empty' "$json"; }

    for app in $(jq -r 'keys[]' "$json"); do
      src="$(field "$app" source)"
      cur="$(field "$app" version)"
      re="$(field "$app" asset)"
      ver="" url="" hash=""

      case "$src" in
        github)
          rel="$(curl -fsSL "''${auth[@]}" \
            "https://api.github.com/repos/$(field "$app" repo)/releases/latest" || true)"
          ver="$(jq -r '.tag_name // empty' <<<"$rel" 2>/dev/null || true)"
          ver="''${ver#v}"
          asset="$(jq -c --arg re "$re" \
            '[.assets[]? | select(.name | test($re))][0] // empty' <<<"$rel" 2>/dev/null || true)"
          url="$(jq -r '.browser_download_url // empty' <<<"$asset" 2>/dev/null || true)"
          hex="$(jq -r '.digest // empty' <<<"$asset" 2>/dev/null || true)"
          hex="''${hex#sha256:}"
          [[ "$hex" =~ ^[0-9a-f]{64}$ ]] \
            && hash="$(nix hash convert --hash-algo sha256 --to sri "$hex" 2>/dev/null || true)"
          ;;
        electron)
          feed="$(field "$app" feed)"
          yml="$(curl -fsSL -A "Mozilla/5.0" "$feed" || true)"
          ver="$(sed -nE 's/^version:[[:space:]]*([^[:space:]]+).*/\1/p' <<<"$yml" | head -n1)"
          # Datei-Zeile "- url: X" + folgende Zeile "sha512: Y"
          file="$(grep -oE 'url:[[:space:]]*[^[:space:]]+' <<<"$yml" \
            | sed -E 's/^url:[[:space:]]*//' | grep -E "$re" | head -n1 || true)"
          if [ -n "$file" ]; then
            url="''${feed%/*}/$file"
            b64="$(grep -A1 -F "url: $file" <<<"$yml" \
              | sed -nE 's/^[[:space:]]*sha512:[[:space:]]*([A-Za-z0-9+/=]+).*/\1/p' | head -n1)"
            [ -n "$b64" ] && hash="sha512-$b64"
          fi
          ;;
        *)
          echo "⚠ $app: unbekannte source '$src', uebersprungen" >&2
          continue ;;
      esac

      if [ -z "$ver" ]; then
        echo "⚠ $app: neueste Version nicht abfragbar (Netz/Upstream?), bleibt auf $cur" >&2
        continue
      fi
      case "$ver" in *-*)
        echo "⚠ $app $ver: Vorabversion, bleibt auf $cur" >&2
        continue ;;
      esac
      [ "$ver" = "$cur" ] && { echo "  $app $cur (aktuell)"; continue; }
      # Kein Downgrade, falls Upstream "latest" einmal zurueckschiebt
      if [ "$(printf '%s\n%s\n' "$cur" "$ver" | sort -V | tail -n1)" != "$ver" ]; then
        echo "⚠ $app: Upstream meldet $ver < $cur, bleibt auf $cur" >&2
        continue
      fi
      if [ -z "$url" ] || [ -z "$hash" ]; then
        echo "⚠ $app $ver: Datei oder Hash fehlt, bleibt auf $cur" >&2
        continue
      fi

      jq --arg a "$app" --arg v "$ver" --arg u "$url" --arg h "$hash" \
        '.[$a] += {version: $v, url: $u, hash: $h}' "$tmp" >"$tmp.new" && mv "$tmp.new" "$tmp"
      echo "↑ $app $cur → $ver"
      changed=$((changed + 1))
    done

    if [ "$changed" -gt 0 ]; then
      cp "$tmp" "$json"
      echo "→ $changed Programm(e) aktualisiert."
    else
      echo "→ Programme: alles aktuell."
    fi
  '';
}
