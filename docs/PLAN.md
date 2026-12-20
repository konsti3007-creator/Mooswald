# Ausbauplan Mooswinkel – endloses Dorf

Stand: 14. November 2026, nach Version 0.4.0. Dieser Plan wird Phase für Phase umgesetzt; jede Phase endet mit einer spielbaren, getesteten Fassung.

## 1. Was die APK zeigt (nur Prinzipien, nichts übernommen)

Untersucht wurden Hilfeseite, Texte im Programmcode, Dateiformate und die Fortschrittstabelle. Es werden **keine** Namen, Texte, Werte, Grafiken, Musik oder Daten übernommen – nur allgemeine Spielideen, die wir eigenständig umsetzen.

| Beobachtung in der APK | Was wir daraus machen |
| --- | --- |
| Beete mit Sortenwahl: über ein Dutzend Pflanzen (Beeren, Gemüse, Knollen, Kürbisse, Kirschen …), je mit eigener Wachstumszeit, Kosten, Ertrag und Mindeststufe | Kornbeet wird zum **Beet mit Sortenwahl**, 12+ eigene Pflanzen |
| Reife Pflanzen verderben, wenn man sie so lange stehen lässt, wie sie zum Wachsen brauchten; eine Sorte verdirbt nie | Sanftere Variante: **überreif** halbiert den Ertrag, nichts geht ganz verloren |
| Anzahl Beete an Zahl der arbeitenden Bewohner gekoppelt; jede Pflanze bindet einen Bewohner, bis sie reif ist | Bei uns schon über die Helfer gelöst; Beetzahl bleibt frei |
| Bauern-Figur gibt Ertragsbonus, wenn ihr Haus direkt an Beete grenzt | **Nachbarschaftsboni** für Spezialistenhäuser (Ilvi, später weitere) |
| Benannte Spezialisten mit wiederkehrendem Bonus (Symbol über dem Kopf, antippen) | Spezialisten erhalten **kleine Aufgaben/Belohnungen** mit Abklingzeit |
| Mini-Spiele: Backen (mehrere Schwierigkeitsstufen), Angeln, Bergbau (Goldnuggets, Edelsteine) | **Angeln, Schürfen, Backen** als optionale kurze Geschicklichkeitsspiele |
| Kleine Tiere (Schnecken, Raupen, Eichhörnchen, Frösche, Vögel) laufen herum und geben beim Antippen Erfahrung | **Wildtiere** als Leben in der Welt, antippbar mit kleinem Bonus |
| Labor mit Tränken in mehreren Farben, Forschungsgeschichten | Grundlage für **Forschung** (bei uns Schule/Universität) |
| Erfahrungskurve mit 34 Stufen, am Anfang stark (≈ ×2,3 je Stufe), später flach (≈ ×1,14) | Unsere **endlose Kurve**: früh zügig, später langsam, aber nie zu Ende |
| Hauszahl pro Stufe begrenzt, Häuser ausbaubar, Brücken erschließen neues Land | **Gebietserweiterungen ohne Ende** (neue Lichtungen, Flussufer, Berge) |
| Freunde besuchen, Geschenke (online) | Offline-Ersatz: **Handel mit erfundenen Nachbardörfern** |
| Echtgeldwährung für Abkürzungen | Bleibt bei uns ausgeschlossen |

## 2. Kein Endlevel – Aufbau des Endlos-Spiels

1. **Unbegrenzte Dorfstufen**: Erfahrung je Stufe nach einer Formel statt einer Tabelle (früh schnell, später langsam, z. B. `100 · Stufe^1,55`). Jede Stufe bringt etwas: neues Gebäude, Rezept, Pflanze, Bauplatz oder Forschungspunkt.
2. **Dorfwünsche statt fester Auftragsliste**: Nach der Einführungskampagne erzeugt das Spiel laufend neue Wünsche aus dem aktuellen Dorf („12 Kürbisse für das Herbstfest“, „Baue eine zweite Schmiede“), Schwierigkeit wächst mit der Stufe. Immer 3 zur Auswahl, einer darf getauscht werden.
3. **Gebiete ohne Ende**: Die Karte wächst in Abschnitten (Lichtungen, Flussaue, Moor, Hügel, Bergwerk-Tal). Jeder Abschnitt hat eigene Natur und Rohstoffe. Spätere Abschnitte werden aus festen Bausteinen erzeugt.
4. **Meisterforschung**: Nach dem Forschungsbaum gibt es wiederholbare Meisterstufen (z. B. +2 % Ertrag je Stufe).
5. **Jahreszeiten und Ereignisse**: Frühling bis Winter verändern Wachstum, Fischfang, Tierprodukte; Ereignisse wie Markttag, Sturm, Wanderhändler, Erntefest.
6. **Dorfchronik und Auszeichnungen**: Sammlungen (alle Pflanzen geerntet, alle Fische gefangen), Dorfruf in Sternen.
7. **Wachsende Ansprüche**: Bewohner wünschen sich ab bestimmten Größen Kleidung, Werkzeuge, Bildung, Feste – dadurch braucht ein großes Dorf immer neue Ketten.

