#!/usr/bin/env python3
"""Lauscht auf Meldungen von Sonarr/Radarr und stösst danach Jellyfin und Seerr an.

Ohne das dauert es nach einem Import bis zu fünf Minuten, bis Seerr den Titel
als «verfügbar» führt, und manchmal liest Jellyfin den neuen Ordner gar nicht
ein (One Piece, 26.12.2026).

Ablauf pro Meldung (Sonarr/Radarr: Einstellungen -> Connect -> Webhook):
  1. RUHE Sekunden warten, ob noch mehr kommt (eine Staffel = viele Meldungen).
  2. Jellyfin: betroffene Bibliothek (Filme/Serien) neu einlesen.
  3. Seerr: Abgleich mit Jellyfin starten, zweimal (Jellyfin braucht eine Weile).
     Nach einer Löschmeldung zusätzlich den Verfügbarkeits-Abgleich, damit der
     Titel wieder anforderbar wird.

Der Inhalt der Meldung wird nur für «Film oder Serie?» und «gelöscht?» gelesen.
Schlüssel kommen zur Laufzeit aus den Diensten selbst (Repo ist öffentlich),
gleich wie in medien-reihen.py. Sie werden bei jedem Lauf neu gelesen, ein
erneuerter Schlüssel braucht also keinen Neustart.
"""

import json
import os
import sqlite3
import sys
import threading
import time
import urllib.error
import urllib.request
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

PORT = int(os.environ.get("IMPORT_PORT", "8097"))
JELLYFIN = os.environ.get("IMPORT_JELLYFIN_URL", "http://127.0.0.1:8096")
SEERR = os.environ.get("IMPORT_SEERR_URL", "http://127.0.0.1:5055/api/v1")
SEERR_SETTINGS = "/var/lib/jellyseerr/config/settings.json"
JELLYFIN_DB = "/var/lib/jellyfin/data/jellyfin.db"
JELLYFIN_KEY_NAME = os.environ.get("IMPORT_JELLYFIN_KEY_NAME", "claude")
MEDIEN = "/srv/medien/"
RUHE = 8
# Sekunden nach dem Jellyfin-Anstoss, zu denen Seerr abgleicht.
SEERR_NACH = (30, 120)
# Jellyfin-Bibliotheksart -> Feld in der Meldung.
ARTEN = {"tvshows": "series", "movies": "movie"}


def log(text):
    print(text, file=sys.stderr, flush=True)


def seerr_kopf():
    with open(SEERR_SETTINGS, encoding="utf-8") as f:
        return {"X-Api-Key": json.load(f)["main"]["apiKey"]}


def jellyfin_kopf():
    schluessel = os.environ.get("IMPORT_JELLYFIN_KEY")
    if not schluessel:
        db = sqlite3.connect(f"file:{JELLYFIN_DB}?mode=ro", uri=True)
        try:
            zeile = db.execute(
                "SELECT AccessToken FROM ApiKeys WHERE Name = ? LIMIT 1",
                (JELLYFIN_KEY_NAME,),
            ).fetchone()
        finally:
            db.close()
        if not zeile:
            raise RuntimeError(f"kein Jellyfin-API-Schlüssel namens «{JELLYFIN_KEY_NAME}»")
        schluessel = zeile[0]
    return {"Authorization": f'MediaBrowser Token="{schluessel}"'}


def http(methode, url, kopf):
    anfrage = urllib.request.Request(url, method=methode, headers=kopf)
    if methode != "GET":
        anfrage.data = b""
    with urllib.request.urlopen(anfrage, timeout=30) as antwort:
        daten = antwort.read()
    return json.loads(daten) if methode == "GET" and daten else None


