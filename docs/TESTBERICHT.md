# Testbericht – 1.1.0

Datum: 7. Dezember 2026. Windows 11, Godot 4.7.2 stable, GL Compatibility. Zusammenführung von 1.0.0 und 0.11.0; alle Suiten einzeln mit `--headless` und eigenem `APPDATA` gelaufen.

## Automatisiert – alle bestanden (1.1.0)

| Suite | Ergebnis |
| --- | --- |
| `tests/suite.gd` | 214 Prüfungen, 0 Fehler |
| `tests/expansion.gd` | 185 Prüfungen, 0 Fehler |
| `tests/residents_test.gd` | 96 Prüfungen, 0 Fehler |
| `tests/endless_test.gd` | 23 Prüfungen, 0 Fehler |
| `tests/phase2_test.gd` | 51 Prüfungen, 0 Fehler |
| `tests/phase4_test.gd` | 421 Prüfungen, 0 Fehler |
| `tests/progress_test.gd` | 442 Prüfungen, 0 Fehler: Gold und Edelsteine im Bergwerk samt Bergmann, Forellen und Hechte, neue Sorten, Eselweide, Kristalllaterne, Speichern |
| `tests/angel_test.gd` | 271 Prüfungen, 0 Fehler: je 60 Angelrunden auf jeder Stufe mit aufmerksamem, nachlässigem und nur ziehendem Spieler, Fehler beim Anschlagen, Köder, Belohnung, Fischbuch, Speichern, Bühne mit erzeugten Berührungen |
| `tests/minispiele_test.gd` | 863 Prüfungen, 0 Fehler: Schürfen, Backen, Schmieden, Hüten und Dorffest auf jeder Stufe von Computerspielern gespielt (sorgfältig, schlampig, gierig, wild klickend); jedes Rätsel lösbar; Belohnung, Verkauf bei vollem Lager, Bestwerte, Tempobonus in jedem Gebäude; alle Bühnen mit erzeugten Berührungen zu Ende gespielt |
| `tests/society_test.gd` | 233 Prüfungen, 0 Fehler |
| `tests/umgebung_test.gd` | 230 Prüfungen, 0 Fehler (Tierbögen, Tümpel, Hügel, Uferkarte) |
| `tests/anliegen_test.gd` | 171 Prüfungen, 0 Fehler: jede Art von Anliegen bis zur Belohnung gespielt; 1000 zufällige Dörfer ohne unlösbares Anliegen (zweiter, unabhängiger Rechenweg); „Ein andermal“; abgerissene Häuser; Herzen, Tempo, Herzbaum; Speichern mitten im Anliegen, alte und beschädigte Spielstände; Fenster und Klick auf das Glitzern |
| `tests/leute_test.gd` | 74 Prüfungen, 0 Fehler: Symbol und Text für jeden Schritt jeder Aufgabe; Arbeitsplatz von Hand (voll, Pause, Abriss, Speichern, 600 zufällige Wechsel mitten in der Arbeit); Liste, Springen, Folgen; 180 Waldlinge: Liste 1,1 ms je Aktualisierung, Symbole 0,25 ms je Bild |
| `tests/saat_test.gd` | 154 Prüfungen, 0 Fehler: angezeigte Ankunft auf 34 zufälligen Wegen höchstens 0,15 s daneben; jeder Grund für ein leeres Beet; Säen vor fester Arbeit; Fristen aller Sorten, Beeren und Obstbäume; Verderben bei geschlossenem Spiel; Laden alter Spielstände; eine Stunde ohne Ernte: das Dorf hungert und wird langsamer, bleibt aber nicht stehen; Ziehen mit gedrückter Maus; Kacheln und Schilder |
| `tests/display.gd` (echtes Fenster) | 0 Fehler mit dem neuen Rahmen: 1024 × 768 bis 1920 × 1200, Oberfläche 100 % und 150 % |
| `tests/longplay.gd` | 0 Fehler: zehn Spielstunden mit Ernte von Hand (alle 30 s), Stufe 22 (Bot nimmt keine Anliegen an) |
| `tests/ernte_test.gd` | 2654 Prüfungen, 0 Fehler: Weiterwachsen bei geschlossenem Spiel, Ernten und Säen per Linksklick, Sockel aller Gebäude vor dem Weg, Deko nur auf freien Feldern, Gebäudefassungen; alle 11 Sorten vom Säen bis ins Lager (Hand und Waldling), Felder 3 × 3 und 5 × 5, volles Lager, Speichern im Wachstum, Wartezeit auf der echten Uhr |
| `tests/campaign.gd` | 14 Aufträge + 8 Dorfwünsche, 0 Fehler |
| `tests/runtime.gd` | 0 Fehler |
| `tests/perf.gd` | 732 Gebäude, 179 Waldlinge: 24,9 ms je Spielsekunde (Budget 82,5 ms) |
| `tests/longplay.gd` | Stufe 22, 157 Karawanen, 10 Forschungen, 0 Fehler |
| `tests/move_pick.gd` | 4 von 4 Verschiebungen richtig |

