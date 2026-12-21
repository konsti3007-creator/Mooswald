# Stand und offene Aufgaben – 1.1.0

**Spielumfang vollständig.** Alle neun Phasen des Ausbauplans ([PLAN.md](PLAN.md)) sind im Spiel umgesetzt und automatisiert geprüft. Nicht durch Automatik ersetzbar und deshalb weiter offen: Spieltests mit Menschen, Signierung, Android (siehe unten).

## Phasen

| Phase | Stand |
| --- | --- |
| 1 Fundament | Erledigt (0.5/0.6): Inhaltsdaten ausgelagert, endlose Stufen, Lieferwünsche, Lagergrenzen, Vorratsscheune. |
| 2 Felder und Angeln | Erledigt (0.6): 8 Sorten, überreif, Anglerhütte, Räucherkate. |
| 3 Tiere | Erledigt (0.7): gemalte Laufbilder, vier Gehege, Käserei, Wildtiere. |
| 4 Rohstoffe und Metall | Erledigt (1.0): Köhlerei, Lehmgrube, Töpferei, Bergwerk, Schmelze, Schmiede, Sandgrube, Glashütte, Weberei, Schmuckwerkstatt; Werkzeug als Bedarf (+20 % Werkstatt-Tempo, nutzt sich ab). |
| 5 Forschung | Erledigt (1.0): Waldschule, Bibliothek, Universität, Akademie; 18 Forschungen in 7 Zweigen, 4 endlose Meisterforschungen, 5 Großprojekte des Rathauses; alle kosten auch Münzen. |
| 6 Gemeindekasse | Erledigt (1.0): Rathaus, Abgaben, Unterhalt, drei Kredite, Bonität, Pfändung ohne Spielende, Wünsche der Waldlinge, Dorffest. |
| 7 Nachbardörfer | Erledigt (1.0): Handelskontor, 6 Dörfer mit eigener Nachfrage, Karawanen, Tauschware, Freundschaft, Handelsrouten, sinkende Preise bei Überangebot. Seit Dezember 2026 auf der Waldkarte zu besuchen, mit großen Bestellungen über mehrere Dorftage. |
| 8 Endloser Inhalt | Erledigt (1.0): Ereignisse alle zwei Dorftage, Chronik mit 20 Einträgen und Dorfruf, 5 weitere Spezialisten (jetzt 13), zwei neue Gebiete mit eigener Natur (Hügelland, Moorwiesen). |
| 9 Veröffentlichung | Weitgehend: „Zeig mir, wie“ und Kontext-Tipps, Hilfe je System, Oberflächen-Skalierung, Leistungsmessung großer Dörfer, regulärer Release-Export mit Exportvorlagen, Installations-Skript ohne Adminrechte. Offen: siehe unten. |
| Minispiele | Sechs Spiele mit eigener Idee und großer gemalter Bühne: Angeln, Schürfen, Backen, Schmieden, Hüten, Dorffest planen. Automatisch mit Computerspielern verschiedener Stärke und mit erzeugten Berührungen geprüft, nicht auf einem echten Touchscreen. Das Urteil des Besitzers (macht eine zweite Runde Spaß, passt die Schwierigkeit?) steht aus. Sammelbuch und Tagesaufgabe sind gebaut ([PLAN.md](PLAN.md), Abschnitt 12). |
| Waldlinge | Auswahl mit Umriss, Moos-Holz-Look, Ernte von Hand mit echter Haltbarkeit, Übersicht „Wer macht was“, Arbeitsplatz von Hand, Anliegen und Freundschaft ([PLAN.md](PLAN.md), Abschnitt 14). Automatisch geprüft, noch von keinem Menschen gespielt; ob Tempo und Belohnung der Anliegen Spaß machen, ist offen. |
| Zusammenführung | 1.1.0 vereint 1.0 und 0.11 (siehe CHANGELOG). Gold und Edelsteine sind Handelsware und Baustoff der Kristalllaterne, aber keine Zutat der Schmuckwerkstatt. |

## Bewusst getroffene Entscheidungen (offene Fragen aus PLAN.md, Abschnitt 11)

1. Grafiken: Alle Gebäude haben inzwischen eigene gemalte Bilder (siehe [ART.md](ART.md)).
2. Verderben in echter Zeit (Entscheidung des Besitzers, Dezember 2026): frisch, dann halber Ertrag, dann verwelkt oder abgefallen.
3. Unterhalt: 1 Münze je laufendem Betrieb und Dorftag, erst ab Rathaus; nie Schulden durch Unterhalt.
4. Überschuldung: nur Einschränkungen (keine neuen Kredite, Werkstätten −10 %, Pfändung entbehrlicher Waren zum halben Preis). Kein Verlust von Gebäuden, kein Spielende.
5. Hoftiere nur mit Produkten.
6. Minispiele sind seit 1.1 enthalten und freiwillig; das Dorf läuft auch ohne sie.

## Bekannte Mängel

1. Ab dem 13. Waldling an derselben Stelle überlappen sich Figuren, ebenso wenn sich unterwegs viele auf einmal begegnen (zu zweit weichen sie sich aus).
2. Im späten Spiel sammeln sich Münzen an. Seit Dezember 2026 schlucken Meisterausbauten (Stufe 4 und 5) viel davon; ob das reicht, braucht menschliche Spieltests.
3. Der Igel zeigt von hinten nur die beiden Pfoten der sichtbaren Seite.
4. Häuser stehen auf den Hügeln auf der Höhe ihrer Mitte, der Hang darunter wird nicht eingeebnet. Nur das Hügelland hat Höhen. Die Bildrate im Winter und in sehr großen Dörfern ist nicht gemessen.
5. Die Tagesaufgabe richtet sich nach der Uhr des Rechners; wer sie verstellt, bekommt eine andere Aufgabe.
6. Die Oberfläche ist von 1024 × 768 bis 1920 × 1200 und bis 150 % Größe automatisch geprüft (`tests/display.gd`), kleinere Bildschirme nicht.
7. Musik und Klänge sind im Code erzeugt und nur gemessen; Geschmack und Lautstärke hat noch kein Mensch beurteilt.
8. Nachbardörfer werden bei jedem Besuch neu aufgebaut (Gesichter und Erinnerungen bleiben). Bauen und Ernten kann man dort nicht. Preise, Mengen und Fristen der großen Bestellungen hat noch kein Mensch gespielt.

## Zuletzt gebaut

Nachbardörfer mit Geschichten, Feste, Familien, Alter und Tod, Wetter und Fotomodus: [PLAN-LEBENDIGES-DORF.md](PLAN-LEBENDIGES-DORF.md). Alles davon ist gebaut und automatisch geprüft; gespielt hat es noch kein Mensch.

## Noch notwendig für eine Veröffentlichung

1. Spieltests mit Menschen: Langzeitbalance (Erfahrungskurve, Preise, Kreditgrößen, Nachfrage der Nachbarn), Verständlichkeit der Hilfe.
2. Signierung von Spiel und Installer (ohne Zertifikat warnt Windows SmartScreen beim ersten Start); ein Installer mit eigener Oberfläche statt des mitgelieferten Skripts `Installieren.cmd`.
3. Android: Die Touch-Bedienung ist vorbereitet (ein Finger verschiebt die Karte, zwei Finger zoomen, Tippen wirkt wie ein Klick; im Baumodus setzt schon die Berührung das Gebäude). Ein APK wurde nicht gebaut: Auf diesem Rechner fehlen JDK und Android-SDK, deren Installation und Lizenzannahme der Besitzer entscheiden muss. Die Oberfläche ist für Mausbedienung bemessen und auf keinem Handy geprüft.
