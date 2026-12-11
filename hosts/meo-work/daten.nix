# ADDED 2026-10-06: Daten-Partition aus dem geloeschten Windows-Dual-Boot.
# NUR meo-work — meo (daheim) hat diese Partition nicht, deshalb eigene Datei
# statt Eintrag in modules/ oder in der generierten hardware.nix.
#
# Entstehung: Windows-Partitionen p1 (ESP) / p2 (MSR) / p3 (NTFS 207.6G) /
# p4 (Recovery) per sgdisk geloescht, p1 neu als Typ 8300 "daten" ueber den
# freigewordenen Block (Sektor 2048 - 435527679, direkt vor /boot = p5)
# angelegt, ext4 mit "-L daten -m 1 -E nodiscard" formatiert.
# /boot (p5) und / (p6) wurden nicht angefasst (Nummern + UUIDs unveraendert).
#
# GPT-Backup von VOR dem Umbau: /home/meo/gpt-backup-nvme0n1-2026-10-06.bin
#   (Restore der alten Tabelle: sgdisk --load-backup=<datei> /dev/nvme0n1 —
#   bringt nur die Tabelle zurueck, die NTFS-Daten sind durch mkfs weg.)
#
# Vorher gesicherte Windows-Nutzerdaten: /daten/win-rescue (Desktop, Documents,
# Downloads, Pictures, .claude, .gitconfig). Der Technorama-Ordner wurde
# bewusst nicht gesichert — liegt in der Cloud.
#
# 2026-10-08: /daten dem User uebereignet (chown meo:users) und ~/win-rescue
# (26G) sowie ~/_trash-staging-meo-work-2026-10-05 (21G, winboat-Image) nach
# /daten verschoben; ~/win-rescue ist jetzt ein Symlink. Grund: / (263G) war
# zu 81% voll, /daten (204G) praktisch leer. Groesster verbleibender Posten
# auf / ist ~/Insync (57G) — Umzug nach /daten nur ueber die Insync-App
# (Basisordner aendern), nie per mv/rm, sonst spiegelt Insync Loeschungen
# in die Cloud.
{ ... }:
{
  # 2026-12-11: /daten liegt nicht mehr auf einer eigenen Partition, sondern als
  # Ordner /home/daten auf der zweiten SSD (980 PRO, siehe home-ssd.nix). Die
  # alte Partition p1 (UUID cd014ae2-…) wurde danach geloescht und ihr Platz
  # per GParted an / gegeben; der Kopf dieser Datei beschreibt nur noch die
  # Vorgeschichte. Bind-Mount statt Symlink, damit der Pfad /daten ueberall
  # gleich bleibt (Syncthing, ~/win-rescue, Skripte).
  # nofail: der Boot darf nicht an /daten scheitern — reine Nutzdaten.
  fileSystems."/daten" = {
    device = "/home/daten";
    fsType = "none";
    options = [ "bind" "nofail" "x-systemd.requires-mounts-for=/home" ];
  };

  # 2026-10-28: Syncthing-Ordner handy-fotos (modules/upstream/core/syncthing.nix)
  # liegt physisch auf /daten, weil / nach dem ersten Sync zu 98% voll war.
  # Bind-Mount statt Symlink: Pfad bleibt /home/meo/Handy-Fotos wie auf meo,
  # getcwd/Programme sehen keinen fremden Pfad. Fehlt /daten, bleibt der
  # Mountpoint leer; Syncthing stoppt den Ordner dann wegen fehlendem
  # .stfolder-Marker, statt Löschungen ans Handy zu melden.
  fileSystems."/home/meo/Handy-Fotos" = {
    device = "/daten/Handy-Fotos";
    fsType = "none";
    options = [ "bind" "nofail" "x-systemd.requires-mounts-for=/daten" ];
  };
}