def versuch(was, aktion):
    """Ein Fehler in einem Schritt darf die anderen nicht aufhalten."""
    try:
        aktion()
        log(f"{was}: ok")
    except urllib.error.HTTPError as fehler:
        log(f"{was}: HTTP {fehler.code}")
    except Exception as fehler:  # noqa: BLE001 - Dienst soll weiterlaufen
        log(f"{was}: {type(fehler).__name__}: {fehler}")


def jellyfin_einlesen(felder):
    kopf = jellyfin_kopf()
    for ordner in http("GET", f"{JELLYFIN}/Library/VirtualFolders", kopf):
        feld = ARTEN.get(ordner.get("CollectionType"))
        if not feld or feld not in felder:
            continue
        if not any(ort.startswith(MEDIEN) for ort in ordner.get("Locations", [])):
            continue
        http(
            "POST",
            f"{JELLYFIN}/Items/{ordner['ItemId']}/Refresh?Recursive=true"
            "&MetadataRefreshMode=Default&ImageRefreshMode=Default",
            kopf,
        )
        log(f"Jellyfin: «{ordner['Name']}» wird eingelesen")


def seerr_abgleich(auch_geloeschtes):
    kopf = seerr_kopf()
    jobs = ["jellyfin-recently-added-scan"]
    if auch_geloeschtes:
        jobs.append("availability-sync")
    for job in jobs:
        http("POST", f"{SEERR}/settings/jobs/{job}/run", kopf)


class Sammler:
    """Fasst Meldungen zusammen, die kurz nacheinander kommen."""

    def __init__(self):
        self.schloss = threading.Lock()
        self.faellig = None
        self.felder = set()
        self.geloescht = False

    def melden(self, felder, geloescht):
        with self.schloss:
            self.felder |= felder
            self.geloescht = self.geloescht or geloescht
            self.faellig = time.monotonic() + RUHE

    def lauf(self):
        while True:
            time.sleep(1)
            with self.schloss:
                if self.faellig is None or time.monotonic() < self.faellig:
                    continue
                felder, geloescht = self.felder, self.geloescht
                self.faellig, self.felder, self.geloescht = None, set(), False
            versuch("Jellyfin einlesen", lambda: jellyfin_einlesen(felder))
            for sekunden in SEERR_NACH:
                threading.Timer(
                    sekunden,
                    versuch,
                    (f"Seerr-Abgleich (+{sekunden} s)", lambda: seerr_abgleich(geloescht)),
                ).start()


SAMMLER = Sammler()


class Anfrage(BaseHTTPRequestHandler):
    def antworten(self, text):
        daten = text.encode()
        self.send_response(200)
        self.send_header("Content-Type", "text/plain; charset=utf-8")
        self.send_header("Content-Length", str(len(daten)))
        self.end_headers()
        self.wfile.write(daten)

    def do_GET(self):  # noqa: N802 - Name von http.server vorgegeben
        self.antworten("medien-import\n")

    def do_POST(self):  # noqa: N802
        laenge = min(int(self.headers.get("Content-Length") or 0), 1_000_000)
        try:
            meldung = json.loads(self.rfile.read(laenge) or b"{}")
        except ValueError:
            meldung = {}
        if not isinstance(meldung, dict):
            meldung = {}
        ereignis = str(meldung.get("eventType", ""))[:40]
        # Testmeldung oder Unbekanntes: beide Bibliotheken.
        felder = {f for f in ARTEN.values() if f in meldung} or set(ARTEN.values())
        if ereignis == "Test":
            log("Testmeldung erhalten")
        else:
            log(f"Meldung «{ereignis}» für {', '.join(sorted(felder))}")
            SAMMLER.melden(felder, "Delete" in ereignis)
        self.antworten("ok\n")

    def log_message(self, *_):
        pass


def main():
    threading.Thread(target=SAMMLER.lauf, daemon=True).start()
    server = ThreadingHTTPServer(("127.0.0.1", PORT), Anfrage)
    log(f"lauscht auf 127.0.0.1:{PORT}")
    server.serve_forever()


if __name__ == "__main__":
    main()