## 3. Natur und Rohstoffe

| Neue Natur | Liefert | Wer arbeitet |
| --- | --- | --- |
| Erzadern im Hügelland (Kupfer, Eisen, Zinn; selten Silber, Gold) | Erz | Bergleute |
| Lehmufer am Bach | Lehm | Lehmstecher |
| Sandbank | Sand | Sandsammler |
| Fischgründe in Teich, Bach, See | Fische (mehrere Arten, Jahreszeiten) | Angler |
| Pilzringe im Schatten | Pilze | Sammler |
| Kräuterwiesen | Kräuter | Kräuterkundige |
| Wilde Obstbäume, Haselsträucher | Äpfel, Nüsse | Sammler |
| Schilf am Ufer | Schilf (Dächer, Körbe) | Korbflechter |
| Kristallgrotte (spätes Gebiet) | Kristalle | Bergleute |

**Metalle und was daraus wird**: Holz → Holzkohle (Köhlerei); Erz + Holzkohle → Barren (Schmelze); Barren → Werkzeuge, Nägel, Beschläge (Schmiede); Silber/Gold → Schmuck (Goldschmied, teure Handelsware); Sand → Glas (Glashütte) für Laternen, Fenster, Gläser; Lehm → Ziegel und Krüge (Töpferei). Werkzeuge werden selbst zum Bedarf: Werkstätten arbeiten mit gutem Werkzeug schneller, Ausbauten brauchen Nägel und Ziegel.

## 4. Beete mit Sortenwahl

Beim Anlegen oder nach der Ernte wählt man die Sorte; die Helfer säen sie (Säen-, Gieß- und Ernteanimationen gibt es schon, je Pflanze eigene Pflanzenbilder):

Korn · Karotten · Zwiebeln · Kartoffeln · Kohl · Tomaten · Kürbisse · Erdbeeren · Flachs (→ Leinen) · Sonnenblumen (→ Öl) · Kräuter · Saatmohn/Linsen (Nahrung) · später Goldknolle (seltene Wertpflanze, eigener Name).

Je Sorte: Wachstumszeit (1–20 Minuten), Saatkosten, Ertrag, Erfahrung, Mindeststufe, Jahreszeit. Überreif nach der doppelten Wachstumszeit: halber Ertrag. Fruchtwechsel gibt einen kleinen Bonus.

## 5. Tiere

- **Wildtiere** (kein Nutzen außer Freude und kleinem Bonus beim Anklicken): Eichhörnchen, Igel, Schnecken, Raupen → Schmetterlinge, Frösche am Teich, Vögel, Rehe am Waldrand, springende Fische.
- **Hoftiere** (nur Produkte, niemand wird geschlachtet): Hühner → Eier, Schafe → Wolle, Ziegen → Milch → Käse, Esel → schnellere Transporte (tragen Lasten), Bienen (bereits Imkerei), Hofhund als Begleiter.
- Hoftiere brauchen Futter (Korn, Heu), Auslauf und eine Pflegekraft (Hirtin/Hirte). Eigene Bewegungen: grasen, laufen, schlafen, gemolken/geschoren werden – technisch ein **Vierbeiner-Rig** nach demselben Prinzip wie die Waldlinge.

## 6. Neue Berufe und Häuser