Visuell (echtes OpenGL): `tests/qa20.gd` (fünf neue Minispiele), `qa19` (Angeln), `qa_minispiele.gd`, `qa08`, `qa6`, `qa7` – Oberfläche aus 0.8 mit Dorfbuch aus 1.0, eigene Tag- und Nachtbilder, Minispiele. Der Beispiel-Spielstand unter `saves/` (Stufe 30) lädt.

Nicht geprüft: Kein Mensch hat 1.1 gespielt; die Minispiele wurden nur automatisch und per Standbild geprüft.

---

# Testbericht – 1.0.0 (Zweig mooswinkel-1.0)

Datum: 29. November 2026. Windows 11, Godot 4.7.2 stable, GL Compatibility. Alle Tests laufen im Buildskript (`build.ps1`) bzw. mit `tests/run_tests.sh` in einem isolierten Profil (`.runtime`); der echte Spielstand wird nie berührt.

## Automatisiert – alle bestanden (Buildlauf 1.0.0)

| Suite | Ergebnis | Inhalt |
| --- | --- | --- |
| `tests/suite.gd` | 214 Prüfungen, 0 Fehler | Wegmasken, Bauen/Kollision/Erstattung, Wachstum, Werkstattkette, Markt, Speichern/fehlerhafte Daten, Wegsuche |
| `tests/expansion.gd` | 185 Prüfungen, 0 Fehler | Ausbau, Pause, Ketten mit Arbeitern, alle vier Gebietserweiterungen inkl. Hügelland und Moorwiesen (eigene Natur, nie im Wasser), Handel, Migration Schema 1 |
| `tests/residents_test.gd` | 96 Prüfungen, 0 Fehler | Aufgaben, Ereignisse, Übergabe, Abbruch, Speichern mitten in der Arbeit, echter 0.3-Spielstand |
| `tests/endless_test.gd` | 23 Prüfungen, 0 Fehler | Endlose Stufenkurve, Jahreszeiten, Dorfwünsche |
| `tests/phase2_test.gd` | 51 Prüfungen, 0 Fehler | Lagergrenzen, Sorten, überreif, Angeln, Räucherkate, Tiere, Hinweise |
| `tests/phase4_test.gd` | 380 Prüfungen, 0 Fehler | Alle Gebäude nutzen bekannte Waren; jede Ware hat Namen, Preis und Lageranzeige; **vollständige Kette Erz → Barren → Werkzeug mit Waldlingen**; Lehmgrube nur am Wasser; volles Lager stoppt Gräber; Werkzeug beschleunigt Werkstätten und nutzt sich ab; Speichern/Laden mit Bergwerk; Übernahme eines Schema-6-Standes |
| `tests/society_test.gd` | 223 Prüfungen, 0 Fehler | Forschung (Voraussetzungen, Kosten, Wirkung, Meisterstufen mit Münzen), Gemeindekasse (Abgaben, Unterhalt, Zins, Tilgung, Kreditrahmen, vorzeitige Ablösung), **Zahlungsverzug mit Pfändung und Erholung, nie ein Spielende**, Nachbarhandel (Angebot, Sättigung, Erholung der Nachfrage, Tauschware, volle Lager, keine Geldmaschine), Handelsrouten mit Reserve, Ereignisse, Chronik, Spezialisten, Wünsche der Waldlinge, Dorffest, Speichern/Laden und fehlerhafte Gesellschaftsdaten |
| `tests/campaign.gd` | 14/14 Aufträge + 6 Dorfwünsche, 0 Fehler | Spieler-Bot mit echter Bewohnersimulation, Einführung unverändert spielbar |
| `tests/runtime.gd` | 0 Fehler | Echte Hauptszene: Katalog, Bauen per Maus, Auswahl übers Dach, „Zeig mir, wie“, Tipps, alle Seiten des Dorfbuchs, Karawane per Knopf, Speichern/Laden/Sicherung |
| `tests/perf.gd` | bestanden | Großes Dorf: 732 Objekte, 179 Waldlinge (114 beschäftigt): **28 ms je Spielsekunde** (schlechteste Sekunde 126 ms), Budget 82,5 ms (ein Drittel eines 60-Bilder-Budgets bei 4× Tempo) |
| `tests/longplay.gd` (eigener Lauf, nicht im Build) | 0 Fehler | Bot spielt **zehn Spielstunden** ohne Stillstand und ohne Sackgasse, siehe unten |

### Langzeit-Durchlauf (Bot, 10 Spielstunden)

