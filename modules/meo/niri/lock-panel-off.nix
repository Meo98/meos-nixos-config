# Einbrennschutz fuer das OLED: Monitore abschalten, wenn die Sitzung gesperrt
# ist und der Laptop-Deckel offen steht (2026-12-27).
#
# Anlass: Deckel vergessen zu schliessen -> Sperrbildschirm leuchtet 24 h.
#
# Warum nicht DMS selbst (`lockScreenPowerOffMonitorsOnLock`)? Weil DMS auch
# dann abschaltet, wenn der Deckel zu ist. Genau diese Lage laesst niri 26.04
# Grafikspeicher verlieren, rund 1 GB/min, bis der Kernel niri beendet:
#
#   gesperrt + eDP-1 abgemeldet + Monitore aus  ->  Leck
#
# Fehlt eine der drei Bedingungen, bleibt der Speicher flach (gemessen ueber
# `drm-total-*` in /proc/<niri>/fdinfo). Dieser Dienst schaltet darum NUR ab,
# solange eDP-1 angemeldet ist, und schaltet wieder ein, sobald eDP-1 im
# gesperrten Zustand verschwindet (Deckel wird nach dem Abschalten zugeklappt).
#
# Zwei Zeitpunkte, weil swayidle jeden Timeout pro Leerlaufphase nur einmal
# ausloest:
#   - N Sekunden:        von Hand gesperrt, danach nichts mehr angefasst
#   - 600 + N Sekunden:  DMS sperrt selbst nach 600 s (acLockTimeout in
#                        modules/meo/dms/settings.nix); beim ersten Timeout war
#                        die Sitzung dann noch offen
# Eine Eingabe weckt die Monitore (macht niri selbst) und startet die Zaehlung
# neu.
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

  # Schaltet ab, wenn gesperrt UND eDP-1 angemeldet ist; sonst nichts.
  panelOff = pkgs.writeShellApplication {
    name = "lock-panel-off-now";
    runtimeInputs = with pkgs; [niri jq];
    text = ''
      [ "$(dms ipc call lock isLocked 2>/dev/null)" = "true" ] || exit 0
      niri msg --json outputs | jq -e '."eDP-1".logical != null' >/dev/null || exit 0
      niri msg action power-off-monitors
    '';
  };

  daemon = pkgs.writeShellApplication {
    name = "lock-panel-off";
    runtimeInputs = with pkgs; [niri jq swayidle coreutils];
    text = ''
      swayidle -w \
        timeout ${toString secs} ${panelOff}/bin/lock-panel-off-now \
        timeout ${toString (dmsLockSecs + secs)} ${panelOff}/bin/lock-panel-off-now &
      idle_pid=$!
      trap 'kill "$idle_pid" 2>/dev/null || true' EXIT

      # Waechter gegen das Leck: gesperrt und eDP-1 weg -> Monitore an.
      while sleep 20; do
        kill -0 "$idle_pid" 2>/dev/null || exit 1
        [ "$(dms ipc call lock isLocked 2>/dev/null)" = "true" ] || continue
        if ! niri msg --json outputs | jq -e '."eDP-1".logical != null' >/dev/null; then
          niri msg action power-on-monitors || true
        fi
      done
    '';
  };
in {
  systemd.user.services.lock-panel-off = lib.mkIf (secs > 0) {
    Unit = {
      Description = "OLED-Einbrennschutz: Monitore aus bei Sperre und offenem Deckel";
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