| Gebäude | Beruf | Herstellung | ab Stufe (Vorschlag) |
| --- | --- | --- | --- |
| **Anglerhütte** | Anglerin/Angler (wirft aus, wartet, holt ein) | Fische | 4 |
| Räucherkate | Räucherer | Fisch + Holz → Räucherfisch (Nahrung, Handel) | 6 |
| Hühnerhof | Hirtin | Korn → Eier | 5 |
| Schafweide + Scherhütte | Hirte | Futter → Wolle | 7 |
| Ziegenstall + Käserei | Käserin | Milch → Käse | 9 |
| Köhlerei | Köhler | Holz → Holzkohle | 8 |
| Bergwerk | Bergleute | Erz, Kristalle | 10 |
| Schmelze | Schmelzer | Erz + Kohle → Barren | 10 |
| Schmiede | Schmiedin | Barren → Werkzeug, Nägel | 11 |
| Goldschmiede | Goldschmied | Silber/Gold → Schmuck | 16 |
| Lehmgrube + Töpferei | Töpfer | Lehm → Ziegel, Krüge | 8 |
| Glashütte | Glasbläserin | Sand + Kohle → Glas | 12 |
| Weberei | Weber | Wolle/Flachs → Stoff | 12 |
| Schneiderei | Schneiderin | Stoff → Kleidung (Bewohnerwunsch) | 13 |
| Ölmühle | Müller | Sonnenblumen → Öl (Laternen, Küche) | 9 |
| Kräuterkate | Kräuterkundige | Kräuter → Heiltee, Salben | 7 |
| Konditorei | Konditor | Mehl + Eier + Beeren → Kuchen | 10 |
| Lagerhaus | Lagerist | Lagergrenzen erhöhen | 6 |
| Wagnerei | Wagner | Holz + Nägel → Handkarren (schnellere Träger) | 12 |
| Rathaus / Gemeindekasse | Kämmerer | Haushalt, Steuern, Kredite | 8 |
| Handelskontor + Bootssteg | Händler | Handel mit Nachbardörfern | 9 |
| Schule → Bibliothek → Universität → Akademie | Lehrer, Gelehrte | Forschung | 8 / 12 / 15 / 22 |

Weitere besondere Bewohnerhäuser (je ein benannter Waldling mit Effekt): Anglerin, Schmiedin, Hirtin, Gelehrter, Kämmerin.

## 7. Forschung: Schule, Universität, Akademie

- **Schule** (ab Stufe 8): Lehrkraft unterrichtet; erzeugt Wissen, verbraucht Papier (aus Holz/Leinen) und Tinte (Beeren).
- **Bibliothek** (ab 12): mehr Wissen, schaltet höhere Forschungen frei.
- **Universität** (ab 15): Gelehrte forschen an mehreren Themen gleichzeitig.
- **Akademie** (ab 22): Meisterforschungen ohne Ende.

Forschungszweige: Landwirtschaft (Sorten, Bewässerung, Fruchtwechsel) · Forst und Bergbau (Erzarten, tiefere Stollen, Nachpflanzen) · Handwerk (Rezepte, schnellere Werkstätten) · Tiere (Zucht, Futter) · Logistik (Karren, Wegebonus, Lager) · Finanzen (Zinsen, Kreditrahmen, Steuern) · Kultur (Feste, Zufriedenheit). Forschung läuft sichtbar: Bewohner sitzen an Pulten, lesen, schreiben.

## 8. Staatsfinanzen: Gemeindekasse und Schulden

- **Gemeindehaushalt**: Einnahmen (Verkäufe, Aufträge, Abgabe pro Haushalt nach Zufriedenheit) und Ausgaben (kleiner Unterhalt pro Gebäude, Löhne der Lehrkräfte, Zinsen). Tagesübersicht im Rathaus.
- **Kredite** bei der „Waldsparkasse“: drei Größen, Zins pro Spieltag, Laufzeit, automatische Tilgung. Kreditrahmen hängt von Einnahmen und Bonität ab.
- **Bonität**: pünktlich zahlen hebt sie, Verzug senkt sie. Bei Überschuldung: keine neuen Kredite, Zufriedenheit sinkt, Pfändung entbehrlicher Waren – **nie ein Spielende**.
- Forschung „Finanzen“ senkt Zinsen und erweitert den Rahmen; Schuldverschreibungen der Gemeinde als spätes Werkzeug.

## 9. Handel mit anderen Dörfern (offline)

- **Landkarte** mit 6–8 erfundenen Nachbardörfern (eigene Namen, eigener Charakter: Fischerdorf, Bergdorf, Weindorf ohne Wein, Marktstadt …).
- Jedes Dorf hat **Angebot und Nachfrage**; Preise ändern sich mit Menge und Jahreszeit.
- **Karawanen und Boote**: Händler bringen Waren hin (Reisezeit, sichtbar losziehend), kommen mit Münzen oder Tauschwaren zurück.
- **Beziehung** zu jedem Dorf: steigt mit Lieferungen, schaltet Sonderwaren, bessere Preise, Handelsrouten (wiederkehrende Lieferungen) frei.
- Aufträge der Nachbarn ersetzen und erweitern die heutigen Handelsaufträge.

## 10. Reihenfolge der Umsetzung

Jede Phase ist für sich spielbar, wird getestet (Regeltests, Komplettdurchlauf, Bildprüfung) und dokumentiert.