Einführung wie bisher; danach aus eigener Kraft: Holzkohle nach 23 min, Ziegel 24, Erz 34, Barren 36, Wissen 39, Werkzeug 49, Glas 56 Spielminuten. Stufe 8 nach 34 min, Stufe 12 nach 75 min, Stufe 20 nach 5,6 Stunden, Stufe 23 am Ende. 152 Karawanenfahrten, 10 Forschungen, Hügelland und Moorwiesen gekauft, 14 von 20 Chronik-Einträgen, kein Zahlungsverzug, kein eingeschlossener Bewohner, keine negative Ware.

Nach den Korrekturen erneut gelaufen (Bot richtet jetzt Dorffeste aus): Stufe 12 nach 88 min, Stufe 20 nach 7,9 Stunden, Stufe 21 am Ende; 152 Karawanen, 71 Dorffeste, 66 819 Münzen am Ende; Werkzeug bleibt jetzt im Lager.

Befunde aus dem Durchlauf:
- **Behoben**: Werkzeug nutzte sich mit einem Stück je zehn Waldlinge und Minute schneller ab, als eine Schmiede nachliefert (Bestand blieb bei 0). Jetzt ein Stück je zwanzig Waldlinge.
- **Behoben**: Lagergröße und Spezialisten wurden in jedem Simulationsschritt über alle Gebäude neu gezählt; mit den vielen Naturobjekten der neuen Gebiete wurde das teuer. Jetzt einmal je Weltänderung (47 → 28 ms je Spielsekunde im großen Dorf).
- **Gemildert, weiter offen (Balance)**: Ohne Ausgaben hatte der Bot nach zehn Stunden rund 109 000 Münzen; Hauptquelle waren die alle 30 s wiederkehrenden Handelsaufträge. Sie kehren jetzt ab Stufe 9 langsamer zurück, und der Bot feiert Dorffeste: noch rund 67 000 Münzen. Eine erste Fassung (langsamer ab Stufe 1) verdoppelte die Dauer der Einführung und wurde verworfen. Die Feinabstimmung braucht Spieltests.
- Holzkohle ist der Engpass, wenn Schmelze, Schmiede und Glashütte an einer einzigen Köhlerei hängen – beabsichtigt, eine zweite Köhlerei löst es.

## Visuelle Prüfung 1.0 (echtes OpenGL)

- `tests/qa4.gd` (`build/qa/p4_*.png`): Dorf mit Bergwerk, Köhlerei, Schmelze, Schmiede, Rathaus, Kontor, Glashütte, Weberei – Farbtöne und Schilder unterscheidbar, Arbeit sichtbar; alle fünf Seiten des Dorfbuchs und die Optionen lesbar. Gefunden und behoben: lange Ausbaukosten schoben die rechte Leiste aus dem Bild; der Auftrags-Reiter wurde mit dem Hilfe-Knopf zu hoch.
- `tests/qa5.gd` (`build/qa/p5_*.png`): ganze Karte 52 × 40 mit Hügelland (Findlinge) und Moorwiesen (Wald), Bodenzeichnung und See ohne Lücken.
- Karawane am Kontor und Requisiten der Gebäude in `build/qa/p4_karawane.png`.
- **Auslieferung**: regulärer Release-Export (Exportvorlagen 4.7.2); `dist/Mooswinkel-Windows/Mooswinkel.exe` mit frischem Profil gestartet (`build/qa/release_1_0.png`). `Installieren.cmd` und `Deinstallieren.cmd` wurden nicht ausgeführt (sie verändern das Benutzerprofil), nur geschrieben. Eine Kopie des vorhandenen Spielstands dieses Rechners (Schema 6) wird von der neuen Fassung geladen, läuft 300 Spielsekunden und lässt sich wieder speichern.

## Nicht geprüft

- Kein Mensch hat 1.0 gespielt: Spielgefühl, Verständlichkeit der Texte und die Balance des Spätspiels sind nur durch Bots und Regeln belegt.
- Klang nur technisch (Geräusche werden erzeugt), keine Hörprüfung. Bildschirme unter 1366 × 768 und die Skalierungsstufen über 100 % nur rechnerisch, nicht am Gerät.
- Die Bildaufnahmen zeigen Stufe 16 und ein frisches Dorf; ein von Menschen gebautes sehr großes Dorf wurde nicht angesehen, nur gemessen.

---

# Frühere Berichte (bis 0.7.0)

Datum: 28. November 2026. Windows 11, Godot 4.7.2 stable, GL Compatibility, AMD Radeon RX 6700 XT. Alle Tests laufen im Buildskript mit isoliertem Profil (`.runtime`).

## Automatisiert – alle bestanden

