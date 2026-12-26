#!/usr/bin/env python3
"""Füllt Jellyfin-Sammlungen aus Seerr-Listen (Trends, beliebt pro Streamingdienst).

Das Plugin «Collection Sections» zeigt diese Sammlungen als Reihen auf der
Startseite. Eine Sammlung kann nur Titel enthalten, die Jellyfin kennt: echte
Filme/Serien und die Platzhalter von JellyBridge. Alles andere wird übersprungen.

Schlüssel kommen zur Laufzeit aus den Diensten selbst (Repo ist öffentlich):
  Seerr    -> settings.json (.main.apiKey)
  Jellyfin -> jellyfin.db, Tabelle ApiKeys (Name = JELLYFIN_KEY_NAME)
Zum Testen lassen sich beide über Umgebungsvariablen ersetzen (siehe unten).
"""

import json
import os
import sqlite3
import sys
import urllib.error
import urllib.parse
import urllib.request

JELLYFIN = os.environ.get("REIHEN_JELLYFIN_URL", "http://127.0.0.1:8096")
SEERR = os.environ.get("REIHEN_SEERR_URL", "http://127.0.0.1:5055/api/v1")
SEERR_SETTINGS = "/var/lib/jellyseerr/config/settings.json"
JELLYFIN_DB = "/var/lib/jellyfin/data/jellyfin.db"
JELLYFIN_KEY_NAME = os.environ.get("REIHEN_JELLYFIN_KEY_NAME", "claude")
BRIDGE_DIR = "/var/lib/jellyfin/JellyBridge/"
PRO_REIHE = 20
# TMDB-Genres, die keine Netflix-artige Reihe füllen sollen:
# News, Reality, Soap, Talk.
OHNE_GENRES = {10763, 10764, 10766, 10767}

# Dienst -> (TMDB-Anbieternummer, Region). Muss zur NetworkMap von JellyBridge
# passen, sonst fragt das Skript andere Titel ab, als dort als Platzhalter liegen.
DIENSTE = {
    "Netflix": (8, "US"),
    "Disney+": (337, "US"),
    "Prime Video": (9, "US"),
    "Apple TV+": (350, "US"),
    "HBO Max": (1899, "US"),
    "Crunchyroll": (283, "CH"),
}
# Gleiche Filter wie JellyBridge (Bewertung ab 6, mindestens 200 Stimmen).
FILTER = {"sortBy": "popularity.desc", "voteAverageGte": "6", "voteCountGte": "200"}
# (Name der Sammlung, Liste von (Seerr-Pfad, Parameter))
REIHEN = [
    ("Trends der Woche", [("/discover/trending", {})]),
] + [
    (
        f"Beliebt auf {name}",
        [
            (pfad, {"watchProviders": nr, "watchRegion": region, **FILTER})
            for pfad in ("/discover/movies", "/discover/tv")
        ],
    )
    for name, (nr, region) in DIENSTE.items()
]


def seerr_kopf():
    # Test: REIHEN_SEERR_HEADER="Name: Wert" ersetzt den Schlüssel aus der Datei.
    roh = os.environ.get("REIHEN_SEERR_HEADER")
    if roh:
        name, wert = roh.split(":", 1)
        return {name.strip(): wert.strip()}
    with open(SEERR_SETTINGS, encoding="utf-8") as f:
        return {"X-Api-Key": json.load(f)["main"]["apiKey"]}


def jellyfin_schluessel():
    if os.environ.get("REIHEN_JELLYFIN_KEY"):
        return os.environ["REIHEN_JELLYFIN_KEY"]
    db = sqlite3.connect(f"file:{JELLYFIN_DB}?mode=ro", uri=True)
    try:
        zeile = db.execute(
            "SELECT AccessToken FROM ApiKeys WHERE Name = ? LIMIT 1",
            (JELLYFIN_KEY_NAME,),
        ).fetchone()
    finally:
        db.close()
    if not zeile:
        sys.exit(f"Kein Jellyfin-API-Schlüssel namens «{JELLYFIN_KEY_NAME}» gefunden.")
    return zeile[0]