| Phase | Inhalt | Abnahme |
| --- | --- | --- |
| **1 Fundament** (✓ 0.5, Lagergrenzen offen) | Waren, Rezepte, Gebäude und Pflanzen als Datentabellen statt im Code; Lageransicht mit Kategorien; endlose Stufenkurve; generierte Dorfwünsche; Balance-Korrektur der 0.4; Warteplätze für Bewohner | Bot spielt 3 Stunden ohne Ende und ohne Sackgasse; Stufenzeiten im Zielkorridor |
| **2 Felder und Angeln** (✓ 0.6, Minispiel offen) | Beete mit Sortenwahl (8 Pflanzen), überreif, Anglerhütte mit Auswerfen/Drill-Animation, Fischarten, Räucherkate, Angel-Minispiel optional | Jede Sorte einmal gepflanzt/geerntet; Angler fängt sichtbar |
| **3 Tiere** (✓ 0.7, Esel/Hund offen) | Wildtiere; Vierbeiner-Rig; Hühnerhof, Schafweide, Ziegen/Käserei; Hirtenberuf | Tiere laufen, grasen, liefern Produkte; Sortierung mit Gebäuden korrekt |
| **4 Rohstoffe und Metall** (✓ 1.0) | Hügelland-Gebiet; Erz, Lehm, Sand; Köhlerei, Bergwerk, Schmelze, Schmiede, Töpferei, Glashütte, Goldschmied; Werkzeug als Bedarf | Vollständige Kette Erz → Werkzeug im Spiel sichtbar |
| **5 Forschung** (✓ 1.0) | Schule, Bibliothek, Universität, Akademie; Forschungsbaum; Meisterforschung | Forschung schaltet Inhalte frei; Bewohner forschen sichtbar |
| **6 Gemeindekasse** (✓ 1.0) | Haushalt, Unterhalt, Abgaben, Kredite, Bonität, Überschuldung ohne Spielende | Bot nimmt Kredit, tilgt, gerät testweise in Verzug und erholt sich |
| **7 Nachbardörfer** (✓ 1.0) | Landkarte, Kontor, Karawanen/Boote, Preise, Beziehungen, Handelsrouten | Handel über mehrere Spieltage stabil, keine Geldmaschine |
| **8 Endloser Inhalt** (✓ 1.0) | Jahreszeiten (✓ 0.5 inkl. Grafik), Ereignisse, erzeugte Gebietsabschnitte, Chronik, weitere Spezialisten | Bot spielt 10 Stunden; Dorf wächst ohne Leerlauf |
| **9 Veröffentlichung** (teilweise 1.0: Hilfe, Skalierung, Leistung; Bilder, Installer, Android offen) | Grafiken aller neuen Objekte, Leistung großer Dörfer, Tutorial je System, Installer; danach Android | Abnahme durch menschliche Spieltests |

## 11. Offene Entscheidungen

Mit 1.0 nach den Vorschlägen entschieden; die Entscheidungen stehen in [STATUS.md](STATUS.md).

1. **Grafiken**: Für rund 30 neue Gebäude, 13 Pflanzen und 10 Tiere braucht es Bilder. Optionen: (a) KI-generierte Atlanten im bestehenden Stil (Prompt-Vorlage in ART.md), Erzeugung durch dich oder ein Bildwerkzeug; (b) im Code gezeichnet wie die Waldlinge (einheitlich, aber schlichter); (c) gemischt: Tiere und Pflanzen im Code, Gebäude als Atlas.
2. **Verderben**: Ertrag halbieren (Vorschlag) oder ganz verlieren wie im Vorbild?
3. **Unterhaltskosten** für Gebäude einführen? Ohne laufende Ausgaben sind Schulden kaum sinnvoll.
4. **Härte bei Überschuldung**: nur Einschränkungen (Vorschlag) oder auch Verlust von Gebäuden?
5. **Hoftiere** nur mit Produkten, ohne Schlachtung (Vorschlag)?
6. **Minispiele** (Angeln, Schürfen, Backen) gewünscht oder lieber alles automatisch?

## 12. Minispiele ausbauen (M1 bis M4 gebaut)

**Stand Dezember 2026:** Alle sechs Spiele sind gebaut (M1, M2, M4). Auf Wunsch des Besitzers wurden M2 und M4 vor der Abnahme des Angelns gebaut; sein Urteil zu allen Spielen steht aus. Abweichungen vom Plan: neun statt zehn Rezepte und keine Stammgäste; das Meisterstück gibt der Schmiede eine Stunde Tempo statt allen Werkstätten einen Tag; die Wünsche beim Dorffest hängen nicht von der Jahreszeit ab. M3 ist seit dem 17. Dezember 2026 gebaut: Sammelbuch mit vier Seiten (Fische, Schätze, Rezepte, Sterne) und je einem Geschenk, Tagesaufgabe nach dem Kalendertag, die den Lohn der Runde verdoppelt. Statt „Kristalle“ zählt die Seite alle sechs Schätze beim Schürfen; die vierte Seite verlangt drei Sterne in jedem Spiel. Offen ist die Prüfung auf einem echten Touchscreen.