| Suite | Ergebnis | Inhalt |
| --- | --- | --- |
| `tests/suite.gd` | 214 Prüfungen, 0 Fehler | Alle 16 Wegmasken, Bauen/Kollision/Erstattung, Wachstum, Werkstattkette mit Waldlingen, Markt, Erholung aus leeren Lagern, Speichern/fehlerhafte Daten, 4-Nachbarn-Wegsuche |
| `tests/expansion.gd` | 46 Prüfungen, 0 Fehler | Ausbau, Pause, Beeren/Imkerei/Marmelade/Gasthaus mit Arbeitern, Gebietserweiterungen, Handel, Nahrung, Migration Schema 1 |
| `tests/residents_test.gd` | 96 Prüfungen, 0 Fehler | siehe unten |
| `tests/endless_test.gd` | 23 Prüfungen, 0 Fehler | Endlose Stufenkurve (bis Stufe 150 geprüft), Stufenerhalt bei alten Spielständen, Jahreszeitenfolge und Übergang, Winter bremst Wachstum, Speichern der Jahreszeit, Dorfwünsche (Erscheinen, einmalige Belohnung, Abwechslung, Wachstum mit Stufe, Tauschen mit Abklingzeit, Speichern), wartende Waldlinge stehen nicht übereinander |
| `tests/phase2_test.gd` | 36 Prüfungen, 0 Fehler | Lagergrenze und Erhalt alter Übermengen, Scheune und Ausbau, Holzfäller ruht bei vollem Lager, Händler verkauft die vollste Ware, Aussaat der gewählten Sorte mit Saatkosten, Ausgraben statt Sichel bei Karotten, einmaliger Ertrag, überreif = halber Ertrag, Wachstumszeiten je Sorte, Saat von Hand, Anglerhütte nur in Wassernähe, Auswerfen/Warten/Einholen, je Fang genau eine Auszahlung, Winter fängt weniger, Speichern während des Wartens, Räucherkate, Migration Schema 4 |
| `tests/progress_test.gd` | 472 Prüfungen, 0 Fehler | Tabellenprüfung aller Forschungen, Gebäude, Waren, Auszeichnungen und Minispiele; Forschung (Schule nötig, Kosten, Voraussetzungen, Meisterstufen); Wirkung auf Wachstum, Ertrag, Lager, Verkauf, Bergwerk; Schulen erzeugen Wissen; alle vier Ereignisse samt Wanderhändler-Angebot; Auszeichnungen einmalig; Minispiel-Belohnung, Abklingzeit und automatisch gespielte Minispiele (fehlerfrei = volle Punkte, achtlos = keine, Brot verbrennt); neue Sorten und Fische; Speichern/Laden des Fortschritts, kaputte Fortschrittsdaten, Migration Schema 8 → 9 |
| `tests/phase4_test.gd` | 177 Prüfungen, 0 Fehler | Gold- und Edelsteinfunde (selten, nur im Bergwerk, gleich nach dem Laden), Schmuck aus Gold und Edelsteinen, Migration Schema 7 → 8, Gruben nur am Wasser, Bergwerk überall, Erz/Lehm in ganzen Ladungen, Speichern während des Grabens, volles Lager stoppt, Kette Holz → Holzkohle und Erz → Barren → Werkzeug aus leerem Lager, Töpferei, Glashütte, Weberei, Goldschmiede, Verkaufspreis, Werkzeug-Bonus und Abnutzung, alle neuen Waren in Lageransicht und Tabellen, Migration Schema 6 → 7 |
| `tests/campaign.gd` | 14/14 Aufträge + 8 Lieferwünsche, 0 Fehler | Spieler-Bot mit echter Bewohnersimulation, nur erwirtschaftete Waren, beide Erweiterungen, kein eingeschlossener Bewohner |
| `tests/runtime.gd` | 0 Fehler | Echte Hauptszene: Katalog, Hausbau per Maus, **Hausauswahl über Klick aufs Dach**, Rechtsklick-Info, Wegeziehen, Geräusche, Beenden-Dialog, 60 s Bewohnerarbeit auf erlaubtem Boden, Speichern/Laden/Sicherung/Wiederherstellung |

`residents_test.gd` prüft u. a.:
- Holz wird nur im Übergabe-Ereignis gutgeschrieben, genau eine Ladung pro Gang; jeder Gang braucht seine Treffer; Bäume werden gefällt und wachsen nach.
- Bildschritte für 1×, 2×, 4×: keine doppelte Belohnung; Pause verändert nichts.
- Speichern mitten im Hacken (nach dem 2. Treffer) und während des Tragens: gleiche Erträge, keine wiederholten oder ausgelassenen Treffer, Ladung genau einmal geliefert.
- Abriss der Forsthütte während des Tragens: Ladung einmal gebucht, keine verwaisten Reservierungen, Arbeiter frei. Verschieben während der Arbeit: Arbeit geht weiter. Gebäude auf einem Bewohner: Bewohner wird befreit. Eingeschlossenes Haus wird erkannt.
- Beete: Aussaat durch Helfer, mehrere Sichelschläge, Zustand ändert sich erst beim Abschluss, Ertrag einmal; manuelle Ernte eines reservierten Beets ohne Doppelertrag; Beeren mit eigener Pflückanimation.
- Werkstatt: Waldling holt Rohstoffe, Produktion nur mit Arbeiter, Pause gibt den Platz frei.
- Geglättete Pfade bleiben auf freiem Boden, blockierte Ziele werden abgelehnt, Wege werden bevorzugt.
- Spezialisten: einmalig baubar, genau ein Bewohner, Identität gespeichert, Holzmeisterin +2 Holz pro Gang.
- **Echter 0.3-Spielstand** des Spielers wird übernommen; Bestände und Häuser unverändert, Bewohner und Wald ergänzt, Neuspeicherung im Schema 3.

