# Easy – Garmin Watchface

Stunden groß und weiß, darunter die Minuten mit Farbverlauf in der gewählten Farbe, ein Feld über
und eins unter der Uhrzeit, dazu ein Schritte-Ring am Rand (Schritte ÷ Tagesziel, in Minutenfarbe).

## Einstellungen
Direkt auf der Uhr: UP gedrückt halten → Watchface → Easy → Anpassen.
Oder in der Garmin-Connect-App (nur bei Installation über den Connect IQ Store).

| Einstellung | Optionen |
|---|---|
| Feld über / unter der Uhrzeit | Keins, Datum, Wochentag + Datum, Herzfrequenz, Schritte, Akku, Kalorien, Distanz, Stockwerke, Body Battery, Stress, Temperatur, Intensitätsminuten (Woche), Benachrichtigungen |
| Farbe Minuten und Ring | Pink, Rot, Orange, Gelb, Grün, Türkis, Blau, Lila, Weiß, Mint, Eigene Farbe (Hex) |
| Eigene Farbe (Hex) | z. B. `FF1493` – gilt nur bei „Eigene Farbe“, nur in der Connect-App einstellbar |
| Schritte-Ring anzeigen | an/aus |
| Symbole anzeigen | an/aus (Herz, Akku) |

Standard: oben Datum, unten Herzfrequenz, Pink – wie auf dem Foto.

## Bauen und Installieren
1. [Connect IQ SDK Manager](https://developer.garmin.com/connect-iq/sdk/) installieren, aktuelles SDK + Geräte (z. B. Forerunner 265) herunterladen.
2. VS Code + Erweiterung **Monkey C** installieren, dann `Monkey C: Generate a Developer Key`.
3. Den Ordner `easy` in VS Code öffnen, `F5` / „Run App“ → startet im Simulator. Im Simulator unter
   *File → Edit Persistent Storage → Edit Application.Properties* lassen sich die Einstellungen testen.
4. Auf die Uhr: `Monkey C: Build for Device` → die `.prg` per USB nach `GARMIN/APPS/` kopieren.
   (Einstellungen in der Connect-App gibt es erst, wenn es über den Connect IQ Store – auch als
   Beta/privat – installiert ist. Bei Sideload: Standardwerte in `resources/settings/properties.xml` ändern.)

## Geräte
In `manifest.xml` sind fr165, fr165m, fr265, fr265s, fr965, venu3, venu3s und vivoactive5 eingetragen.
Andere runde Uhren über „Monkey C: Edit Products“ ergänzen.

## Dateien
- `source/EasyView.mc` – Zeichnen, Datenfelder, Ring, Always-On-Modus
- `source/EasySettings.mc` – Einstellungsmenü auf der Uhr
- `source/EasyApp.mc` – App-Einstieg, lädt Einstellungen neu
- `resources/settings/` – Einstellungen und Standardwerte
- `resources/fonts/`, `resources-round-*/fonts/` – Ziffern der Uhrzeit je Displaygröße (aus Kumbh Sans, Lizenz: `OFL.txt`)
- `resources/strings/`, `resources-deu/strings/` – Texte Englisch/Deutsch