**Ausgangslage vor M1.** Die drei Minispiele sind 460 × 320 Pixel große, im Code gezeichnete Kästchen. Angeln und Backen sind dasselbe Spiel: ein Strich läuft über einen Balken, man klickt einmal im richtigen Moment, dreimal hintereinander, nach 10 bis 15 Sekunden ist Schluss. Schürfen ist ein Suchfeld mit 12 Kacheln. Es gibt keine gemalten Bilder, keinen Waldling, keine Entscheidung und keinen Grund, es ein zweites Mal zu spielen. Die Belohnung (höchstens 8 Fische, 6 Erz oder 6 Brote) ist in einem großen Dorf bedeutungslos. Im Spielstand des Besitzers wurde in 110 Dorftagen genau eines gespielt.

**Ziel.** Jedes Minispiel ist eine eigene kleine Szene von 1 bis 3 Minuten mit eigener Spielidee, gemaltem Hintergrund, dem zuständigen Waldling im Bild und einer Belohnung, die auch in großen Dörfern zählt. Minispiele bleiben freiwillig: Das Dorf läuft ohne sie.

### Gemeinsame Grundlage (zuerst bauen)

- **Große Bühne** statt Kästchen: fast bildschirmfüllend, gemalter Hintergrund, Ansage, Ergebnis mit ein bis drei Sternen, „Noch einmal“, Abbruch jederzeit.
- **Belohnung wächst mit**: Menge nach Dorfstufe und Ausbaustufe des Gebäudes; drei Sterne geben zusätzlich eine Stunde Tatendrang für dieses Gebäude (+25 % Tempo).
- **Bestwerte und Sammelbuch** im Dorfbuch: gefangene Fischarten, gefundene Kristalle, gelungene Rezepte. Vollständige Seiten geben eine Deko, die es nicht zu kaufen gibt.
- **Tagesaufgabe**: ein Minispiel am echten Kalendertag mit Sonderziel und doppelter Belohnung; wer aussetzt, verliert nichts.
- Maus und Finger gleichwertig, keine Reaktionszeiten unter 0,3 Sekunden, Stufe „Leicht“ ohne Zeitdruck.

### Die Spiele

| Spiel | Neue Spielidee | Warum man es wieder spielt |
| --- | --- | --- |
| **Angeln** (Anglerhütte) | Fischschatten schwimmen im gemalten Teich. Auswerfen: Richtung und Weite ziehen. Beim Drill halten und loslassen, damit die Schnur nicht reißt. | 8 Fischarten je nach Jahreszeit, Tageszeit und Köder; Größenrekorde |
| **Schürfen** (Bergwerk) | Querschnitt durch den Berg: Schacht graben, Adern folgen, Lampenöl einteilen, lockeres Gestein stützen. Entscheiden: umkehren oder tiefer? | Zufällige Stollen, seltene Kristalle ganz unten |
| **Backen** (Ofenstube) | Bestellungen kommen an die Theke: Zutaten in der richtigen Reihenfolge, kneten, in den Ofen, mehrere Bleche gleichzeitig im Blick. | 10 Rezepte zum Freischalten, Stammgäste mit Vorlieben |
| **Schmieden** (Schmiede, neu) | Rhythmusspiel: Das Eisen glüht, Hammerschläge im Takt, rechtzeitig nachheizen. | Gütestufen; ein Meisterstück gibt den Werkstätten einen Tag lang mehr Tempo |
| **Schafe hüten** (Gehege, neu) | Mit dem Hund ausgebüxte Tiere ins Gehege treiben. | Jedes Mal andere Wiese, später mehrere Tierarten |
| **Dorffest** (Rathaus, neu) | Laternen und Stände auf dem Platz anordnen, damit die Wünsche der Gäste zusammenpassen (ruhiges Knobelspiel). | Verstärkt das Dorffest, neue Wünsche je Jahreszeit |

### Reihenfolge und Abnahme

| Schritt | Inhalt | Abnahme |
| --- | --- | --- |
| M1 | Bühne, Sterne, mitwachsende Belohnung, **Angeln neu** | Spieltest durch den Besitzer: Macht eine zweite Runde Spaß? Erst danach weiter |
| M2 | Schürfen und Backen neu | Keine zwei Spiele mit derselben Eingabe |
| M3 | Sammelbuch, Tagesaufgabe | Alte Spielstände laden, Fortschritt bleibt erhalten |
| M4 | Schmieden, Schafe hüten, Dorffest | Regeltests je Spiel, Fensterprüfung, Touch auf einem echten Gerät |

