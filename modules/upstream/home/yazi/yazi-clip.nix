{ pkgs, ... }:

# yazi-clip: legt die in yazi kopierten Dateien zusätzlich ins System-Clipboard
# (Wayland), damit man sie ausserhalb von yazi einfügen kann.
#
# Eingebunden in default.nix (home.packages), aufgerufen aus keymap.nix:
#   { on = "y"; run = ["shell --orphan -- yazi-clip %s" "yank"]; }
#
# Zwei Fälle, weil wl-copy pro Aufruf nur EINEN Datentyp anbieten kann:
#   - genau ein Bild  -> Bilddaten als image/png. Lässt sich als Bild einfügen
#                        (Claude-Prompt, Browser, Chat, Bildprogramme).
#   - alles andere    -> Dateiliste als text/uri-list. Lässt sich als Datei
#                        einfügen (Dateimanager, Upload-Felder).
#
# Fotos werden nach PNG umgewandelt, weil viele Programme beim Einfügen nur
# image/png annehmen. -auto-orient dreht Handyfotos anhand der EXIF-Angabe
# richtig; Kompressionsstufe 1 hält die Umwandlung schnell.

pkgs.writeShellApplication {
  name = "yazi-clip";
  runtimeInputs = with pkgs; [ wl-clipboard imagemagick file coreutils ];
  text = ''
    [ "$#" -gt 0 ] || exit 0

    if [ "$#" -eq 1 ] && [ -f "$1" ]; then
      mime=$(file --brief --dereference --mime-type -- "$1")
      case "$mime" in
        image/png)
          wl-copy --type image/png < "$1"
          exit 0
          ;;
        image/*)
          # [0] = nur das erste Bild (bei GIF/HEIC mit mehreren Bildern).
          magick "$1[0]" -auto-orient -define png:compression-level=1 png:- \
            | wl-copy --type image/png
          exit 0
          ;;
      esac
    fi

    # Pfad -> file://-Adresse. Alles ausser unbedenklichen Zeichen wird als
    # %XX geschrieben. LC_ALL=C: byteweise arbeiten, damit Umlaute stimmen.
    uri() {
      local LC_ALL=C pfad zeichen aus="" i
      pfad=$(realpath --no-symlinks -- "$1")
      for ((i = 0; i < ''${#pfad}; i++)); do
        zeichen=''${pfad:i:1}
        case "$zeichen" in
          [a-zA-Z0-9/._~-]) aus+=$zeichen ;;
          *) aus+=$(printf '%%%02X' "'$zeichen") ;;
        esac
      done
      printf 'file://%s\r\n' "$aus"
    }

    for datei in "$@"; do
      uri "$datei"
    done | wl-copy --type text/uri-list
  '';
}