Während der Prüfungen gefundene und behobene Fehler: Abklingzeiten (Waldspaziergang, Händler, Aufträge) wurden durch Rundung in kleinen Zeitschritten nie ganz null; Waldlinge schnitten auf dem ersten/letzten Wegstück diagonal über Beet-Ecken.

## Visuelle Prüfung (echtes OpenGL, keine Headless-Bilder)

- **Gemalte Waldlinge (17. Dezember 2026)**: Kontaktbögen von 20 Tätigkeiten, Dorf in allen Jahreszeiten, Liste, Anliegen-Fenster, Angeln und Minispiele im Fenster angesehen; 20 Suiten und `tests/display.gd` ohne Fehler. Gefunden und behoben: Augenlider saßen neben den Augen, zu lange Werkzeuge, gestauchter Kopf beim Bücken. Nicht geprüft: schwächere Grafikkarten.
- **Kostüme der 14 besonderen Bewohner**: alle in fünf Ansichten beim Stehen und Blinzeln, sieben beim Gehen, dazu im Dorf in Sommer und Winter angesehen; eigenes Kostüm je Beruf und Umstellung alter Spielstände in `tests/residents_test.gd`. Nicht einzeln angesehen: jede Tätigkeit in jedem Kostüm.
- **Rig-Kontaktbögen** (`tests/rig_sheet.gd`, Ergebnisse in `build/qa/sheet_*.png`): alle 8 Richtungen × alle Bilder für Gehen, Ruhe, Umschauen, Sitzen, Tragen, Axt ziehen/verstauen, Hacken, Steinabbau, Säen, Gießen, Korn ernten, Beeren pflücken, Aufheben, Absetzen, Sägen, Sack ausgießen, Kneten, Rühren, Waben heben, Bedienen, Pflanzen. Geprüft: gleiche Figur und Fußlinie in allen Richtungen, Axt immer rechts, Seitenprofil mit Auge/Nase, Rückansicht mit Umhang und Haar. In der ersten Fassung gefundene Mängel (Umhang als Streifen, Haar als Scheibe, Nase verdeckte Auge, kaputte Stiefelpolygone) wurden behoben und erneut gerendert.
- **Spielaufnahmen** (`tests/qa_scene.gd`): Übersicht und Nahaufnahmen tatsächlicher Aktionen im laufenden Spiel – Hacken am Baum, Tragen zur Sägemühle, Sichelernte, Säen, Steinabbau am Findling, Sägen. Sortierung vor/hinter Gebäuden und Bäumen sichtbar korrekt.
- **Auslieferung**: Die gebaute `dist/Mooswinkel-Windows/Mooswinkel.exe` wurde eigenständig mit einer Kopie des echten 0.3-Spielstands gestartet und hat ihn übernommen (`build/qa/release_migrated.png`).

## Jahreszeiten – visuelle Prüfung (0.5)

`tests/seasons.gd` rendert dasselbe Dorf in allen vier Jahreszeiten (`build/qa/season_*.png`, Übersicht `seasons_grid.png`). Erste Fassung: Herbstlaub kaum sichtbar (gelbgrünes Laub fiel durch die Farberkennung), Frühlingsboden zu grell, grelle Grasflecken im Schnee, Gebäude unter dem Mauszeiger transparent. Nach Umstellung auf Farbton-Erkennung erneut gerendert: Blüten, kräftiges Herbstlaub, Schnee auf Kronen und Boden, gefrorener Teich sichtbar.

Messwerte des Komplettdurchlaufs (Bot, 0.5): Einführung nach 22 Spielminuten (Stufe 6), Stufe 7 nach 41, Stufe 8 nach 57 Minuten, 6 Dorfwünsche erfüllt.

## Phase 2 – visuelle Prüfung (0.6)

`tests/qa2.gd` erzeugt Übersicht und Nahaufnahmen (`build/qa/p2_*.png`, Übersicht `p2_grid.png`): Beete aller Sorten in verschiedenen Wachstumsstufen (Sommer und Herbst), Angler beim Auswerfen, Warten und Einholen mit Schnur, Schwimmer und Wasserringen. Gefunden und behoben: Angler stand hinter dem Dach der eigenen Hütte (Uferplätze dahinter werden jetzt gemieden); Karotten wurden zunächst mit der Sichel statt kniend geerntet.

