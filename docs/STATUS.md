# Stand und offene Aufgaben – 1.1.0

**Spielumfang vollständig.** Alle neun Phasen des Ausbauplans ([PLAN.md](PLAN.md)) sind im Spiel umgesetzt und automatisiert geprüft. Nicht durch Automatik ersetzbar und deshalb weiter offen: Spieltests mit Menschen, eigene gemalte Bilder für die neuen Gebäude, Signierung, Android (siehe unten).

## Phasen

| Phase | Stand |
| --- | --- |
| 1 Fundament | Erledigt (0.5/0.6): Inhaltsdaten ausgelagert, endlose Stufen, Lieferwünsche, Lagergrenzen, Vorratsscheune. |
| 2 Felder und Angeln | Erledigt (0.6): 8 Sorten, überreif, Anglerhütte, Räucherkate. |
| 3 Tiere | Erledigt (0.7): Tier-Skelett, drei Gehege, Käserei, Wildtiere. |
| 4 Rohstoffe und Metall | Erledigt (1.0): Köhlerei, Lehmgrube, Töpferei, Bergwerk, Schmelze, Schmiede, Sandgrube, Glashütte, Weberei, Schmuckwerkstatt; Werkzeug als Bedarf (+20 % Werkstatt-Tempo, nutzt sich ab). |
| 5 Forschung | Erledigt (1.0): Waldschule, Bibliothek, Universität, Akademie; 13 Forschungen in 7 Zweigen, 2 endlose Meisterforschungen. |
| 6 Gemeindekasse | Erledigt (1.0): Rathaus, Abgaben, Unterhalt, drei Kredite, Bonität, Pfändung ohne Spielende, Wünsche der Waldlinge, Dorffest. |
| 7 Nachbardörfer | Erledigt (1.0): Handelskontor, 6 Dörfer mit eigener Nachfrage, Karawanen, Tauschware, Freundschaft, Handelsrouten, sinkende Preise bei Überangebot. |
| 8 Endloser Inhalt | Erledigt (1.0): Ereignisse alle zwei Dorftage, Chronik mit 20 Einträgen und Dorfruf, 5 weitere Spezialisten (jetzt 13), zwei neue Gebiete mit eigener Natur (Hügelland, Moorwiesen). |
| 9 Veröffentlichung | Weitgehend: „Zeig mir, wie“ und Kontext-Tipps, Hilfe je System, Oberflächen-Skalierung, Leistungsmessung großer Dörfer, regulärer Release-Export mit Exportvorlagen, Installations-Skript ohne Adminrechte. Offen: siehe unten. |
| Minispiele | Erledigt (0.11, in 1.1 übernommen): Angeln, Schürfen, Backen. Offen: Schwierigkeitsstufen, Klang, Touch-Bedienung. |
| Zusammenführung | 1.1.0 vereint 1.0 und 0.11 (siehe CHANGELOG). Gold und Edelsteine sind Handelsware und Baustoff der Kristalllaterne, aber keine Zutat der Schmuckwerkstatt. |

## Bewusst getroffene Entscheidungen (offene Fragen aus PLAN.md, Abschnitt 11)

1. Grafiken: neue Gebäude nutzen vorhandene gemalte Bilder mit eigenem Farbton und eigenem Schild (Variante b/c), bis gemalte Bilder vorliegen.
2. Verderben: überreif = halber Ertrag, nie Totalverlust.
3. Unterhalt: 1 Münze je laufendem Betrieb und Dorftag, erst ab Rathaus; nie Schulden durch Unterhalt.
4. Überschuldung: nur Einschränkungen (keine neuen Kredite, Werkstätten −10 %, Pfändung entbehrlicher Waren zum halben Preis). Kein Verlust von Gebäuden, kein Spielende.
5. Hoftiere nur mit Produkten.
6. Minispiele (Angeln, Schürfen, Backen) sind seit 1.1 enthalten und freiwillig; das Dorf läuft auch ohne sie.

## Bekannte Mängel

1. Träger können sich an Abladestellen kurz überlappen.
2. Im späten Spiel sammeln sich Münzen an: Der Bot hat nach zehn Spielstunden trotz 71 Dorffesten rund 67 000 Münzen (vor der Korrektur der Handelsaufträge 99 000). Ausgaben gibt es (Ausbauten, Gebiete, Dorffest, Meisterforschung, große Gebäude), die Feinabstimmung braucht menschliche Spieltests.
3. Neue Gebäude (alles ab Phase 2 außer den Gehegen) haben kein eigenes gemaltes Bild, sondern Farbton, Schild und gezeichnete Requisiten (Erzkarren, Amboss, Fahne, Kisten …). Spezialisten unterscheiden sich nur durch Farbe und Schild.
4. Bergleute, Lehm- und Sandgräber nutzen die Spitzhacken-Animation des Steinsammlers; Lehrkräfte und Schmiede nutzen vorhandene Werkstatt-Animationen. Karawanen sind als einfacher gezeichneter Karren sichtbar (Abfahrt und Heimkehr am Kontor), gehen aber geradeaus statt über Wege.
5. Im Winter liegt auf Gebäudedächern nur wenig Schnee; die Moorwiesen haben keine eigenen Tümpel, das Hügelland keine Höhenstufen (nur eigene Natur und reichere Erzadern).
6. Kleine Bildschirme unter 1366 × 768 sind nicht geprüft; dafür gibt es den Regler „Größe der Oberfläche“.
7. Keine Musik, nur Atmosphäre und Arbeitsgeräusche; keine Hörprüfung durch Menschen.

## Noch notwendig für eine Veröffentlichung

1. Spieltests mit Menschen: Langzeitbalance (Erfahrungskurve, Preise, Kreditgrößen, Nachfrage der Nachbarn), Verständlichkeit der Hilfe.
2. Gemalte Bilder für rund 25 Gebäude und die Spezialistenhäuser (Prompt-Vorlage in [ART.md](ART.md)); Animationen für Schmieden, Unterrichten, Karawanen.
3. Signierung von Spiel und Installer (ohne Zertifikat warnt Windows SmartScreen beim ersten Start); ein Installer mit eigener Oberfläche statt des mitgelieferten Skripts `Installieren.cmd`.
4. Android: Die Touch-Bedienung ist vorbereitet (ein Finger verschiebt die Karte, zwei Finger zoomen, Tippen wirkt wie ein Klick; im Baumodus setzt schon die Berührung das Gebäude). Ein APK wurde nicht gebaut: Auf diesem Rechner fehlen JDK und Android-SDK, deren Installation und Lizenzannahme der Besitzer entscheiden muss. Die Oberfläche ist für Mausbedienung bemessen und auf keinem Handy geprüft.
