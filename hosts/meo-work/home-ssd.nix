# ADDED 2026-12-11: /home auf eigener SSD (nur meo-work).
#
# Zweite SSD im M.2-Slot 2: Samsung 980 PRO 500 GB (Seriennr. S5GYNL0W500541Z),
# GPT, eine Partition, ext4 mit "-L home -m 1". Slot 2 kann nur PCIe 3.0 x2,
# die SSD läuft dort gedrosselt (~1700 MB/s). Slot 1 nimmt nur 2242 auf,
# darum bleibt die Systemplatte (PM991a) dort.
#
# Grund: / (263G) war zu 90% voll, davon 83G /home und 103G /nix/store.
#
# Bewusst OHNE nofail: fehlt die SSD, soll der Boot anhalten, statt dass man
# sich in ein leeres /home auf der Systemplatte einloggt und Home Manager und
# Programme dort neue Dateien anlegen. Notausgang: im Bootmenü eine
# Generation vor dem 2026-12-11 wählen.
{ ... }:
{
  fileSystems."/home" = {
    device = "/dev/disk/by-uuid/5e1b66e8-40e3-4e2e-9849-acf26c907129";
    fsType = "ext4";
    options = [ "noatime" ];
  };
}