Langlauf: Mit Lagergrenzen und Herstellungswünschen blieb der Bot 4,5 Stunden ohne erfüllten Wunsch stecken (Wunschware konnte bei vollem Lager nicht hergestellt werden; Bot ohne Korn konnte kein Brot liefern). Behoben durch Lieferwünsche aus dem Lager mit Obergrenze; der Bot tauscht außerdem festsitzende Wünsche wie ein Spieler. Ergebnis 0.6: Einführung nach 22 Minuten, 8 Lieferwünsche bis Minute 50.

## Phase 3 und Hinweise – Prüfung (0.7)

Fehlerbericht „Anglerhütte nicht baubar, manche Häuser nicht ausbaubar“ am echten Spielstand untersucht: Mit genug Waren sind Anglerhütte (81 Stellen am Wasser) und alle ausbaufähigen Gebäude baubar; Ursache war Geldmangel (22 Münzen) bei sehr großen Holz-/Bretterbeständen, ohne dass das Spiel das klar sagte. Behoben durch genaue Meldungen, Hinweis am Mauszeiger und Direktverkauf; geprüft mit einer Kopie des Spielstands (`build/qa/info_catalog.png`, `info_bewohner.png`) und automatisch (`phase2_test`, hints).

Tiere: `tests/animal_sheet.gd` rendert alle 8 Arten in 8 Richtungen und alle Bewegungen (`build/qa/animals_*.png`); gefunden und behoben: Ente beim Schwimmen unsichtbar (Zeichenverschiebung zurückgesetzt). `tests/qa3.gd` zeigt Gehege mit Tieren, fütternde Hirtinnen, Wildtiere und schlafende Tiere am Abend (`p3_*.png`); gefunden und behoben: Absturz beim Vorderzaun, Hirtin stand auf dem Zaun.

## 0.8 – Prüfung

- Fehlerdiagnose „Verschieben funktioniert nicht korrekt“ mit Rückkopplungstest auf einer Kopie des echten Spielstands (`tests/move_pick.gd`, echte Darstellung): vorher 0/5 korrekte Auswahl bei Klick aufs Dach (Objekt dahinter wurde gewählt, auch beim Abriss), nachher 24/24 Verschiebungen und 6/6 Dachklicks korrekt (echte Verdeckung durch Bäume davor zählt als korrekt).
- Alle Regelsuiten unverändert grün (211, 46, 96, 23, 51 Prüfungen), Laufzeitprüfung mit der neuen Oberfläche grün, Komplettdurchlauf im Buildskript.
- Sichtprüfung `tests/qa08.gd` (`build/qa/v08_day.png`, `v08_night.png`): neue Kopfleiste, Werkzeugleiste, ausgeklapptes Baumenü, alle acht Bewohnerhäuser, Nacht mit leuchtenden Fenstern, Laternen, Glühwürmchen. Gefunden und behoben: Kopfleiste lief rechts über, unterster Werkzeugknopf angeschnitten, Kartentext lief über.
- Tierstil: Vergleichsbogen Waldling/Tiere (`tests/animal_sheet.gd`, inzwischen durch `tests/qa12.gd` ersetzt).

## Grenzen dieser Prüfung – ehrlich

- Kein menschlicher Spieltest der neuen Abläufe; keine Prüfung durch eine zweite Person.
- Die Animationen wurden anhand von Einzelbildern und Bildfolgen beurteilt, nicht als Video. Gehen ist bewegungsgekoppelt (rechnerisch rutschfrei), aber bei 8 festen Phasen wandert der Standfuß innerhalb eines Bildes um rund einen Bildpunkt – üblich bei Bildfolgen, nicht weiter gemessen.
- Wartende Waldlinge können am selben Eingang übereinander stehen.
- Keine Leistungsmessung mit sehr großem Dorf (z. B. 100+ Bewohner), keine schwächere Hardware.
- Keine Hörprüfung der synthetisierten Geräusche; nur technisch erzeugt und abgespielt.
- Keine Prüfung unterschiedlicher Monitorformate über 1600×900/1920×1080 hinaus in dieser Fassung.
- Balance: Einführung weiterhin schnell (22 Spielminuten); Waren stapeln sich ohne Lagergrenzen. Übergänge der Jahreszeiten nur als Standbilder geprüft.
- Kein Android/Touch.

## Gemaltes Gelände (17. Dezember 2026)

`tests/qa26.gd` nimmt das Dorf des Besitzers (Kopie) in allen vier Jahreszeiten auf, dazu Moor, Hügelland, Übersicht und Nahaufnahme; Vorher-Nachher-Bilder liegen in `assets/entwuerfe/gelaende/`. Bildzeit am selben Ausschnitt ohne Bildsynchronisation: 42 ms statt 70 ms. Uferkarte neu berechnen: 17 ms, Wiese neu bepflanzen: 5 ms (nur wenn sich das Dorf ändert). Alle 20 Tests ohne Fehler. Nicht geprüft: schwächere Grafikkarten.