**Bilder:** für M1 etwa 12 (Teich in vier Jahreszeiten, 8 Fische), für M2 etwa 25 (Stollen, Kristalle, Backstube, Zutaten, Brote), für M4 etwa 20. Gemessen dauert ein Bild auf diesem Rechner rund 1 bis 2,5 Minuten, gerechnet mit zwei Fassungen je Motiv also gut 2 Stunden Rechenzeit für M1 und M2 zusammen; Freistellen und Einbau kommen dazu.

## 13. Ziele für große Dörfer

**Befund (Spielstand des Besitzers, Dezember 2026):** Stufe 31, 36 Waldlinge, 110 Dorftage, 35 329 Münzen, aber kein Rathaus, keine Schule, kein Handelskontor, keine Forschung. Die zweite Hälfte des Spiels war freigeschaltet, der Hinweis darauf stand aber hinter anderen Tipps und kam nie zum Zug. Außerdem gab es selbst mit allen Gebäuden zu wenig, wofür sich große Beträge lohnen.

**Umgesetzt:** Alle Forschungen kosten zusätzlich Münzen, fünf weitere Forschungen und zwei weitere endlose Meisterforschungen, fünf Großprojekte des Rathauses (Münzen und viele Waren, das letzte endlos), ein Tipp bei gut gefüllter Kasse.

**Weitere Ideen (alle gebaut, 20. Dezember 2026):**

1. ✓ Großprojekte auf der Karte sichtbar machen: Bauplatz, Waldlinge tragen die Waren hin, fertiges Wahrzeichen. Das braucht fünf Bilder.
2. ✓ Ausbaustufen 4 und 5 für Gebäude (ab Dorfstufe 14 und 20), bezahlt mit Münzen, Ziegeln, Glas und Werkzeug je Feld des Gebäudes (gebaut am 17. Dezember 2026). Besondere Häuser und Deko bleiben ohne Ausbau.
3. ✓ Aufträge der Nachbardörfer über mehrere Tage (zum Beispiel 300 Brote für ein Fest).
4. ✓ Dorfrang (Weiler, Dorf, Marktflecken, Waldstadt) mit Bedingungen aus Einwohnern, Forschung und Freundschaften statt nur Erfahrung.
5. ✓ Die Auftragsreihe nicht mehr an einem einzelnen Auftrag hängen lassen: „Später“ verschiebt ihn.
6. ✓ Nachbardörfer besuchen: Waldkarte, sechs eigene Dörfer, Gespräche, kleiner Einkauf.
7. ✓ Hügel heben sich sichtbar.

## 14. Waldlinge, Auswahl und Moos-Holz-Look (✓ gebaut)

**Wunsch des Besitzers (17. Dezember 2026):** sehen, welcher Waldling welcher Arbeit nachgeht; Waldlinge mit eigenen Aufgaben für den Spieler; Bäume hinter Bäumen besser auswählen, Auswahl sichtbar hervorheben; alle Fenster einheitlich in Moos und Holz; Aussaat mit Pflanzenbildern; nach dem Säen sehen, ob ein Waldling kommt, ob keiner frei ist und wie lange es dauert.

**Befund:**

- Im Spielstand des Besitzers (Stufe 31) haben alle 36 Waldlinge einen festen Arbeitsplatz, keiner ist für die Beete frei. Beete bekommen nur jemanden, der an seinem Arbeitsplatz gerade nichts zu tun hat. Gemessen über 15 Spielminuten mit zwölf Beeten, die jede Minute gleichzeitig reif wurden (Belastungsprobe): Ein leeres Beet wartete im Mittel 15 Sekunden auf einen Waldling, im schlimmsten Fall 84; Weg und Säen dauerten danach im Mittel 14, höchstens 41 Sekunden.
- Was man sieht und was man anklickt, passt nicht zusammen: Der Klick trifft das gemalte Bild (`building_at`), das Schild unter der Maus gilt aber dem Bodenfeld (`game.hover`). Hervorgehoben wird nichts, und ein verdeckter Baum ist nur an seinen sichtbaren Stellen erreichbar.
- Farben und Rahmen der Oberfläche stehen fast alle in `_theme()` in `game.gd`. Nicht erfasst sind Fenstertitel (graue Standardleiste), Auswahllisten, Regler, Rollbalken, Schilder auf der Karte und die Karten der Minispiele.

### W1 Auswahl sichtbar machen (✓ gebaut)

