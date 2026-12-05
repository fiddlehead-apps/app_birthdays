# App Store Connect – Sola Geburtstage / Sola Birthdays

Texte zum Einfügen in App Store Connect. Zeichenlimits sind geprüft (Name/Untertitel 30, Werbetext 170, Keywords 100 Bytes, Beschreibung 4000).

## Allgemein

| Feld             | Wert                                                          |
| ---------------- | ------------------------------------------------------------- |
| Bundle-ID        | `eu.fiddlehead.sola.birthdays`                                |
| SKU              | `eu.fiddlehead.sola.birthdays`                                |
| Plattformen      | iPhone, iPad, Mac (gleiche Bundle-ID, ein Kauf für alle)      |
| Primärsprache    | Deutsch (weitere: Englisch)                                   |
| Kategorie        | Lifestyle                                                     |
| Zweite Kategorie | Produktivität (Productivity)                                  |
| Preis            | Kostenlos                                                     |
| Copyright        | 2026 Christoph Schneider                                      |
| Support-URL      | https://fiddlehead.eu/sola-birthdays/support/                 |
| Marketing-URL    | https://fiddlehead.eu/sola-birthdays/                         |
| Datenschutz-URL  | https://fiddlehead.eu/sola-birthdays/privacy/                 |
| Verschlüsselung  | Im Info.plist erledigt (`ITSAppUsesNonExemptEncryption = NO`) |

## App-Datenschutz

Datenschutzangaben: „Daten werden nicht erfasst“ („Data Not Collected“). Die App schickt nichts an eigene Server; iCloud-Sync (nur wenn eingeschaltet) läuft über die private iCloud-Datenbank der Nutzerin bzw. des Nutzers, darauf hast du keinen Zugriff – das zählt bei Apple nicht als Datenerfassung durch dich.

## Altersfreigabe

Alle Fragen „Nein/Keine“ → 4+.

## Texte, Screenshots, Prüfungshinweise

Die Texte liegen als einzelne Dateien im fastlane-Format, eine Datei pro Feld und Sprache. Sie sind die einzige Quelle: hier ändern, dann hochladen. `fastlane check` prüft die Zeichenlimits und die Screenshots (Größe, kein Alphakanal).

| Was | Datei |
| --- | --- |
| Name (30 Zeichen) | `metadata/<sprache>/name.txt` |
| Untertitel (30) | `metadata/<sprache>/subtitle.txt` |
| Werbetext (170) | `metadata/<sprache>/promotional_text.txt` |
| Keywords (100 Bytes) | `metadata/<sprache>/keywords.txt` |
| Beschreibung (4000) | `metadata/<sprache>/description.txt` |
| Neu in dieser Version | `metadata/<sprache>/release_notes.txt` (jetzt: 1.2) |
| Support-, Marketing-, Datenschutz-URL | `metadata/<sprache>/support_url.txt`, `marketing_url.txt`, `privacy_url.txt` |
| Copyright, Kategorien, Rechte an Inhalten | `metadata/copyright.txt`, `primary_category.txt`, `secondary_category.txt`, `content_rights.txt` |
| Altersfreigabe (alles „Keine“/„Nein“ → 4+) | `metadata/age_rating.json` |
| Hinweise für die Prüfung | `metadata/review_information/notes.txt` |
| Kontakt für die Prüfung | `metadata/review_information/first_name.txt`, `last_name.txt`, `email_address.txt`; die Telefonnummer steht bewusst nicht im Repo (öffentlich), sondern in `ASC_REVIEW_PHONE` |

`<sprache>` ist `de-DE` (Primärsprache, „Sola Geburtstage“) oder `en-US` („Sola Birthdays“). iOS- und Mac-Version bekommen dieselben Texte.

### Screenshots

