# Lernpfad

Fortschritt für den Lernmodus (siehe `modules/meo/claude-global.md`).
Claude liest das zu Beginn und trägt nach Sessions nach. Selber editieren erlaubt.

## Aktuelle Stufe: 1 – Orientierung

## Stufen (grob, nicht starr)

1. **Orientierung**: Dateien finden (`rg`, `fd`, `ls`), `git diff/status/log`,
   `fr` verstehen, Paket hinzufügen, Option nachschlagen (search.nixos.org).
2. **Config selbst ändern**: Home-Manager-Optionen setzen, Module lesen,
   Build-Fehler lesen und deuten, Rollback (`nixos-rebuild --rollback`, Bootmenü).
3. **Nix verstehen**: `let … in`, Funktionen, `lib.mkIf`, `mkOption`, Overlays,
   `nix repl`, eigenes kleines Modul schreiben.
4. **System-Debugging**: `journalctl`, `systemctl --user`, Prozesse, Logs,
   eigene Skripte (Bash), erste Automationen.
5. **Programmieren**: kleine Tools in Rust oder Python, selbst paketieren (`buildRustPackage`).

## Sitzt

- (noch nichts eingetragen)

## Wackelt / üben

- `!`-Präfix: gilt nur im Claude-Prompt; im zsh-Terminal heisst `! befehl` «Ergebnis umkehren»
  und bricht `&&`-Ketten ab (passiert am 29.10. und 05.11.).
- Platzhalter in Befehlen ersetzen statt wörtlich tippen: `/dev/sdX1` (27.10.), `<user>` (08.12.).
  Gerätenamen aus `lsblk` ablesen; `<...>` liest bash als Umleitung.

## Log

- 2026-10-22: Lernmodus eingeführt.
- 2026-10-23: Aufgabe "Änderung mit `fr` live bringen" selbständig gelöst (ohne Hinweis).
  Offen: herausfinden, wo `_zsync` definiert ist und wie es neue Dateien mitnimmt
  (Doku in CLAUDE.md sagt `commit -am`, stimmt offenbar nicht).
- 2026-10-23: Tilde ging in Ghostty nicht (GTK 4.20 + niri verschluckt Tottasten).
  Eingegrenzt per Test Browser vs. Terminal (User). Fix `de_nodeadkeys` hat Claude gemacht
  (User: "zu mühsam gerade"). Später als Übung: `rg`, `let … in`, `or`-Default nochmals.
