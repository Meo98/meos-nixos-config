# RealVNC Viewer 7.13.1 — Overlay, ADDED 2026-10-12, auf 7.x zurueck 2026-10-19
#
# WARUM NOETIG: Die Technorama/SSC-VNC-Server sprechen RealVNCs proprietaere
#   Verschluesselung (RFB 5.0, RA2/RA2ne). libvncclient — also Remmina UND
#   TigerVNC — kann die NICHT (schwarzes Bild). Nur RealVNCs eigener Viewer.
#
# WARUM 7.x UND NICHT 8.x: Der "RealVNC Connect Viewer" 8.x (Flutter-App) laesst
#   auch Direktverbindungen (IP/Hostname) nur noch mit bezahltem Plan zu
#   ("Your trial has expired"). 7.x darf laut EULA ohne Konto direkt verbinden
#   ("Use RealVNC Viewer without signing in"). Ausserdem stuerzte 8.5.0 beim
#   "Sign in" ab (dlopen libproxy.so.1 fehlt, hart kodiertes /usr/bin/xdg-mime).
#
# WARUM OVERLAY statt nixpkgs-Paket: nixpkgs `realvnc-vnc-viewer` (7.15.1) baut
#   nicht mehr — RealVNC hat alle 7.x-Dateien vom Downloadserver geloescht
#   (downloads.realvnc.com -> HTTP 404). Das 7.13.1-RPM gibt es noch im
#   Internet Archive. Das Overlay nimmt das nixpkgs-Rezept (linux.nix) und
#   tauscht nur version + src.
#
# Handweg, falls der automatische Download (fetchurl, siehe unten) scheitert:
#     1) curl -L -o VNC-Viewer-7.13.1-Linux-x64.rpm \
#          'https://web.archive.org/web/20250817145326id_/https://downloads.realvnc.com/download/file/viewer.files/VNC-Viewer-7.13.1-Linux-x64.rpm'
#     2) nix-store --add-fixed sha256 VNC-Viewer-7.13.1-Linux-x64.rpm
#   sha256 (hex): 7212d81893f27b01def9bd2c1acece6ba27c138ef878b97bd04ae476727bfa32

final: prev:

let
  version = "7.13.1";
in
{
  # MODIFIED 2026-12-01: eigenstaendiger Bau statt `overrideAttrs` auf dem
  # nixpkgs-Paket. nixpkgs hat `realvnc-vnc-viewer` zu einer buildFHSEnv-Huelle
  # um 8.5.0 umgebaut. `overrideAttrs` aenderte dort nur noch Name und ein
  # unbenutztes `src`: das Paket hiess 7.13.1, startete aber 8.5.0 (Bezahlplan).
  # Dieser Bau haengt an nichts aus der nixpkgs-Definition mehr, ein `fu`
  # kann die Version also nicht mehr verschieben.
  realvnc-vnc-viewer = prev.stdenv.mkDerivation {
    pname = "realvnc-vnc-viewer";
    inherit version;

    # MODIFIED 2026-11-19: fetchurl statt requireFile. Die Datei wird beim
    # Bauen selbst aus dem Internet Archive geholt, damit meo-work auch auf
    # einem Rechner baut, der das RPM noch nie im Store hatte (z. B. auf meo).
    # Name und Hash sind gleich geblieben, der Store-Pfad also auch: wo die
    # Datei schon liegt, wird nichts neu geladen. Faellt das Archiv einmal
    # aus, hilft der Handweg aus dem Kopfkommentar (curl + nix-store --add-fixed).
    src = prev.fetchurl {
      name = "VNC-Viewer-${version}-Linux-x64.rpm";
      hash = "sha256-chLYGJPyewHe+b0sGs7Oa6J8E474eLl70ErkdnJ7+jI=";
      url = "https://web.archive.org/web/20250817145326id_/https://downloads.realvnc.com/download/file/viewer.files/VNC-Viewer-${version}-Linux-x64.rpm";
    };

    nativeBuildInputs = [
      prev.autoPatchelfHook
      prev.rpmextract
    ];
    # Das Binary braucht nur libX11, libXext und libgcc_s (patchelf --print-needed).
    buildInputs = [
      prev.libx11
      prev.libxext
      prev.stdenv.cc.cc.lib
    ];

    unpackPhase = ''
      rpmextract $src
    '';

    installPhase = ''
      runHook preInstall

      mv usr $out
      # Icon ohne festen /usr-Pfad, sonst findet der Starter es nicht.
      substituteInPlace $out/share/applications/realvnc-vncviewer.desktop \
        --replace-fail /usr/share/icons/hicolor/48x48/apps/vncviewer48x48.png vncviewer48x48
      # Alter Paketname als zweiter Befehl, damit Gewohnheit und Skripte weiter gehen.
      ln -s vncviewer $out/bin/realvnc-vnc-viewer

      runHook postInstall
    '';

    meta = {
      description = "RealVNC Viewer 7.x (letzte Version ohne Anmeldezwang)";
      license = prev.lib.licenses.unfree;
      platforms = [ "x86_64-linux" ];
      mainProgram = "vncviewer";
    };
  };
}