def http(methode, url, kopf, erwartet_json=True):
    anfrage = urllib.request.Request(url, method=methode, headers=kopf)
    if methode != "GET":
        anfrage.data = b""
    with urllib.request.urlopen(anfrage, timeout=60) as antwort:
        daten = antwort.read()
    return json.loads(daten) if erwartet_json and daten else None


def seerr_liste(kopf, pfad, parameter):
    """Erste drei Seiten einer Seerr-Liste, in Seerr-Reihenfolge.

    Kein `language`-Parameter: bei Seerr filtert er auf die Originalsprache.
    """
    treffer = []
    for seite in (1, 2, 3):
        query = urllib.parse.urlencode({"page": seite, **parameter})
        daten = http("GET", f"{SEERR}{pfad}?{query}", kopf)
        treffer += daten.get("results", [])
        if seite >= daten.get("totalPages", 1):
            break
    return treffer


def main():
    s_kopf = seerr_kopf()
    j_kopf = {
        "Authorization": f'MediaBrowser Token="{jellyfin_schluessel()}"',
        "Content-Type": "application/json",
    }

    def jf(methode, pfad, **parameter):
        query = urllib.parse.urlencode(parameter)
        return http(methode, f"{JELLYFIN}{pfad}?{query}", j_kopf, methode == "GET" or pfad == "/Collections")

    benutzer = next(b for b in jf("GET", "/Users") if b["Policy"]["IsAdministrator"])["Id"]

    # (Art, TMDB-Nummer) -> Jellyfin-Id. Echte Titel schlagen Platzhalter.
    kennt = {}
    alle = jf(
        "GET", "/Items", userId=benutzer, Recursive="true",
        IncludeItemTypes="Movie,Series", Fields="ProviderIds,Path",
    )["Items"]
    for titel in alle:
        tmdb = (titel.get("ProviderIds") or {}).get("Tmdb")
        if not tmdb:
            continue
        schluessel = ("movie" if titel["Type"] == "Movie" else "tv", str(tmdb))
        platzhalter = (titel.get("Path") or "").startswith(BRIDGE_DIR)
        if schluessel not in kennt or not platzhalter:
            kennt[schluessel] = titel["Id"]

    sammlungen = {
        s["Name"]: s["Id"]
        for s in jf("GET", "/Items", userId=benutzer, Recursive="true", IncludeItemTypes="BoxSet")["Items"]
    }

    for name, quellen in REIHEN:
        kandidaten = []
        for pfad, parameter in quellen:
            kandidaten += seerr_liste(s_kopf, pfad, parameter)
        # Mehrere Quellen (Filme + Serien) nach Beliebtheit mischen.
        if len(quellen) > 1:
            kandidaten.sort(key=lambda t: t.get("popularity", 0), reverse=True)

        soll = []
        for t in kandidaten:
            if t.get("mediaType") not in ("movie", "tv"):
                continue
            if OHNE_GENRES & set(t.get("genreIds") or []):
                continue
            jid = kennt.get((t["mediaType"], str(t["id"])))
            if jid and jid not in soll:
                soll.append(jid)
            if len(soll) >= PRO_REIHE:
                break

        if not soll:
            print(f"{name}: kein bekannter Titel, übersprungen")
            continue

        if name not in sammlungen:
            neu = jf("POST", "/Collections", name=name, ids=",".join(soll))
            sammlungen[name] = neu["Id"]
            print(f"{name}: angelegt mit {len(soll)} Titeln")
            continue

        cid = sammlungen[name]
        ist = [t["Id"] for t in jf("GET", "/Items", userId=benutzer, ParentId=cid)["Items"]]
        weg = [i for i in ist if i not in soll]
        dazu = [i for i in soll if i not in ist]
        if weg:
            jf("DELETE", f"/Collections/{cid}/Items", ids=",".join(weg))
        if dazu:
            jf("POST", f"/Collections/{cid}/Items", ids=",".join(dazu))
        print(f"{name}: {len(soll)} Titel (+{len(dazu)} −{len(weg)})")


if __name__ == "__main__":
    try:
        main()
    except urllib.error.HTTPError as fehler:
        sys.exit(f"HTTP {fehler.code} bei {fehler.url.split('?')[0]}")
