# Zeiger beim Tippen ausblenden (2026-12-16).
#
# Unter Hyprland erledigte das `cursor.hide_on_key_press` in
# modules/upstream/home/hyprland/hyprland.nix. Bei der niri-Migration kam kein
# Gegenstueck mit; seither blendete nur noch ghostty den Zeiger aus
# (`mouse-hide-while-typing`), und auch das nur ueber dem eigenen Fenster.
#
# Systemweit, unabhaengig vom Compositor, geht es unter Wayland nicht: der
# Compositor zeichnet den Zeiger, ein fremdes Programm kann ihn nicht
# verstecken (unclutter & Co. sind X11-only). Darum pro Compositor.
#
# Geprueft gegen niri 26.04 (`niri validate`): `cursor { hide-when-typing }`
# ist gueltig. Ein Schalter ohne Wert wird im HM-Modul als `{}` geschrieben,
# wie `dwt = {};` in input.nix.
{
  wayland.windowManager.niri.settings.cursor = {
    hide-when-typing = {};
  };
}