`tests/qa27.gd` nimmt Eichhörnchen und Hase im Sprung auf, Bild für Bild mit dem Lauftempo des Spiels.

## Punkte 1 bis 6 (17. Dezember 2026)

Tiere von hinten, gemalte Traglasten, eigene Bewegungen, Tümpel und Hänge, Sammelbuch mit Tagesaufgabe, Meisterausbau. Alle 20 Tests ohne Fehler, darunter `umgebung_test` (259 Prüfungen), `residents_test` (324), `progress_test` (505), `expansion` (192). Leistung: 32,55 ms je Spielsekunde bei 735 Gebäuden und 179 Waldlingen (Budget 82,5 ms). Die Kopie des Spielstands des Besitzers lädt (Stufe 31). Angesehen wurden Prüfbilder von Schmieden, Lehren, Graben und Hauen (`tests/rig_sheet.gd`), allen Traglasten, den Tieren von vorn und hinten (`tests/qa_tiere.gd`), dem Sammelbuch und den Geschenken (`tests/qa_sammel.gd`). Nicht geprüft: Hügel sind weiter flach gezeichnet, nur der Weg weicht aus; Beine der Tiere von hinten nur angedeutet; Touchscreen; echtes Spielen durch Menschen.

## Nachbardörfer, Großprojekte, Hügel (20. Dezember 2026)

Alle 21 Tests ohne Fehler, neu dabei `projekte_test` (135 Prüfungen: Aufträge verschieben, Bauplätze, große Bestellungen, Einkauf, Rang, alle sechs Gastdörfer bei wenig und viel Freundschaft). `auswahl_test` (3035) prüft, dass ein Klick auf den Hügeln das gezeichnete Feld trifft und kein Hang sich überdeckt; `runtime` prüft Gespräch, Speichern und Heimkehr beim Besuch. `display.gd` ohne Fehler; es erwartete bisher noch den alten Vollbildmodus. Leistung: 30,34 ms je Spielsekunde bei 729 Gebäuden und 169 Waldlingen (Budget 82,5 ms). Die Kopie des Spielstands des Besitzers (Stufe 31) lädt.

Bildprüfung: `tests/qa_nachbarn.gd`, `qa_huegel.gd`, `qa_projekte.gd`, `qa_besitzer.gd`. Nicht geprüft: Bildrate, Spielspaß und Balance durch Menschen.

## Dorfmitte und Fotomodus (20. Dezember 2026)

Neu `mitte_test` (53 Prüfungen: Linde, Ausruhen, Treffpunkt, Wahrzeichen und Weg in allen sechs Nachbardörfern, Fotomodus mit Rückkehr und freien Dateinamen). Bildprüfung `tests/qa_mitte.gd`: alle Jahreszeiten, Nacht, sechs Nachbardörfer bei Tag und Nacht, gespeichertes Foto ohne Leiste und Symbole.

## Wetter (20. Dezember 2026)

Neu `wetter_test` (1784 Prüfungen: Kalender über 1200 Dorftage, Regen gießt alle gesäten Beete, 20 Sekunden nach Beginn eines Gewitters ist niemand mehr im Freien, danach arbeiten alle weiter, Pilze nie auf Wegen, Wasser oder Gebäuden, Speichern im Gewitter, alte und kaputte Spielstände). Der Testspieler schafft die Aufträge mit Regen in 3225 statt 4205 Sekunden Spielzeit. Bildprüfung `tests/qa_wetter.gd`. Nicht geprüft: wie Regen und Donner klingen.

## Feste (21. Dezember 2026)

Neu `feste_test` (Dorfjahr bei einfachem und vierfachem Tempo mit Laden mitten im Fest, Wunsch und Belohnung genau einmal, Abend mit und ohne Dorflinde, alle vier Wirkungen, Geschenke, Sammelbuchseite, alte und kaputte Spielstände). Gefunden und behoben: Durch die Festtage wäre die Sternschnuppennacht nie mehr gekommen; der Tanz war so klein, dass man ihn nicht sah; ein Fest mit 142 Waldlingen kostete 107 ms je Spielsekunde (Budget 82,5), jetzt etwa 30. `perf` misst das Fest seither mit. Bildprüfung mit `qa_feste`. Der Testspieler braucht 3391 Sekunden Spielzeit. Nicht geprüft: Bildrate auf dem Laptop, Spielspaß.

## Nachbardörfer (21. Dezember 2026)

Neu `nachbarn_test`: alle 30 Kapitel bis zum Ende gespielt, mit Speichern und Laden mitten in jeder Aufgabe; 1000 zufällige Dörfer ohne unlösbare Aufgabe; gleiche Gesichter bei jedem Besuch; 60 Gespräche ohne direkte Wiederholung; 24 Besucher in allen vier Arten, auch eingebaut, alle verlassen die Karte; alte und kaputte Spielstände. Bildprüfung mit `qa_nachbarn`. Nicht geprüft: ob die Texte Spaß machen.

