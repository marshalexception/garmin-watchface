# Garmin Watchfaces

Sammlung eigener Watchfaces für Garmin-Uhren (Monkey C / Connect IQ).
Jedes Design liegt als eigenständiges Projekt in einem eigenen Unterordner.

| Watchface | Ordner | Beschreibung |
|---|---|---|
| [Easy](#easy) | `easy/` | Große Uhrzeit mit Farbverlauf, zwei Datenfelder, Schritte-Ring |

## Bauen und Installieren
1. [Connect IQ SDK Manager](https://developer.garmin.com/connect-iq/sdk/) installieren, aktuelles SDK + Geräte (z. B. Forerunner 265) herunterladen.
2. VS Code + Erweiterung **Monkey C** installieren, dann `Monkey C: Generate a Developer Key`.
3. Den Ordner des Watchfaces (z. B. `easy`) in VS Code öffnen, `F5` / „Run App“ → startet im Simulator. Im Simulator unter
   *File → Edit Persistent Storage → Edit Application.Properties* lassen sich die Einstellungen testen.
4. Auf die Uhr: `Monkey C: Build for Device`, als Ausgabeordner den Root-Ordner dieses Repos wählen. Die Datei heißt
   automatisch wie der Watchface-Ordner (`easy` → `easy.prg`). Diese `.prg` per USB nach `GARMIN/APPS/` kopieren.
   (Einstellungen in der Connect-App gibt es erst, wenn es über den Connect IQ Store – auch als
   Beta/privat – installiert ist. Bei Sideload: Standardwerte in `resources/settings/properties.xml` ändern.)

## Geräte
Die unterstützten Uhren stehen in der `manifest.xml` des jeweiligen Watchfaces.
Weitere über „Monkey C: Edit Products“ ergänzen.

## Aufbau eines Watchface-Ordners
- `manifest.xml`, `monkey.jungle` – App-Manifest (Geräte, Berechtigungen, Sprachen) und Build-Konfiguration
- `source/` – Monkey-C-Code
- `resources/` – Einstellungen, Schriften, Grafiken, Texte
- `resources-<Sprache>/`, `resources-round-<Größe>/` – Varianten je Sprache bzw. Displaygröße

## Watchfaces

### Easy

Stunden groß und weiß, darunter die Minuten mit Farbverlauf in der gewählten Farbe, ein Feld über
und eins unter der Uhrzeit, dazu ein Schritte-Ring am Rand (Schritte ÷ Tagesziel, in Minutenfarbe).

**Geräte:** fr165, fr165m, fr265, fr265s, fr965, venu3, venu3s und vivoactive5 (runde AMOLED-Uhren).

**Einstellungen:** Direkt auf der Uhr: UP gedrückt halten → Watchface → Easy → Anpassen.
Oder in der Garmin-Connect-App (nur bei Installation über den Connect IQ Store).

| Einstellung | Optionen |
|---|---|
| Feld über / unter der Uhrzeit | Keins, Datum, Wochentag + Datum, Herzfrequenz, Schritte, Akku, Kalorien, Distanz, Stockwerke, Body Battery, Stress, Temperatur, Intensitätsminuten (Woche), Benachrichtigungen |
| Farbe Minuten und Ring | Pink, Rot, Orange, Gelb, Grün, Türkis, Blau, Lila, Weiß, Mint, Eigene Farbe (Hex) |
| Eigene Farbe (Hex) | z. B. `FF1493` – gilt nur bei „Eigene Farbe“, nur in der Connect-App einstellbar |
| Schritte-Ring anzeigen | an/aus |
| Symbole anzeigen | an/aus (Herz, Akku) |

Standard: oben Datum, unten Herzfrequenz, Pink – wie auf dem Foto.

**Dateien** (in `easy/`):
- `source/EasyView.mc` – Zeichnen, Datenfelder, Ring, Always-On-Modus
- `source/EasySettings.mc` – Einstellungsmenü auf der Uhr
- `source/EasyApp.mc` – App-Einstieg, lädt Einstellungen neu
- `resources/settings/` – Einstellungen und Standardwerte
- `resources/fonts/`, `resources-round-*/fonts/` – Ziffern der Uhrzeit je Displaygröße (aus Kumbh Sans, Lizenz: `resources/fonts/OFL.txt`)
- `resources/strings/`, `resources-deu/strings/` – Texte Englisch/Deutsch