- iPhone und iPad: `screenshots/<sprache>/`, je Gerät in der Reihenfolge der Dateinamen. Größen: iPhone 6,9" (1320 × 2868, `iphone-*`), iPhone 6,3" (1206 × 2622, `iphone63-*`, aus den 6,9"-Bildern verkleinert), iPad 13" (2064 × 2752).
- Mac: `screenshots-mac/<sprache>/` (2880 × 1800). Eigener Ordner, weil fastlane sonst versucht, sie in die iOS-Version zu laden.

`appstore/screenshots.sh` macht Liste (`-1`) und Geburtstag (`-2`) für iPhone und iPad im Simulator, auf Deutsch und Englisch, mit Demodaten (`-demoData YES`, `-demoOpen 2`, `-demoNoBanner YES`; siehe `DemoData.swift`, im Release-Build nicht enthalten), ohne Alphakanal. `iphone-3` (Einstellungen) entsteht von Hand. Alle Namen und Bilder sind erfunden.

Die Mac-Bilder zeichnet die App selbst (Fenster auf hellem Hintergrund, braucht keine Bildschirmaufnahme-Erlaubnis), getrennt von den echten Daten und ohne die Erinnerungen anzufassen:

```bash
APP="<DerivedData>/Build/Products/Debug/Sola Birthdays.app"
open -n "$APP" --args -demoFolder /tmp/sola-demo -demoData YES -demoSnapshot /tmp/mac-1.png -AppleLanguages "(de)" -AppleLocale de_DE
open -n "$APP" --args -demoFolder /tmp/sola-demo -demoOpen 2 -demoSnapshot /tmp/mac-2.png -AppleLanguages "(de)" -AppleLocale de_DE
```

Damit das Fenster aktiv aussieht (farbige Fensterknöpfe), muss die App vorne sein: nach dem Start noch einmal `open "$APP"`.

### Hochladen mit fastlane

Einmalig: API-Schlüssel (Rolle „App Manager“) nach `~/.appstoreconnect/`, nie ins Repo; in `~/.zshrc` `ASC_KEY_ID`, `ASC_ISSUER_ID` und `ASC_REVIEW_PHONE` (siehe `fastlane/Fastfile`). Dann im Repo:

```bash
fastlane build                          # ./build.sh --testflight: iPhone/iPad und Mac, Buildnummer = Datum und Uhrzeit
fastlane metadata                       # iPhone/iPad: Texte, Neuigkeiten, Screenshots, Altersfreigabe, Prüfungshinweise
fastlane metadata platform:mac          # dasselbe für die Mac-Version
fastlane select_build build:<nummer>                # Build der iOS-Version zuweisen (wartet auf die Verarbeitung)
fastlane select_build build:<nummer> platform:mac   # Build der Mac-Version zuweisen
fastlane status                         # Versionen, Zustand, zugewiesener Build, letzte Uploads
```

Nichts davon reicht zur Prüfung ein. `fastlane metadata` braucht eine Version im Zustand „Bereit zur Einreichung“ (für 1.2 legt `deliver` sie an, wenn es sie noch nicht gibt).

## Vor dem Einreichen (1.2)

Die als „1.0“ veröffentlichte App wurde mit der App-Version 1.1 gebaut (Upload vom 15.11.2026), Apple nimmt deshalb erst wieder 1.2 oder höher an.

Schritt für Schritt für die erste Version: [`RELEASE.md`](RELEASE.md). Für 1.2:

1. PR „widgets name today's people first“ und diesen PR mergen; die Gerätechecks aus dem Brief (`concepts_brief.md`, Ende) machen.
2. `fastlane build` (lädt iPhone/iPad und Mac hoch), dann `fastlane metadata` und `fastlane metadata platform:mac`, dann `fastlane select_build build:<nummer>` für beide Plattformen.
3. In TestFlight kurz prüfen, dann in App Store Connect beide Versionen „Zur Prüfung hinzufügen“.
4. Release taggen: `git tag v1.2 <commit> && git push origin v1.2`.

Die Buildnummer setzt `--testflight` aus Datum und Uhrzeit (z. B. 202612052300); `./build.sh --bump` braucht es dafür nicht mehr.