Der Testlauf startet die Tests jetzt nebeneinander (rund 40 Sekunden statt über drei Minuten); `minispiele_test` nimmt dafür einzelne Abschnitte an.

## Familien und Alter (21. Dezember 2026)

- `familien_test` (223 Prüfungen): Paare, jeder Tag der Kindheit mit Speichern und Laden, Schule, Vorrang beim freien Bett, Abriss in drei Lebensphasen, alte und kaputte Spielstände, fünf Dorfjahre vollständig gerechnet.
- `alter_test` (427 Prüfungen): Altern, Festtage, Schutz durch ein angenommenes Anliegen, Abschied in rund 30 verschiedenen Tätigkeiten (10 davon mit Ware in der Hand), alle besonderen Bewohner, zwanzig Dorfjahre im Zeitraffer (zehn Sekunden je Tag gerechnet, der Rest übersprungen).
- `runtime` prüft Umbenennen, Familienzeile, Abschied bei offenem Fenster und die Abriss-Rückfrage.
- Kopie des Besitzer-Spielstands über zwanzig Dorfjahre im Zeitraffer: immer 36 Waldlinge, erster Abschied nach 16 Dorftagen, danach 3 bis 9 je Jahr.

Nicht geprüft: ob Tempo und Stimmung der Abschiede gefallen, und ob die Nahrung über Jahre ohne Zutun reicht (der Test ernährt das Dorf wie ein Spieler, der erntet).

Nachtrag: `familien_test` (Abschnitt `games`) prüft Fangen, Ball, Geschichte und Laden mitten im Spiel; `alter_test` (`apprentice`) Lehre, Übernahme und Ersatz; `feste_test` Sitzplätze an der Tafel und den Lichterzug samt Laden unterwegs; `runtime` das Zuklappen der Gruppen. Bildprüfung mit `qa_lebendig`.

Nachtrag Pflücken: `ernte_test` (Abschnitt `pickers`) prüft für Obstbaum, Beerengarten und wilden Apfelbaum, dass jemand kommt, die Früchte schwinden, jede Ware nur einmal gezählt wird und ohne freien Waldling alles bleibt wie zuvor. Bildprüfung mit `qa_pfluecken`.

Nachtrag Bewegungen: `ernte_test` (`pickers`) prüft jetzt auch Beete mit Korn (Sichel) und Karotten (Schaufel): jemand kommt, währenddessen sät niemand, danach wird wieder gesät, keine Ware wird doppelt gezählt. `residents_test` prüft, dass jede Werkstatt eine vorhandene Bewegung mit Statustext hat und dass nachts nur schläft, wer nichts zu tun hat (ein nachts angelegtes Beet wird gesät, morgens sind alle auf). `familien_test` (`childhood`) prüft, dass Schulkinder sitzen und zur Schule schauen. Bilder aus `tests/qa_bewegungen.gd` (`build/qa/bewegung_*.png`) für alle sieben Werkstätten, beide Beet-Ernten, Schule und Nacht mit dem Auge geprüft. Nicht geändert: Der Igel zeigt von hinten weiter nur zwei Pfoten; das gemalte Bild von hinten hat nur zwei, dafür wäre ein neues Bild nötig.

Nachtrag besondere Waldlinge: `residents_test` (`specialists`) prüft, dass die Holzmeisterin an der Forsthütte zusätzlich arbeitet, nicht als Arbeitskraft zählt und sich nicht von Hand zuteilen lässt, und dass ohne eigene Werkstatt nur die Gärtnerin ein Beet sät.

Nachtrag Geschichte und Tipps: `tests/leitfaden_test.gd` prüft für alle 38 Teile und das Ende, je mit leerem und vollem Lager, dass es Aufgabe, Text und brauchbare Tipps gibt, dass Pause und Hunger zuerst genannt werden, dass ein Ziel einmal zahlt und dass die Stelle gespeichert wird (auch aus älteren Ständen). `tests/runtime.gd` prüft im Spiel die drei Schritte der Einführung, den Beginn der Geschichte, den Tipp nach 60 Sekunden ohne Fortschritt, einen anderen danach und das Aufklappen des Kastens. Bilder aus `tests/qa_leitfaden.gd` mit dem Auge geprüft.

Nachtrag Warenbilanz: `tests/bilanz_test.gd` prüft getrenntes Zählen von Zugang und Abgang, die Markierungen „wird knapp“ und „Lager voll“, den Tageswechsel, das Speichern (auch mit kaputten Zahlen und aus älteren Ständen) und dass nach dem Laden nichts doppelt zählt. Bild der Seite aus `tests/qa_bilanz.gd` mit der Kopie eines echten Dorfs geprüft.