- 2026-10-26: `fu` scheiterte (3 Fehler nacheinander: fastmcp-slim broken, RealVNC-RPM
  weg-gegarbage-collected, doppeltes Hyprland-Portal). Claude hat gefixt (User: "einfach
  schnell lösen"). Gelernt: Rollback von `fu` schützt; Nix-Fehler von unten lesen.
  Offene Übung: Fehlerausgabe selbst lesen (welches Paket, welche eigene Datei).
- 2026-10-27: Syncthing in `modules/upstream/core/syncthing.nix` eingeschaltet (Claude,
  User: "setz du"). Übungsfrage "was heisst `upstream/core` für die Hosts?" offen geblieben.
  Sicherheits-Gespräch: Verständnisfrage "warum schützt der read-only Store nicht vor
  fremdem Git-Zugriff?" **richtig beantwortet** (fr → git pull holt fremden Code).
  `_zincoming` (fr/fu zeigen eingehende Commits, fremde Autoren → Rückfrage) hat Claude
  gebaut (User: "mach du"). Übung später: Funktion lesen + erklären (`HEAD..@{u}`, `grep -vF`).
- 2026-10-27: Megger PAT420 (Prüfgerät, Display defekt = Hardware). User hat USB-Stick in
  yazi gesucht und mkfs per `:`-Shell versucht; Fehler: Platzhalter `/dev/sdX1` wörtlich
  getippt → **wackelt: Gerätenamen aus `lsblk` ablesen**. Formatieren hat Claude per udisks
  gemacht. Projekt `~/Dokumente/Technorama_Projekte/megger-tool` (PAT-Manager, Python+Qt) von Claude gebaut, Teil 1 fertig.
  **Offene Übung (Python, Stufe 5 vorgezogen):** `naechste_pruefung()` in
  `pat_manager/faelligkeit.py` selber schreiben (Tests in `tests/test_faelligkeit.py`).
- 2026-10-28: Matrix-Probelauf (Synapse + Signal-Brücke, `modules/meo/matrix.nix`, Claude gebaut).
  User selbst: Tailscale-HTTPS in der Admin-Konsole, `fr`, Konto per `register_new_matrix_user`,
  Element-Login, Signal-Verknüpfung inkl. Fehlersuche am Handy (VPN/Daten/App-Version ausgeschlossen).
  Offene Übung: api_id/api_hash von my.telegram.org holen, `telegramBereit` selbst umschalten.
  → erledigt: Schalter selbst umgelegt (nvim, `:w`, `git diff` geprüft). Signal-Verlauf per
  `relogin` selbst geholt (29.10.).
- 2026-10-29: Charybdis-Firmware (RMK). User selbst: 10 neue Gerätenamen in `kanata.nix`
  eingetragen + `fr` (ohne Hinweis, **sitzt: Modul finden + Liste ergänzen**), beide Hälften
  per yazi geflasht (3×), in Vial Combos geleert und Prior-Idle gesetzt. Gute Rückfragen:
  „kopiert yazi beim `y` oder beim `p`?“ (Antwort: Pfad bei `y`, Inhalt bei `p`) und „gilt der
  Fix für alle Fälle?“ → deckte eine echte Lücke auf (zwei Mods auf verschiedenen Händen).
  Claude: RMK-Patch + Simulator-Tests, Wine-hidraw-Leck gefunden (`ls -l /proc/<pid>/fd`).
  Offene Übungsfrage: „BastardKB“ steht als Hersteller im USB-Namen – wo kommt das her?
- 2026-10-29: PAT420-Team-Anleitung (User: „du kannst loslegen“, Claude hat alles gebaut:
  `docs/anleitung/` im megger-tool, Markdown → pandoc → Word → PDF via LibreOffice). **Offene Übung (Stufe 1):**
  einen Satz in `anleitung.md` ändern (z. B. Namen eines Standorts) und `./bauen.sh` laufen
  lassen, dann im PDF nachschauen. Hinweis 1 genügt vermutlich. Übungsfrage: Warum liegt
  `bauen.sh` im Projekt und nicht in der NixOS-Config?
- 2026-10-29: PAT-Manager Teil 2 (Bearbeiten/Zurückspielen, neues Design, Fälligkeit, Mängel,
  QR-Etiketten) komplett von Claude gebaut (User: «mach a bis e»), 257 Tests, Version 0.2.0.
  Projekt liegt jetzt in `~/Dokumente/Technorama_Projekte/megger-tool`.
  **Offene Übung bleibt:** `naechste_pruefung()` in `pat_manager/faelligkeit.py` (Tests
  `tests/test_faelligkeit.py`, 4× xfail). Ohne sie zeigen Fällig-Seite und Kacheln «–».
  Hinweisstufe 2: Monat hochzählen, Jahr übertragen, Tag mit `calendar.monthrange` deckeln.
- 2026-10-29: Obsidian „📝 Neue Notiz“ (QuickAdd-Makro + JS-Skript `Vorlagen/Skripte/neue-notiz.js`,
  Claude gebaut). Knopf hat Claude eingebaut (User: "nächstes Mal"). Übung später nachholen: so einen Knopf/URL selbst bauen.
- 2026-10-29: Werdegang-Hook (Claude gebaut). Einbinden war für Claude gesperrt (Selbstveränderung),
  User führt es aus. Gelernt: `!`-Präfix gilt nur im Claude-Chat; in zsh heisst `!` „Ergebnis umkehren“.
- 2026-10-30: `naechste_pruefung()` hat Claude auf Wunsch geschrieben («warum kannst du diese
  Funktion nicht implementieren?») – die Übung war dem User nicht als solche präsent, die
  leere Fällig-Seite wirkte wie ein Fehler. Lehre: Lernaufgaben, die ein Feature blockieren,
  nicht offen lassen; lieber kleine, folgenlose Übungen (z. B. ein Test, eine Konstante).
  Übung aus Teil 2 damit zu; die Stufe-1-Übung an der Anleitung (`bauen.sh`) bleibt offen.
- 2026-11-02: Prüfkonzept (Dokument für den SiBe) hat Claude geschrieben, Megger-Ordner in
  `~/Dokumente/Technorama_Projekte/Elektropruefung_Exponate/` verschoben. **Offene Übung (Stufe 1–2):**
  der Launcher-Starter zeigt noch auf den alten Pfad; in `modules/meo/pat-manager.nix` die Zeile
  `projekt = …` auf den neuen Ordner ändern, `nh os build` zur Probe, dann `fr`. User: «mach du die Übung»
  → Claude hat den Pfad geändert; `fr` hat der User selbst ausgeführt (Launcher-Pfad, Technorama-Schriften, Grafik-Schriften aktiv).
- 2026-11-02: moOde-Radio (192.168.2.182). Mi-Soul spielte nicht, weil die TuneIn-Seite statt
  des Streams eingetragen war; Claude hat den Eintrag über die Web-Schnittstelle korrigiert, 29
  eigene Einträge mit Genre versehen und ~155 geprüfte Sender ergänzt (User: «leg du an»).
  SSH-Login (Benutzer `PI-999-EWS`) hat der User selbst getestet, Ausgang offen.
  **Offene Übung (Stufe 1):** einmal selbst einen Sender über die Radio-Ansicht anlegen
  (Stream-URL statt Webseite; Prüfung: Inhaltstyp `audio/mpeg` mit `curl -sI <url>`).
  Übungsfrage: Warum reicht die TuneIn-Adresse dem Player nicht?
- 2026-11-05: PAT-Manager auf GitHub (`Meo98/pat-manager`, privat). Vorbereitung (Commit,
  `main` nachziehen, Push von `main`, Standard-Branch) hat Claude gemacht; **User selbst:
  `gh repo create pat-manager --private --source=. --push`** (Hinweisstufe 3, Befehl erklärt).
  Erster Versuch mit `! cd … && gh …` im zsh-Terminal: `cd` lief, `gh` nicht (dasselbe wie am
  29.10., **wackelt: `!` gehört in den Claude-Prompt, nicht ins Terminal**). Zweiter Versuch sauber.
  Übungsfrage «Push angekommen, ohne Browser?» gestellt, Antwort gegeben: `git ls-remote --heads origin`.
  Nächste Übung in diesem Projekt: `git log --oneline origin/main -3` vs. lokal vergleichen.
- 2026-11-05 (abends): **User selbst, Hinweisstufe 3 (Befehle genannt), alles im ersten Anlauf und ohne
  `!`-Fehler:** `echo .git >> ~/Dokumente/.stignore` mit `cat`-Kontrolle; `gh repo create pat-daten
  --private --add-readme`; erster eigener kompletter Git-Zyklus `clone → cp → status → add → commit →
  push` im Daten-Repo; `git add docs/anleitung` + `commit` im Code-Repo. Verständnisfrage gestellt:
  «Was macht `git add`, wenn die Datei schon geändert ist?» (Staging). Kandidat für «Sitzt»: Git-Grundzyklus,
  sobald er es ein zweites Mal ohne Befehlsvorlage macht. Nächste Übung: `git checkout main && git merge
  feat/teil3` (Fast-Forward) und Push, danach `git log --oneline -3` auf beiden Branches vergleichen.
  Nachtrag Abend: moOde-Update 9.2.2 → 10.3.7 per neuem Image (Claude: Backup per API, Image auf
  /dev/mmcblk0 via run0/polkit, Auto-Restore-Zip). User selbst am Pi-Bildschirm: Erstbenutzer angelegt
  (Grossbuchstaben im Namen abgelehnt → `pi-999-ews`), `nmcli dev status` gelesen («wifi unavailable»),
  `rfkill unblock` + `nmcli dev wifi connect` getippt → Pi kam ins WLAN. **Sitzt: Konsolen-Login +
  nmcli nach Anleitung.** Ausgang: Pi kam nach ~20 min von selbst hoch, alles da.
- 2026-11-02: Craft Anything (ArtCraft) deklarativ ergänzt (Claude, auf Zuruf). Noch offen als
  kleine Übung: in `modules/meo/artcraft.nix` nachlesen, woher `mkCraft` Version und Hash holt
  (`versions.${pname}`), und mit `fr` aktivieren.
- 2026-11-03: `fr` scheiterte an Autostash-Konflikten (uncommittete Werdegang-Änderungen auf meo gegen
  neue Commits von meo-work). Claude hat aufgelöst (User: «mach du das»). **Wackelt: Konfliktmarker lesen
  und auflösen**, ähnliche Übung beim nächsten Konflikt nochmals geben.
  Offene Übungsfrage: Warum muss auch `hosts/meo-work/default.nix` sauber sein, wenn man auf meo baut?
- 2026-11-03: Technorama2050-Ordner aufgeräumt und Dokumente auf die Technorama-Vorlagen
  umgestellt (User: «kannst du …», also ohne Übung). Offene Mini-Aufgabe: Excel-Matrix in
  Excel öffnen und prüfen, ob das Logo in der Kopfzeile erscheint (Seitenlayout-Ansicht);
  Word-Datei in Word im Web öffnen (Bearbeitungsmodus muss gehen).
- 2026-11-05: Update-Warnung (`gtk2` als broken markiert) und voller Speicher auf meo-work. Claude hat
  `gtk2` aus der nix-ld-Liste entfernt und aufgeräumt (User: «A ist gut … kannst du alles machen»), ohne Übung.
  **Offene Mini-Aufgabe:** `fr` ausführen, danach einmal MPLAB in `/opt/microchip` starten, falls noch gebraucht.
  Übungsfrage: Warum gibt `nix-store --gc` erst nach dem Entfernen von `result` so viel Platz frei?
- 2026-11-05: Affinity und das zugehörige Wine aus der Config entfernt (`affinity-nix`-Input, Overlay, `enableAffinity`,
  Doku); ArtCraft ersetzt es. User hat den langen Update-Build selbst abgebrochen; Rest durch Claude auf Wunsch, ohne
  Übung. **Mini-Aufgabe:** `fr` im normalen Terminal ausführen (nicht `! fr`, dort kennt die Shell die Funktion nicht).
  User hat `fr` selbst ausgeführt, lief. Danach: RealVNC-RPM per `system.extraDependencies` vor der Garbage Collection geschützt.
- 2026-11-05: PAT420-Anleitung: Versionstabelle entfernt, Ablagepfad eingetragen, neu gebaut (Claude, User hat den
  Pfad direkt geliefert, ohne Übung). Die Stufe-1-Übung vom 29.10. (Satz in `anleitung.md` ändern, `./bauen.sh`) bleibt offen.
  Danach Frage zu WordCraft: Tabellenzeilen im Prüfkonzept liessen sich «nicht löschen» (Entf leert nur den Inhalt, wie in
  Word). **Mini-Aufgabe gegeben:** die 38 leeren Zeilen selbst markieren und mit Rücktaste bzw. «Delete Rows» entfernen. Ausgang offen.
- 2026-11-05: Casambi-Projekt wieder aufgenommen (viel Fragen/Antworten zu Gateways, DALI, Home Assistant).
  `casambi-bt` als Projekt-Umgebung eingerichtet (`Casambi/Auslesen/flake.nix`, Claude, User: «installiere mal»).
  **Mini-Aufgabe (Stufe 1):** bei den Leuchten selbst `nix develop` und `python suchen.py` ausführen und die
  Ausgabe mitbringen. Erste Begegnung mit `nix develop` (Umgebung pro Projekt statt Paket im System).
  Übungsfrage: Warum steht `casambi-bt` in einer `flake.nix` im Projektordner und nicht in `host-packages.nix`?
- 2026-11-05: SEW-Login gesperrt («NOT_ALLOWED_TO_ACCESS»). Claude hielt Tailscale zuerst für unschuldig;
  **User hat selbst mit `sudo tailscale down` / `up` getestet und Claude widerlegt** (Ursache: NextDNS-Filter
  über Tailscale-DNS). **Mini-Aufgabe (Stufe 1):** im NextDNS-Protokoll den gesperrten Namen finden und auf die
  Zulassungsliste setzen. Übungsfrage: Warum ändert sich die öffentliche Adresse bei `tailscale down` nicht?
- 2026-11-09: DMS-Workspace-Anzeige pro Monitor (meo): Ursache `workspaceFollowFocus=true`
  (Claude gefunden). User hat die Option selbst in der DMS-Oberfläche gefunden und
  ausgeschaltet, mit Hinweis 1–2. Verständnisfrage «warum hilft Umschalten auf meo-work
  nicht?» (settings.json gehört DMS, pro Host, nicht im Repo) unbeantwortet.
- 2026-11-10: Download-Ordner aufgeräumt (139 Einträge, 5.3 GB → 17 Einträge; Claude, User: «mach du»-artig
  formuliert). Verschoben mit `mv -n`, gelöscht mit `gio trash` (Papierkorb statt `rm`). Neue Projektordner
  Werkstatt_Auftragsplaner, Harmonograph, Private/Keyball44, Private/3D-Druck. **Mini-Aufgabe (Stufe 1):**
  im Repo Staebe_in_Resonanz mit `git status` die neuen Dateien anschauen, den 38-MB-SharePoint-Ordner
  `docs/10407.00_*` in `.gitignore` eintragen und den Rest committen. Übungsfrage: Warum gehört der
  Ordner nicht ins Git, die Datenblätter aber schon? **Gemacht:** `.gitignore`-Eintrag selbst geschrieben
  (exakter Ordnername mit Slash, Kommentarblock im Stil der Datei) und mit `git check-ignore -v` geprüft –
  Hinweis 2–3 (Tabelle zu `*`/`**`/Slash erklärt, Zeile nicht vorgegeben). `git add` ohne Hilfe. Beim Commit
  zwei Stolperer: `-m` vergessen und typografisches `„` statt `"` → zsh-Fortsetzungsprompt `∙`; nach
  Erklärung selbst korrigiert, Commit cb9f756 sauber. Neu gelernt: `git status --short`-Kürzel, `+`/`!`/`?`/`⇡`
  im Prompt, `git check-ignore`. Übungsfrage noch unbeantwortet, `git push` noch offen.
- 2026-11-10 (Trading-Bot, Perp-Prüfung): Claude hat alles gemacht (User gab vier Punkte als Auftrag vor):
  Kraken-Historie nur lesend ausgewertet, Backtest `perp_lab/backtest.py` (reines Python) gebaut.
  **Mini-Aufgabe (Stufe 1, offen):** im Repo `python3 perp_lab/backtest.py` selbst starten und in der
  Ausgabe die Tor-Zeile finden. Übungsfrage: Warum zählt das Ergebnis im Out-of-Sample und nicht das im Training?
- 2026-11-10 (abends, Markt-Labor): User abwesend («arbeite durch bis 22:00»), Claude allein: Kraken-Archiv
  nach `/daten/kraken-archiv`, Labor `markt_lab/` mit eigener `flake.nix` (`nix develop path:markt_lab`),
  rund 900 Tests, Bericht `logs/reports/2026-11-10-markt-labor.md`. **Mini-Aufgabe (Stufe 1–2, offen):**
  `nix develop path:markt_lab -c python markt_lab/studie_tag.py` starten; Frage: Warum braucht es hier
  `path:` vor dem Ordner (Stichwort: Flake in einem Git-Repo mit nicht eingecheckten Dateien)?
- 2026-11-11: SolidCraft (tangency-labs, 3D-CAD) als eigenes Overlay `modules/meo/solidcraft.nix`, nur auf meo
  (Claude, User: «mach du, keine Zeit»), ohne Übung. Offene Übungsfrage: Warum merkt meo-work beim Bauen nichts
  von SolidCraft? (Overlay + Paket stehen nur in `hosts/meo/host-packages.nix`.)
- 2026-11-12: SolidCraft auf meo-work. Claude: Commits von meo geholt, LERNPFAD-Konflikt aufgelöst, Probe-Build.
  **User selbst (nvim):** Paketzeile in `hosts/meo-work/host-packages.nix` im ersten Anlauf richtig (Hinweis 1);
  fürs Overlay drei Anläufe: zuerst vergessen (`undefined variable 'solidcraft'`), dann `artcraft.nix` statt
  `solidcraft.nix` abgeschrieben und Block mitten in den khal-Kommentar gesetzt, am Schluss richtig nach Hinweis 4
  (Zielblock gezeigt). «Vorerst nur meo» bei meo selbst entfernt. **Wackelt: Build-Fehler selbst deuten** (gleiche
  Meldung, andere Zeilennummer = Ursache nicht getroffen) **und `git diff` vor `fr`.** Übungsfrage «warum merkte
  meo-work nichts von SolidCraft?» damit praktisch beantwortet, nicht in Worten. Build scheiterte zusätzlich an voller
  Platte (210 MB frei); `nix-store --gc` gab 58 GB frei (Claude).
  Hauptbefund: **nvim bremst** (Markieren, Springen, Dateien wechseln; `:Tutor` zweimal gemacht, nichts geblieben).
  User will im laufenden Betrieb lernen, keine «alten» Tasten. Claude hat `modules/meo/nvim-lernhilfe.nix` gebaut:
  Spickzettel (`Leer ?`), precognition (`Leer u p`), hardtime im Hinweis-Modus (`Leer u h`). Nächstes Mal bei einer
  nvim-Aufgabe genau eine Bewegung gezielt üben lassen (z. B. `V` + `Alt+k` für Block verschieben).
- 2026-11-13: SolidCraft in die ArtCraft-Kette gehängt (User: «kannst du darauf achten, dass …», Claude allein):
  Paket über `mkCraft` in `artcraft.nix` statt eigenem Overlay (die tags zuvor selbst gesetzte `import`-Zeile fiel
  dadurch wieder weg, erklärt), Version in `artcraft-versions.json` mit Feld `owner`, Auto-Update über `fu`,
  Control-Port 7983, MCP-Server auf beiden Hosts. User hat `fr` (12.11.) und `fu` (13.11.) selbst ausgeführt, beide
  liefen. Offene Übungsfrage: Warum reichte es, SolidCraft in `artcraft.nix` einzutragen, ohne in
  `host-packages.nix` ein neues Overlay zu laden?
- 2026-11-15: Syncthing-Lücke (meo und meo-work nie gleichzeitig wach → Freitagsarbeit nicht drüben). Claude
  allein («mach du»): `lidSwitchDocked`/`ExternalPower` → `"lock"` auf beiden Hosts; Handy als verschlüsselter
  Empfänger für `dokumente` (`encryptionPasswordFile`, Passwort über `setup-secrets` aus Bitwarden
  «Syncthing Dokumente Handy»). Espace von 19 auf 3,7 GB aufgeräumt (User-Entscheid). **User selbst:**
  `sudo systemctl kill -s HUP systemd-logind` richtig ausgeführt (logind liest Config nach `fr` nicht neu);
  `fr`; Bitwarden-Eintrag; Freigabe am Handy. **Wackelt:** Zwischenablage-Reihenfolge (Befehl kopiert statt
  Passwort, zweimal; dazu `!`-Befehl im eigenen Terminal statt im Claude-Prompt) und Rollen bei Syncthing-
  Verschlüsselung (Passwort zuerst auch am Handy eingetragen → Verbindung brach sofort ab). Offene Übung
  (Stufe 1): `services.logind.lidSwitch*` auf die neue Schreibweise `settings.Login.HandleLidSwitch*` umstellen
  (Nix-Warnung beim Build). Verständnisfrage: Wer kennt bei «Receive Encrypted» das Passwort und warum?
- 2026-11-16: Media-Widget wieder aufgenommen (`~/Dokumente/Private/media-widget`, Zweig `feat/v0.3`). Claude allein
  (User: «mach das alles mal»): Anruf-Apps ausgefiltert, Speicher + Wiederstart, Englisch, README. User selbst:
  USB-Debugging und Play-Protect-Nachfrage am Telefon bestätigt. **Mini-Aufgabe (Stufe 1, offen):** Testversion
  «Media Widget Debug» am Telefon berechtigen, Widget platzieren, Wiederstart bei Spotify/Books ausprobieren und
  berichten. Übungsfrage: Warum liess sich der neue Build nicht über die alte App installieren (Kennung + Signatur)?
  Nachtrag gleicher Tag: v0.3.0 und v0.4.0 veröffentlicht (Claude). User hat am Telefon getestet und präzise
  Rückmeldungen gegeben (schwarzes Aufblitzen, fehlender Weiter-Knopf, leere Fläche, «zu viele gleiche Bilder im
  README») und selbst Bildschirmfotos gemacht; die Idee «alle Grössen nebeneinander ansehen» kam von ihm und wurde
  zur Galerie-Seite. Mini-Aufgabe von oben (Berechtigen, Platzieren, Ausprobieren) erledigt. Übungsfrage zur
  Signatur noch unbeantwortet.
- 2026-11-17: Maus bewegte sich von selbst (meo-work) → Sicherheitsprüfung. Kein Einbruch gefunden; Verdacht
  KDE-Connect-Ferneingabe vom Handy oder Charybdis-Trackball. Claude allein (User: «sperr …», «schalte … ein»):
  `modules/meo/haertung.nix` (KDE Connect nur noch über tailscale0, fwupd an), `input`/`uinput` aus den Gruppen
  von meo entfernt. **Mini-Aufgabe (Stufe 1, wackelt seit 12.11.):** vor `fr` mit `git diff HEAD` selbst
  nachlesen, was mitgeht (auch die Obsidian-Zeile aus der zweiten Sitzung). Danach `fwupdmgr get-updates`.
  Verständnisfrage: Warum läuft kanata weiter, obwohl meo nicht mehr in der Gruppe `input` ist?
- 2026-11-15: KeiBuess (SBB-Check-in-App, `~/Dokumente/Private/KeiBuess`). User selbst: USB-Debugging an + Rechner freigegeben, Berechtigungs-Checkliste am Handy fast komplett allein (Bedienungshilfe blockte Android 17 → Claude per adb). Claude: Recherche, Code, Tests. Nächste Übung: Feldtest im Zug + App-Log selber lesen und deuten (Beacon-Zeilen, AUSLÖSUNG).
- 2026-11-15: PicoStack v3 (User: "mach alles genau so, wie du das fuer richtig haeltst" nach
  einer Bewertung des Projekts). Claude hat komplett gebaut: neuer Vertrag, Dimmer1/3/4 verlegt,
  Fab-Daten, MicroPython-Lib, Doku; Zweig `v3`, nicht gepusht. Keine Uebung in dieser Session.
  **Offene Uebungen (Stufe 1-2):** `git log --oneline main..v3` im Repo lesen und in einem Satz
  sagen, was v3 gegenueber v2 streicht; dann `python3 tests/run_all.py` selbst laufen lassen und
  EINE Suite absichtlich rot machen (z. B. in `tools/stack_spec.py` STAPEL_ABSTAND auf 11 setzen)
  -- welche Pruefung meldet sich, und warum? Hinweis 1 sollte reichen.
- 2026-11-16: Chromecast-Debloat (CleanYourTV, Cast-Liste + NextDNS als privates DNS). User selbst:
  Entwickleroptionen + USB-Debugging an, Rechner-Freigabe am TV (brauchte Hinweis: Freigabe-Dialog ist
  getrennt vom Schalter). NextDNS-Übung (`settings put global private_dns_*`, `adb -s` bei zwei
  Transporten) abgelehnt ("mach du"). Später nochmals anbieten: `adb -s` / mehrere Geräte.
- 2026-11-19: Projekt `display-test` (Waveshare RP2350-Touch-LCD-3.49, MicroPython) von Claude angelegt
  und geschrieben. Gute Hardware-Frage des Users (Encoder auf GPIO 19/20 → 20 ist Display-Takt,
  wurde 19/18). **Offene Übung (Python):** `schritte_zu_wert()` in `firmware/utils/skala.py`
  (teilen, begrenzen oder umlaufen), dann selber `scripts/upload.sh` laufen lassen.
- 2026-11-19: Standardschrift Noto Sans → Lexend (`modules/upstream/core/stylix.nix`, Claude; User: «kannst du …
  einstellen»). Die Zip aus dem Download-Ordner brauchte es nicht, Lexend war über `grafik-fonts.nix` schon da.
  Beide Hosts zur Probe gebaut. **Mini-Aufgabe (Stufe 1, wackelt seit 03.11. und 12.11.):** in dieser Datei
  stehen seit dem 18.11. vier eingecheckte Konfliktmarker-Zeilen (`<<<<<<<`, `|||||||`, `=======`, `>>>>>>>`);
  beide Seiten sind nur Log-Einträge und bleiben, also nur die vier Zeilen löschen. Danach `git diff HEAD`
  lesen und `fr`. Verständnisfrage: Woran sieht man, dass hier keine Seite weg darf?
- 2026-11-19: yazi übersichtlicher (Claude gebaut): `yazi.nix` war doppelt verpackt
  (`{ settings = … }`) und wurde von yazi komplett ignoriert; jetzt Spalte Grösse + Datum,
  git-Status, Spickzettel in der Kopfzeile. **Offene Übung (Stufe 1–2):** Liste `spickzettel`
  in `modules/upstream/home/yazi/default.nix` selber anpassen (Eintrag ersetzen, `fr`, in yazi
  prüfen). Übungsfrage: Warum stand in der alten `yazi.toml` überall `[settings.…]`?
  Nachtrag: Plugins toggle-pane/restore/what-size + Info-Gruppe `i` (Claude). Die vier Konfliktmarker
  von der Mini-Aufgabe (18.11.) hat Claude auf Wunsch entfernt («kannst du den beheben?») →
  **wackelt weiter: Konfliktmarker erkennen**, beim nächsten echten Konflikt nochmals geben.
- 2026-11-19 (abends, meo): Ghostty aufgebessert (Claude): Befehlspalette, Suche, Prompt-Sprünge,
  Fertig-Meldung, ssh-env. **Offene Übung (Stufe 1):** in `modules/meo/scripts/hilfe.nix` selber eine
  `row`-Zeile für die Suche ergänzen (`Strg+Shift+F`), `fr`, mit `hilfe` prüfen. Verständnisfrage:
  Warum fehlten Suche und Palette vorher, obwohl Ghostty sie von Haus aus hat (`clearDefaultKeybinds`)?
- 2026-11-21: OrcaSlicer 2.5.2 (Python-Plugins) als AppImage-Overlay `modules/meo/orca.nix` (Claude gebaut,
  auf meo-work eingehängt und zur Probe gebaut). **Mini-Aufgabe (Stufe 1–2, Wiederholung vom 12.11.):**
  dieselbe `import`-Zeile selbst in `hosts/meo/host-packages.nix` setzen, `git diff HEAD` lesen,
  `nh os build --hostname meo`, dann `fr`. Verständnisfrage: Warum muss die Paketzeile `orca-slicer`
  weiter unten nicht geändert werden? → Zeile fehlte nach dem ersten `fr` (meo blieb 2.4.2); am 22.11. hat Claude
  sie auf Wunsch («lösch den rest») gesetzt und OrcaStudio entfernt. **Wackelt weiter: Overlay auf beiden Hosts einhängen.**
  Verständnisfrage bleibt offen.
- 2026-11-21: Monobloc-Lampenschirm (SolidCraft, `~/Dokumente/Private/3D-Druck/Monobloc-Lampenschirm`). Claude hat
  gebaut (User: «du kannst loslegen»): Stuhl parametrisch nachgebaut, 4 Lagen × 10 Säulen, Sockelkegel für E27.
  **Mini-Aufgabe (ohne Risiko, offen):** Datei in SolidCraft öffnen, Parameter `slot_w` oder `sock_d` ändern und
  schauen, was mitwandert. Übungsfrage: Warum bricht das Modell bei `layers = 3`, bei `H = 64` aber nicht?
- 2026-11-22: Monobloc-Stuhl identisch in SolidCraft (Mesh in Blender auf 45k Dreiecke vereinfacht, dann umgewandelt;
  Claude allein, User: «mach weiter»). Keine neue Übung; die Mini-Aufgabe vom 21.11. bleibt offen.
- 2026-11-23: Prewarm meldete "Update-Build fehlgeschlagen" (home-manager entfernte
  `programs.wayprompt`, Stylix setzte es noch). Claude: Stylix-Target bedingt abgeschaltet,
  `update-prewarm` haelt kaputte Inputs einzeln zurueck, `fu` uebernimmt die gepruefte Lock.
  Aufgabe an User: mit `fr` aktivieren, danach `cat ~/.cache/nixos-config-prewarm/held-back`
  deuten. Verstaendnisfrage offen: warum bricht ein Update, obwohl die eigene Config
  unveraendert ist?
- 2026-11-23: nvim-Rückfrage «Some flake inputs are not available» = nil-LSP; `autoArchive = true` hat Claude gesetzt
  (User: "mach du das"). User hat selbst `jlcone` aus meo nach meo-work kopiert, aber nur die Paketzeile, nicht
  den Overlay-Import → `undefined variable`. Übung später: Fehler von unten lesen, und «Paket aus Overlay = zwei Zeilen».
- 2026-11-24: Kisten-Trenner EWS (SolidCraft, `~/Dokumente/Technorama_Projekte/kisten-trenner-ews`), Claude hat das
  parametrische Modell gebaut. **Mini-Aufgabe (ohne Risiko, offen):** Datei öffnen, in der Parametertabelle die vier
  `n_…`-Zahlen für eine echte Schublade setzen, `felder_frei` prüfen, Skizze «Laser» als DXF speichern.
  Übungsfrage: Warum verschwindet ein Kistentyp bei `n = 0`, obwohl sein Schnitt-Feature weiter existiert?
  Nachtrag: HTML-Werkzeug für Kollegen gebaut (Claude). yazi-Regel «HTML im `O`-Menü im Browser öffnen» als
  Aufgabe angeboten (Muster stand in `yazi.nix`), User: «kannst du das nicht auch in yazi einfügen» → Claude.
  Später nochmals geben: eine `prepend_rules`-Regel nach Muster selbst ergänzen.
- 2026-11-23: JLCONE auf meo-work zeigte kein Login-Formular. Claude: Ursache per Wegwerf-Profil eingegrenzt (Netz ok,
  gekachelt zu schmal → Formular fehlt), niri-Regel `open-floating` in `niri/rules.nix`, Bump 1.0.69 → 1.0.73.
  Keine Übung (User: "mach du das").
- 2026-11-22: Syncthing-Gerät `ha-green` selbst in `syncthing.nix` eingetragen (Hinweis 3: Gerüst).
  ID/Adresse richtig, aber eine Ebene zu tief (in `meos-oneplus` statt daneben) → Claude korrigiert
  ("mach du"). Üben: verschachtelte Attribut-Sets / welche `};` schliesst was. Sichtbar machen mit
  `nix eval … --apply builtins.attrNames`. HA-Add-on selbst installiert und eingerichtet.
- 2026-11-22: Vivaldi/niri-Fokusklau durch AliExpress-Tab. User hat selbst eingegrenzt: Website-Rechte gesetzt,
  DevTools-Konsole benutzt (Scriptlet-Prüfung, Spion-Snippet), Gegenprobe im privaten Fenster, dann **alle
  Erweiterungen aus und einzeln wieder an** → Bitwarden (Passkey-Abfang fokussiert nach jeder Anfrage). Fix in
  Bitwarden selbst gefunden. Bisektion (halbieren/einzeln zuschalten) sitzt ansatzweise; nächstes Mal ohne Hinweis
  geben. Offen: Verständnisfrage, warum niri mitsprang (xdg-activation).
- 2026-11-22: Projekt «Storren Motoren» (ESPHome-Storensteuerung, `~/Dokumente/Private/Storren-Motoren`). Claude hat
  alles gebaut (Schaltplan, Platine, JLC-Daten, ESPHome-YAML) nach genauer Vorgabe des Users; User hat vier
  Design-Fragen entschieden (PWM ausfallsicher, INA226, 60-V-Wandler, USB-Speisung). Keine Übung gegeben.
  **Angebotene Mini-Aufgabe (optional, Stufe 1):** Projekt in KiCad öffnen, 3D-Ansicht (Alt+3) anschauen und
  `git log --oneline` im Projektordner lesen.
- 2026-11-22: Orca-Absturz beim Slicen untersucht: Ursache Speicher (Orca 44 GB RAM+Swap, kein NVIDIA-/niri-Fehler).
  **Offene Mini-Aufgabe (Stufe 1):** nach einem Slice `journalctl --user -g Consumed | grep -i orca` selbst lesen
  und den Speicherpeak nennen. Monobloc-v6 (gepresster Haufen, eigene MPM-Simulation auf der GPU, Gitter-G-Code):
  Claude allein (User: «mach du einfach»), User hat Design-Entscheide getroffen (Variante 1c/2i, PETG, kein Klumpen).
- 2026-11-26: Charybdis übernimmt nach USB-Abziehen nicht per Funk (meo-work). Claude: Ursache gelesen
  (`bluetoothctl info` → `Paired: no`, `Bonded: no`, bluetoothd-Log «HID Information read failed» alle 30 s,
  kein «Charybdis BT»-Eingabegerät). **Mini-Aufgabe (Stufe 1, Hinweis 2):** Gerät in `bluetoothctl` entfernen
  und neu koppeln, danach in `bluetoothctl info` die Zeile `Bonded` prüfen. **Selbst gelöst mit Hinweis 2** (nur Ziel + `help`), innert weniger Minuten:
  `Bonded: yes`, `Trusted: yes`, «Charybdis BT Keyboard/Mouse» als Eingabegeräte da. Zweites Mal ohne
  Hinweis → «sitzt». Offen: Akkuanzeige meldet 0 %.
- 2026-11-27: Claude-Plugins auf beiden Hosts abgeglichen (Claude, User: «kannst du mal alles hinzufügen»).
  `rtk` und `headroom` kommen neu aus nixpkgs (`core/packages.nix`) statt per cargo/uv. User selbst: Tailscale-SSH-Check
  im Browser bestätigt. Angebotene Aufgabe «Marketplaces + Plugins selbst aktualisieren» nicht gemacht → später
  nochmals geben (`claude plugin --help` lesen, `marketplace update`, `update <plugin>`). Offen für den User:
  SSH-Regel in der Tailscale-Policy von `check` auf `accept` bzw. längere `checkPeriod` stellen.
  Aufgeräumt: eingecheckte Konfliktmarker in dieser Datei entfernt (beide Seiten behalten).
- 2026-11-27: `fu` scheiterte an «stylix.targets.wayprompt.enable … no longer has any effect» (Stylix hat das Target
  entfernt, Platzhalter bleibt). User hat die Fehlerausgabe selbst geholt und eingefügt; Claude hat die Schutzabfrage
  in `home/stylix.nix` um `visible` ergänzt. Verständnisfrage gestellt: Welche Datei und welche Option nennt die
  Fehlermeldung, und was verlangt sie wörtlich?
- 2026-11-28: Auto-Update für Orca/Bambu/JLCONE (`app-update`) von Claude gebaut. Übung an User: nach `fr` selbst `app-update` laufen lassen und Ausgabe deuten; Frage: warum braucht der Rollback in `fu` beide JSON-Dateien?
<<<<<<< Updated upstream
- 2026-12-01: Orca-Druck «Lawn chair» (4 Stühle, PETG mit PLA-Stützen, 0.08 mm) dauerte 25,5 h. Claude hat per
  Orca-CLI Varianten nachgemessen (826 Düsenwechsel + Reinigungsturm = Hauptkosten) und zwei Projektdateien in
  `~/Downloads` gelegt. **Mini-Aufgabe (Stufe 1):** eine Variante öffnen, slicen, Zeit mit Claudes Zahl vergleichen;
  Frage: warum kostet eine Stütze aus anderem Material auf jeder Schicht Zeit?
- 2026-12-01: Projekt «11970.00 Musikalische Antenne» angelegt (Claude), Störung «kein Ton». User hat selbst
  eingegrenzt: Lautsprecher am Pi geht. **Mini-Aufgabe (Stufe 4 vorgezogen, Hinweis 1):** am Pi herausfinden,
  ob MIDI vom Theremin ankommt. Befehle stehen als Rückfall im README des Projekts. Ausgang offen.
<<<<<<< Updated upstream
||||||| Stash base
=======
- 2026-12-05: yazi-Sortierung pro Ordner (Plugin `ordner-sortierung` in
  `modules/upstream/home/yazi/default.nix`, Claude gebaut). Befund: `~/.config/yazi` war schon
  komplett von HM verwaltet, nur `keymap.toml.bak-2026-09-09` lag lose herum.
  Ordner + .bak hat Claude erledigt (User: "mach du"), `fr` macht User. Übung später nachholen.
>>>>>>> Stashed changes
||||||| Stash base
=======
- 2026-12-07: yazi.nvim (`<leader>-`, `<leader>_`) und `yazi-clip` (y kopiert auch ins System-Clipboard) von
  Claude eingebaut (User: «dann installiere es»). Angebotene Übung «Plugin + Keymap selber eintragen» nicht
  gemacht. Später nochmals: Keymap-Eintrag in nixvim nach Vorlage schreiben.
>>>>>>> Stashed changes
- 2026-12-07: Exponat «Fallenlassen» (11953): Zip entpackt, ESP32 ausgelesen, Firmware nach Projekt-Template neu
  geschrieben, Relais zum Messen eingeschaltet (Claude, User: «kannst du …»), ohne Übung. User misst selbst am
  Relais. Später anbieten: neue Firmware selbst mit `mpremote` aufspielen und die `state:`-Zeilen mitlesen.
- 2026-12-08: Technorama, PC «Der digitalisierte Mensch» über den EtCetera-Raspi neu gestartet.
  User hat alles selber im Raspi-Terminal getippt (ping, Portcheck, `grep` in `.bash_history`,
  `ssh … 'sudo reboot'`, `uptime; docker ps`) und den Ping-Unterbruch richtig als Neustart gedeutet.
  Einziger Stolperer: `<user>` wörtlich getippt. Neu gesehen: `ssh host 'befehl'`, `/dev/tcp`, `ssh -J`.
- 2026-12-10: Exponat «Fallenlassen»: User hat selbst einen Optokoppler PC817 eingebaut, gemessen (1,2 V über der
  LED) und nach dem Schema Pin 3/4 getauscht, Relais schaltet. `mpremote` selbst benutzt (REPL, `run`, `cp -r`);
  Stolperer: Pfade bei `cp` vergessen, REPL hielt den Port, mehrzeiliges Einfügen in die REPL, `MPUploadAll` aus
  dem falschen Ordner. Spickzettel zweimal verlangt, sitzt noch nicht. nixvim: `direction` von toggleterm selbst
  geändert, dabei zweimal etwas verloren (`signature = {` gelöscht, Wert leer gelassen), `git diff` vor `fr` nicht
  angeschaut; am Ende «kannst du das schnell machen». Später nochmals: eine Zeile in nixvim ändern und den Diff
  vor `fr` selbst prüfen. `fu` scheiterte an voller Platte und `wayprompt` (beides von Claude behoben).
  Nachtrag: PC817 war zu schwach (User fand es selbst durch Überbrücken von Pin 3/4), nach Schema selbst auf
  BTS117 umgebaut, lief auf Anhieb. Wollte das Relais im Code invertieren; nach dem Mitschnitt der Zustände
  selbst entschieden, es zurückzustellen. Firmware aufräumen und hochladen: Claude («kannst du»).
- 2026-12-11: Exponat «Musikalisches Würfelspiel» (10296): Windows-Programm (.NET) zurückübersetzt und als
  Linux-Fassung neu geschrieben (Python, Qt, FluidSynth; Claude, User: «kannst du … umprogrammieren»), ohne Übung
  am Code. User hat das Zielgerät selbst entschieden (Pi 5 statt Zero, nach Vergleich). **Mini-Aufgabe (Stufe 1,
  zweite Begegnung mit `nix develop` nach dem 05.11.):** im Projektordner `nix develop path:.`, dann
  `python -m wuerfelspiel --fenster`, einmal durchspielen; danach in `einstellungen.ini` das Instrument ändern.
  Verständnisfrage: Warum findet `python` das Paket PySide6 nur innerhalb von `nix develop`?
  Nachtrag: selbst gestartet; Stolperer: drei Zeilen auf einmal eingefügt, `nix develop` öffnet eine neue Shell
  und `python …` wartete in der alten (erklärt, `-c` gezeigt). SD-Karte für Pi 3B hat Claude vorbereitet («kannst du»).
  Später: Entscheid für den Exponat-PC mit Linux Mint; Installationsstick hat Claude gebaut und in virtuellen
  Maschinen geprüft. Offene Mini-Aufgabe (Stufe 1, «Gerätenamen aus `lsblk` ablesen» wackelt seit 27.10.): Abbild
  selbst mit `sudo dd` auf den Stick schreiben, Gerät vorher mit `lsblk` bestimmen.
  Erledigt 14.12.: `lsblk` selbst gelesen, `sudo dd` und `cmp` selbst getippt (Befehl vorgegeben, Hinweis 3). Falle
  gelernt: `if=~/…` ersetzt zsh nicht, `$HOME` schon.
  Am Exponat-PC selbst vom Stick installiert; Touch-Fehlersuche mitgemacht (gezählte Tipps gegen Controller-Mitschnitt),
  eigene Vermutung «Folie abgenutzt» war richtig.
- 2026-12-11: Zweite SSD (980 PRO) in meo-work eingebaut (User, inkl. Slot-Prüfung: Slot 1 nur 2242).
  Gute Rückfrage vom User: «ist Aufwand/Risiko mit zwei Platten nicht kleiner?» — stimmte, Plan geändert.
  Formatieren und Umzug von `/home` hat Claude per Skript gemacht («mach du», wollte nichts falsch machen);
  User hat nur `sudo bash …` gestartet. Übung «Gerätenamen aus `lsblk` ablesen» bleibt offen.
- 2026-12-11 (Nachtrag): Umbau fertig. User hat GParted vom Live-Stick selbst bedient (Partition gelöscht,
  zwei verschoben, nach schriftlicher Anleitung auf dem Handy); nur das Vergrössern nach rechts fehlte.
  Gute Gegenfragen: «warum nicht über die zweite Platte booten?» und «schadet Verschieben der SSD?».
- 2026-12-15: scrcpy (Handy-Apps als Fenster). User hat Wireless Debugging am Handy selbst eingeschaltet und
  den Rechner erlaubt; richtige Vermutung «das Handy ist ja schon über Tailscale drin». Paket eintragen und
  Modul `handy-apps.nix` hat Claude gemacht («mach du»). Verständnisfrage «warum reicht `nix shell` zum
  Testen?» blieb unbeantwortet → nächstes Mal nochmals stellen.
- 2026-12-17: PdfCraft ruckelt beim Scrollen mit der Charybdis (meo-work). Claude: Ursache im Quelltext
  eingegrenzt (Hi-Res-Scroll trifft die Mausrad-Glättung, Faktor bis 6×). **Mini-Aufgabe (Stufe 1, Gegenprobe
  mit einer Variablen):** in PdfCraft Preferences ▸ Animation effects auf «Off» stellen und mit Kugel und
  Trackpad vergleichen. Gemacht (18.12.): ruckelt weiter, auch per USB → zwei Hypothesen von Claude widerlegt.
  User hat zweimal mit `wev` mitgemessen (Kugel/Trackpad) und das Ruckeln als «springt in Stufen» beschrieben.
  Ursache danach im Code gefunden: PdfCraft (winit/SCTK) spricht nur wl_seat v7, niri meldet Hi-Res-Schritte
  dann als ganze Rasten → 100-Punkte-Sprünge zwischen feinen Schritten. Lehre für Claude: zuerst messen.
- 2026-12-23: Media Widget v0.5.0–0.5.3, Store-Einreichung. User hat selbst: Konten bei Codeberg, GitLab
  und Liberapay angelegt (inkl. PayPal-Anbindung), die IzzyOnDroid-Anfrage auf Codeberg ausgefüllt und
  abgeschickt, und `glab auth login` im eigenen Terminal gemacht (bewusst nicht im Chat, wegen Token).
  Rest «mach du» (Code, Releases, F-Droid-MR per glab). Gute Rückfrage: «kann man Uploads automatisieren?»
  → führte zum Verzicht auf Uptodown/APKPure. Keine Übung im engeren Sinn.
- 2026-12-23: Gridfinity-Projekt (`~/Dokumente/Private/gridfinity`), Box + Trennkarten in SolidCraft von
  Claude gebaut. **Offene Übung (Stufe 1):** in `karten.sc` den Parameter `Text_3` ändern und die Karte
  neu exportieren (GUI oder `solidcraft-cli run --in karten.sc --param …`). Hinweisstufe 1 gegeben.
- 2026-12-23/24: Medienserver (Jellyfin, Seerr, Sonarr/Radarr/Prowlarr, Decypharr, Audiobookshelf;
  `modules/meo/jellyfin.nix`, `medien-anfragen.nix`) von Claude gebaut (User: «mach du»). User selbst:
  mehrmals `fr`, Weboberflächen-Assistenten (Jellyfin, Decypharr, Seerr) nach Anleitung, Eweka-Abo.
  Wackelt weiter: Platzhalter/Geheimnisse – generiertes Passwort ging verloren (nicht in Bitwarden gespeichert).
  Gelernt nebenbei: Store-Paket ≠ Befehl im PATH (`environment.systemPackages`), UID statt Name bei Rechten.
  **Offene Übung (Stufe 1–2):** in `medien-anfragen.nix` den Wert `nurLokal` lesen und erklären, welche
  drei Dienste ihn nutzen und was `auth.method = "External"` bewirkt.
- 2026-12-24 Gridfinity: Kippkarten durch Klick-Trenner mit Schild ersetzt (`gen_teiler.py`), von Claude gebaut.
  User selbst: Entwurfsidee (Schild oben, Pfeil, Raster). Übung vom 23.12. (Text in SolidCraft ändern) noch offen,
  jetzt in `teiler.sc`: `Text_3` ändern, Pfeil ▲ gegen ▼ tauschen, neu exportieren.
- 2026-12-27: «Laptop startet im Standby neu» (meo). Claude: Logs gelesen – kein Neustart, sondern OOM-Kill von
  niri (Sitzung weg → Login). Grafikspeicher von niri wächst bei zugeklapptem Deckel + Sperre um ~1 GB/min.
  **User selbst:** Deckel-Test (3 min zu, wieder auf) während Claudes Mitschnitt; Hinweis auf die letzte Nacht kam
  von ihm. Ursache: gesperrt + eDP-1 abgemeldet + Monitore aus; Fix `lockScreenPowerOffMonitorsOnLock = false`,
  Videos aus dem Wallpaper-Ordner gefiltert, Einbrennschutz `niri/lock-panel-off.nix` (Claude, User: «mach das so»).
  User: dreimal `fr`, Abschlusstest am Deckel (5 min zu, Speicher flach). Später als Übung
  (Stufe 4): `journalctl -k -b -1 | grep "Out of memory"` selbst lesen.
- 2026-12-28: Nachtrag zum 27.12.: der Fix hielt nicht (zwei weitere OOM-Kills). Eigentliche Ursache ist ein
  bekannter Fehler in niri 26.04 (räumt Bildpuffer nur nach einem gezeichneten Bild auf; Monitore aus = nie).
  Claude: Overlay `modules/meo/niri-leak-fix.nix` mit zwei Patches, `lock-panel-off.nix` vereinfacht.
  **User selbst:** `fr`, Reboot aus eigenem Verdacht («Config noch nicht aktiv») – der Verdacht stimmte: `fr`
  startet niri nicht neu. Hinweis, dass er den externen Monitor nachts selbst abstellt, hat den Fehler im Dienst
  erklärt. Merkpunkt für später: `readlink /proc/$(pgrep -x niri)/exe` zeigt, welches Programm wirklich läuft.