- Das Objekt unter der Maus bekommt einen leuchtenden Umriss entlang des gemalten Bildes, dazu sein Bodenfeld und ein Schild mit Namen. Ein fester Kasten um das Bild würde sich im dichten Wald überlappen; deshalb Umriss plus Bodenfeld.
- Umriss, Schild und Klick fragen dieselbe Stelle: Hervorgehoben ist immer genau das, was der Klick trifft.
- Verdecktes erreichen: Nochmaliges Klicken auf dieselbe Stelle wählt das nächste Objekt dahinter. Was vor dem gewählten Objekt steht, wird wie bisher durchsichtig.
- Farben: hell für Auswählen, rot für Abreißen, blau für Verschieben. Auf dem Touchscreen gibt es kein Überfahren; dort zeigt der erste Tipp den Umriss.
- **Abnahme:** Im dichten Wald ist jeder Baum mit höchstens so vielen Klicks erreichbar, wie Objekte übereinander liegen; der Umriss stimmt an allen geprüften Stellen mit dem Klickergebnis überein. Beete säen und ernten weiter wie bisher.

### W2 Moos-Holz-Look für alle Fenster (✓ gebaut, Rahmen mit Farn und Pilzen; zwei andere liegen bereit)

- Gemalter Rahmen: dunkles Holz mit Moos an den Ecken, innen helles Pergament, damit Text gut lesbar bleibt. Knöpfe als Holzbrettchen, gewählte Reiter mit Moos, Titel auf einem Holzschild.
- Gilt für: obere Leiste, Bauleiste und Baumenü, rechte Seite, Dorfbuch, Optionen, Menü, Hilfe, Rückfragen, Hinweise an der Maus, Auswahllisten, Regler, Häkchen, Rollbalken, Meldungen, Schilder auf der Karte, Minispiele.
- Alles bleibt an einer Stelle; `_theme()` zieht dafür in eine eigene Datei `scripts/ui/look.gd`, damit auch Karte und Minispiele dieselben Teile benutzen.
- Bilder: etwa sechs Teile (Rahmen, Titelschild, Knopf, Reiter, Listenzeile, Regler), einzeln nacheinander erzeugt. Zuerst drei Entwürfe am echten Dorfbuch, der Besitzer wählt einen aus.
- **Abnahme:** Vorher-Nachher-Bilder aller Fenster, keine graue Standardleiste mehr, Text in jedem Fenster gut lesbar, `tests/display.gd` von 1024 × 768 bis 1920 × 1200 und 150 % Größe ohne Fehler.

### W3 Aussaat mit Bildern und Ankunftszeit (✓ gebaut)

- Statt der Auswahlliste ein Feld aus Kacheln, eine je Pflanze: Bild, Name, Wachstumszeit, Ertrag, Saatgutpreis. Die gewählte Sorte ist markiert, noch nicht freigeschaltete sind grau mit Stufe. „Für alle Beete“ bleibt.
- Das Beet sagt, was los ist, im Fenster und als Schild auf der Karte:
  - „Farnwin ist unterwegs, da in 0:12“ (aus Restweg und Tempo des Waldlings berechnet), danach „Farnwin sät“
  - „Kein Waldling frei: alle 36 haben zu tun“, dazu „voraussichtlich in etwa 0:40“, geschätzt aus den laufenden Arbeitsgängen; wenn das nicht geht, ohne Zahl
  - „Es fehlen 5 Münzen Saatgut“, „Kein Weg zum Beet“, „Pausiert“
  - Hinweis, dass ein weiterer Klick sofort von Hand sät
- **Waldlinge säen nur noch, geerntet wird von Hand** (Entscheidung des Besitzers, 17. Dezember 2026). Sie ernten keine Beete, Beerengärten und Obstbäume mehr; Reifes bleibt stehen, bis der Spieler klickt. Gießen bleibt, es ist keine Ernte.
- **Reife Beete verderben in echter Zeit, auch wenn das Spiel geschlossen ist** (Entscheidung des Besitzers, 17. Dezember 2026; bisher wurde in der Abwesenheit nichts überreif). Vorschlag für die Fristen: voller Ertrag so lange, wie die Sorte zum Wachsen brauchte, mindestens zehn Minuten; danach genauso lange halber Ertrag; danach verwelkt, kein Ertrag, das Beet muss neu gesät werden. Beispiele: Korn 10 + 10 Minuten, Sonnenblumen 30 + 30 Minuten, Kürbisse 1 + 1 Stunde.
- Das Beet zeigt die Restzeit („reif, noch 0:24:10 frisch“) und hat eigene Bilder für überreif und verwelkt. Die Sortenkacheln nennen Wachstumszeit und Haltbarkeit; die Begrüßung nach einer Pause sagt, was reif, überreif und verwelkt ist.
- Für Beerengärten und Obstbäume gilt dieselbe Frist (Wunsch des Besitzers vom Dezember 2026): Danach fallen Beeren und Obst ab, und die Pflanze setzt neu an. Neu pflanzen muss man nicht, die Winterruhe bleibt. Bei vorhandenen Spielständen beginnt die Frist erst mit dem ersten Laden der neuen Fassung.
- Viele reife Beete: Klick auf ein Beet erntet es, Ziehen mit gedrückter Maus oder dem Finger erntet alle überstrichenen. Reife Beete sind auf der Karte deutlich markiert.
- **Säen geht vor:** Ein leeres Beet ruft den nächsten Waldling, der seinen Arbeitsgang beendet hat, auch wenn er einen festen Arbeitsplatz hat; danach geht er zurück. Feste Beethelfer sind damit nicht nötig.
- Prüfen: Reicht die Nahrung ohne automatische Ernte? Wenn der Spieler länger nicht erntet und alles verwelkt, soll das Dorf langsamer werden, aber nicht stehen bleiben (Langzeit-Bot mit und ohne Handernte).
- **Abnahme:** Die angezeigte Ankunft weicht in der Simulation höchstens zwei Sekunden vom wirklichen Eintreffen ab, solange der Weg nicht umgebaut wird; jeder Grund kommt in einem Test vor.

