# ADDED 2026-12-27: niri 26.04 verliert Grafikspeicher, solange die Monitore
# aus sind. Auf meo fuellte das RAM und Swap (rund 1 GB/min), bis der Kernel
# niri beendete; es sah aus wie ein Neustart im Standby.
#
# Ursache: Der Renderer merkt sich jeden Bildpuffer, den ein Programm schickt,
# und raeumt erst auf, nachdem er ein Bild gezeichnet hat. Sind die Monitore
# aus, zeichnet niri nichts, die Uhr im Sperrbildschirm schickt aber weiter
# jede Sekunde einen neuen Puffer (2560x1600x4 = 16 MB). Jeder bleibt liegen.
#
# Zwei Korrekturen:
#   1. niri-prune-imports.patch: vor jedem neuen Puffer aufraeumen. Quelle:
#      github.com/Jitsusama/core.nix, Pull Request 313 (gegen niri 26.04).
#   2. niri-Commit bb38b7e (nach 26.04): bei abgeschalteten Monitoren keine
#      Programme mehr zum Zeichnen auffordern.
#
# Pruefen (muss ohne Overlay steigen, mit Overlay flach bleiben): sperren,
# `niri msg action power-off-monitors`, dann `drm-total-*` in
# /proc/<niri>/fdinfo ueber 30 s beobachten.
#
# ENTFERNEN, sobald nixpkgs eine niri-Version nach 26.04 liefert, die beides
# enthaelt. Test: Import in hosts/*/host-packages.nix auskommentieren; wenn
# der Bau dann meldet, dass ein Patch schon angewendet ist, ist es so weit.
final: prev: {
  niri = prev.niri.overrideAttrs (old: {
    patches =
      (old.patches or [])
      ++ [
        ./niri-prune-imports.patch
        (prev.fetchpatch {
          name = "niri-no-frame-callbacks-without-monitors.patch";
          url = "https://github.com/niri-wm/niri/commit/bb38b7e14f8f7bbef6584cf263bf36b0044d63d3.patch";
          hash = "sha256-83i8Mpyc6k4BqBjPYEY/M4XnEbxBb4RKiFJ7tk4mXfM=";
        })
      ];
  });
}
