# Einbrennschutz fuer das OLED: Monitore abschalten, sobald die Sitzung
# gesperrt ist und N Sekunden nichts angefasst wurde (2026-12-27).
#
# Anlass: Deckel vergessen zu schliessen -> Sperrbildschirm leuchtet 24 h.
#
# GEAENDERT 2026-12-28: Die erste Fassung schaltete nur ab, solange eDP-1
# angemeldet war, und schaltete wieder ein, wenn eDP-1 verschwand. Grund war
# das Speicherleck von niri 26.04 bei abgeschalteten Monitoren. Das hat zwei
# Naechte nicht gehalten: Wird der externe Monitor von Hand abgestellt, meldet
# niri eDP-1 auch bei geschlossenem Deckel wieder an, und "eDP-1 angemeldet"
# heisst dann nicht "Deckel offen". Das Leck ist jetzt an der Wurzel behoben
# (modules/meo/niri-leak-fix.nix, gemessen: 40 s gesperrt + Monitore aus,
# drm-total flach). Darum gilt hier nur noch: gesperrt + Leerlauf = aus.
# OHNE das Overlay darf dieser Dienst nicht laufen.
#
# Warum nicht DMS selbst (`lockScreenPowerOffMonitorsOnLock`)? DMS schaltet nur
# einmal beim Sperren ab. Weckt eine Mausbewegung die Monitore, bleiben sie an.
# swayidle zaehlt nach jeder Eingabe neu.
#
# Zwei Zeitpunkte, weil swayidle jeden Timeout pro Leerlaufphase nur einmal
# ausloest:
#   - N Sekunden:        von Hand gesperrt, danach nichts mehr angefasst
#   - 600 + N Sekunden:  DMS sperrt selbst nach 600 s (acLockTimeout in
#                        modules/meo/dms/settings.nix); beim ersten Timeout war
#                        die Sitzung dann noch offen
# Eine Eingabe weckt die Monitore (macht niri selbst).
#
# Hinweis zum alten OLED-Freeze (variables.nix, dmsScreenOff): das hier IST ein
# DPMS-Abschalten des internen Panels. Am 27.12. kam das Panel auf Kernel 7.3.8
# nach mehreren Aus/An-Zyklen jedes Mal zurueck. Friert es wieder ein:
# lockPanelOffSecs in hosts/meo/variables.nix auf 0 setzen.
{
  config,
  lib,
  pkgs,
  host,
  ...
}: let
  vars = import ../../../hosts/${host}/variables.nix;
  secs = vars.lockPanelOffSecs or 0;
  dmsLockSecs = 600;

  # Schaltet ab, wenn gesperrt; sonst nichts.
  panelOff = pkgs.writeShellApplication {
    name = "lock-panel-off-now";
    runtimeInputs = with pkgs; [niri];
    text = ''
      [ "$(dms ipc call lock isLocked 2>/dev/null)" = "true" ] || exit 0
      niri msg action power-off-monitors
    '';
  };

  daemon = pkgs.writeShellApplication {
    name = "lock-panel-off";
    runtimeInputs = with pkgs; [swayidle];
    text = ''
      exec swayidle -w \
        timeout ${toString secs} ${panelOff}/bin/lock-panel-off-now \
        timeout ${toString (dmsLockSecs + secs)} ${panelOff}/bin/lock-panel-off-now
    '';
  };
in {
  systemd.user.services.lock-panel-off = lib.mkIf (secs > 0) {
    Unit = {
      Description = "OLED-Einbrennschutz: Monitore aus bei Sperre und Leerlauf";
      After = ["niri.service"];
      PartOf = ["graphical-session.target"];
    };

    Service = {
      ExecStart = "${daemon}/bin/lock-panel-off";
      Restart = "on-failure";
      RestartSec = 5;
      # `dms` liegt im Systemprofil; User-Units erben die Login-Shell nicht.
      Environment = [
        "PATH=${config.home.profileDirectory}/bin:/run/current-system/sw/bin"
      ];
    };

    Install.WantedBy = ["graphical-session.target"];
  };
}