### W4 Wer macht was (✓ gebaut)

- **Liste aller Waldlinge** (Reiter „Bewohner“, groß als eigenes Fenster): Bild, Name, Arbeitsplatz, aktuelle Tätigkeit als Symbol und Text, Kraft. Sortierbar nach Arbeitsplatz oder Tätigkeit, Untätige oben. Klick springt zum Waldling, „Folgen“ hält ihn im Bild.
- **Auf der Karte:** kleines Symbol über dem Kopf (Axt, Korb, Gießkanne, Brot …), abschaltbar. Beim ausgewählten Waldling Name, Tätigkeit und eine Linie zu Ziel und Arbeitsplatz.
- **Am Gebäude:** Wer arbeitet hier, tut gerade was, ist wo? Klick auf den Namen springt hin; freie Plätze sind sichtbar.
- Arbeitsplatz von Hand zuweisen, wie vorgeschlagen; ohne Zuweisung verteilt das Spiel selbst.
- **Abnahme:** Symbol und Text stimmen für jede Tätigkeit; 180 Waldlinge bleiben im Leistungsbudget.

### W5 Aufgaben der Waldlinge (✓ gebaut)

- Bis zu drei Waldlinge haben gleichzeitig ein Anliegen. Über ihnen schwebt ein Ausrufezeichen; die Liste aus W4 und der Reiter „Aufträge“ zeigen sie ebenfalls. Ein Klick öffnet ein Gesprächsfenster mit Bild, Anliegen und Belohnung: „Mach ich“ oder „Ein andermal“.
- Kein Zeitlimit, keine Strafe. Die bisherigen 14 Aufträge und der Dorfwunsch bleiben daneben bestehen.

| Art | Beispiel | Was der Spieler tut |
| --- | --- | --- |
| Bringen | „Für Omas Kuchen fehlen mir sechs Pflaumen.“ | Waren aus dem Lager geben, Knopf im Gespräch |
| Suchen | „Ich habe meine Laterne im Wald verloren.“ | Glitzern auf der Karte finden und anklicken |
| Verschönern | „Eine Bank vor meinem Haus wäre schön.“ | Passende Deko in der Nähe des Hauses bauen |
| Ernten | „Ich möchte einmal Sonnenblumen sehen.“ | Sorte säen und ernten |
| Minispiel | „Zeig mir, wie man einen Hecht fängt!“ | Fisch fangen oder zwei Sterne holen |

- Anliegen passen zu Beruf, Jahreszeit und Dorfstufe und verlangen nur, was das Dorf schon kann.
- Belohnung: Münzen und Erfahrung, dazu Freundschaft mit diesem Waldling (bis fünf Herzen). Ab drei Herzen arbeitet er 10 % schneller, bei fünf schenkt er eine Deko, die es nicht zu kaufen gibt.
- Speicherung als neuer Abschnitt; ältere Spielstände laden und beginnen ohne Anliegen.
- **Abnahme:** Jede Art einmal vollständig im Test gespielt; nie ein unlösbares Anliegen in 1000 zufälligen Dörfern; Speichern und Laden mitten im Anliegen.

### Reihenfolge

W1 → W2 → W3 → W4 → W5, jede Stufe einzeln getestet und hochgeladen. W1 zuerst, weil es beim Spielen am meisten stört. W2 vor den neuen Fenstern, damit diese gleich richtig aussehen. W5 zuletzt, weil es Auswahl, Fenster und Waldling-Liste benutzt.

**Frage von Hand zuweisen:** nach dem Vorschlag gebaut (Teil von W4).
