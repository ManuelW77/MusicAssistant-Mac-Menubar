# MusicAssistant-Mac-Menubar

[![ko-fi](https://ko-fi.com/img/githubbutton_sm.svg)](https://ko-fi.com/X8X51V6SLP)

🇬🇧 [English](README.md) · [Datenschutzerklärung](PRIVACY.de.md) · [EULA](EULA.de.md)

Natives macOS-Menüleisten-Tool für [Music Assistant](https://www.music-assistant.io/) (MA). Steuere deinen aktuell laufenden Player direkt aus der Menüleiste — Cover, Titel/Künstler, Transport-Controls, Lautstärke, Favoriten, Radio, Smart Crossfade, Playlists und eine vollwertige Suche — ohne die MA-Web-UI oder eine Companion-App öffnen zu müssen.

<img src="Screenshots/SCR-20260809-jpjt.png" alt="Menüleisten-Popover" width="260">

## Funktionen

- Icon in der Menüleiste, Klick öffnet ein Popover mit Cover (inkl. Fortschrittsbalken), Titel/Künstler und Transport-Controls (⏮ ⏯ ⏭) sowie einem Lautstärkeregler.
- Steuerung eines aktiven Players, wechselbar über einen Picker im Popover.
- Aktuellen Titel als Favorit markieren, Radio-Wiedergabe mit ähnlichen Titeln starten, Smart Crossfade pro Player ein-/ausschalten.
- Aktuellen Titel per Klick zu einer vorhandenen oder neu anzulegenden MA-Playlist hinzufügen.
- Eigenes Such-Fenster für Titel, Alben, Playlists und Interpreten, inkl. Provider-Filter und Playlist-Übersicht.
- Alle Icon-Buttons haben Tooltips (Mouseover), die erklären, was sie tun.
- Rechtsklick auf das Icon öffnet ein Menü mit „Einstellungen…" und „Beenden".
- Settings-Dialog zum Einstellen von Server-URL, Access-Token, einer Whitelist der wählbaren MA-Player, „Bei Anmeldung starten" sowie der App-Sprache.
- Mehrsprachig (Deutsch/Englisch): folgt automatisch der Systemsprache (Fallback Englisch), in den Einstellungen manuell überschreibbar.
- Automatischer Reconnect mit Backoff, Live-Updates über die MA-WebSocket-Events (kein Polling), Verbindungsstatus-Anzeige im Popover.
- Automatische Prüfung auf neue Versionen (GitHub Releases).
- Reine Menüleisten-App ohne Dock-Icon (`LSUIElement`).

## Suche

Klick auf das Lupen-Icon im Popover öffnet ein eigenes Such-Fenster: durchsucht Titel, Alben, Playlists und Interpreten gleichzeitig, mit Typ-Filtern und einem Provider-Filter.

<img src="Screenshots/SCR-20260809-kbjk.png" alt="Such-Fenster" width="480">

Der zweite Tab listet alle Playlists der eigenen Bibliothek direkt auf, ohne eine Suchanfrage eingeben zu müssen.

<img src="Screenshots/SCR-20260809-kblk.png" alt="Such-Fenster – Playlists-Tab" width="480">

## Konfiguration

Beim ersten Start über Rechtsklick auf das Menüleisten-Icon → „Einstellungen…":

1. **Tab „Allgemein"**: optional „Bei Anmeldung starten" aktivieren (nutzt `SMAppService.mainApp` — funktioniert nur aus einem echten `.app`-Bundle, nicht aus dem rohen Debug-Build). App-Sprache wählen (Systemsprache / Deutsch / English). Zeigt außerdem aktuelle Version, Entwickler und GitHub-Link, und prüft beim Öffnen automatisch (sowie über „Nach Updates suchen") gegen die GitHub-Releases-API, ob eine neuere Version verfügbar ist.

   <img src="Screenshots/SCR-20260809-jpnk.png" alt="Einstellungen – Allgemein" width="360">

2. **Tab „Server"**: Server-Basis-URL (z.B. `https://music.example.org`) und Access-Token eintragen, mit „Verbindung testen" prüfen, dann „Speichern".

   <img src="Screenshots/SCR-20260809-jppf.png" alt="Einstellungen – Server" width="360">

3. **Tab „Player"**: Aus den vom Server gemeldeten Playern die gewünschten für den Popover-Picker aktivieren.

   <img src="Screenshots/SCR-20260809-jpwr.png" alt="Einstellungen – Player" width="360">

Server-URL, Access-Token, Player-Whitelist und Sprache liegen in `UserDefaults` (bewusst nicht in der Keychain — der dafür beim allerersten Speichern unvermeidbare "App möchte auf deinen Schlüsselbund zugreifen"-Dialog wurde zugunsten einer reibungslosen Ersteinrichtung vermieden; der Token liegt dadurch unverschlüsselt auf der Platte).

## Updates

Die App prüft automatisch alle 24 Stunden sowie einmal beim Start gegen die GitHub-Releases-API, ob eine neue Version verfügbar ist, zusätzlich auf Wunsch über den Button „Nach Updates suchen“ in Einstellungen → Allgemein. Wird eine neuere Version gefunden, gibt es dafür eine native macOS-Benachrichtigung (Klick darauf öffnet direkt die Einstellungen), zusätzlich erscheint dort weiterhin ein Link „Version X.Y.Z verfügbar“ — benachrichtigt wird nur einmal pro Version, nicht bei jedem Hintergrund-Check erneut. Die App lädt oder installiert nie von sich aus etwas.

## Voraussetzungen

- macOS 26+ (Liquid-Glass-UI)
- Xcode mit swift-tools-version 6.2+
- Ein laufender Music-Assistant-Server sowie ein Long-Lived Access Token (MA-Web-UI → Profil → Access Tokens)

## Projektstruktur

```
Shared/            SPM-Library "MAMenubarLib": WebSocket-Client, Datenmodelle,
                    Settings-Speicher, Lokalisierung, AppState-Orchestrator
App/                SwiftUI-App (MenuBarExtra-Popover + Settings-Dialog)
Tools/VerifyConnection/  CLI zur Protokollverifikation gegen einen echten Server
MAMenubarTests/     Unit-Tests für Shared/
```

Es gibt bewusst kein `.xcodeproj` — das Projekt ist ein reines Swift Package. Xcode kann `Package.swift` direkt öffnen und daraus bauen/debuggen.

## Bauen & Starten

### Mit Xcode (empfohlen für Entwicklung)

```
open Package.swift
```

Im Schema-Dropdown **„MAMenubar"** auswählen (nicht `VerifyConnection` oder `MAMenubarTests`) und ⌘R. Da `LSUIElement = YES` gesetzt ist, öffnet sich kein Fenster — die App erscheint nur als Icon in der Menüleiste.

### Mit der Kommandozeile

```
make build   # swift build (Debug)
make test    # swift test
make run     # Debug-Build, ad-hoc/zertifikatssigniert, direkt starten
```

### Fertiges `.app`-Bundle bauen

```
make app
```

Baut Release-optimiert und erzeugt ein doppelklickbares Bundle unter `dist/MA Menubar.app`, das sich z.B. nach `/Applications` verschieben lässt:

```
mv "dist/MA Menubar.app" /Applications/
```

`run` und `app` signieren standardmäßig mit dem lokalen Zertifikat `Apple Development: Manuel Weiser (469HR6FMTH)` aus der Keychain (siehe `SIGN_IDENTITY` im `Makefile`). Auf einem Rechner ohne dieses Zertifikat mit `make app SIGN_IDENTITY=-` auf Ad-hoc-Signatur zurückfallen.

## Protokollverifikation gegen einen echten Server

Die Music-Assistant-WebSocket-API ist nicht vollständig dokumentiert; `Tools/VerifyConnection` prüft Connect/Auth/Player-Liste gegen einen echten Server, ohne die UI zu bauen:

```
make verify URL=https://music.example.org TOKEN=<dein-token>
```

## Tests

```
make test
```

Deckt u.a. das JSON-Decoding (inkl. Partial-Response-Handling der MA-API), die Bild-URL-Auflösung (`MassEndpoint`, inkl. Umschreiben privater LAN-Adressen auf die öffentliche Server-URL), Settings-Roundtrips sowie die Vollständigkeit der Übersetzungstabelle ab.
