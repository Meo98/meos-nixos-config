{...}: {
  # MODIFIED 2026-12-10: `wayprompt.enable = false` ganz entfernt. Stylix hat
  # das Target geloescht und wirft bei jeder Definition "no longer has any
  # effect". Die bisherige Weiche (`? wayprompt` plus `enable.visible`) griff
  # nicht mehr, weil der Platzhalter jetzt auf `stylix.targets.wayprompt`
  # selbst sitzt, nicht mehr auf `.enable`.
  stylix.targets = {
    # Avoid fetching GNOME Shell sources on non-GNOME systems (breaks on some remotes)
    gnome.enable = false;
    waybar.enable = false;
    rofi.enable = false;
    hyprland.enable = false;
    hyprlock.enable = false;
    ghostty.enable = false;
    qt = {
      enable = true;
      platform = "qtct";
    };
  };
}
