# Plan: Lebendiges Dorf

Stand: 21. Dezember 2026. Gebaut: L0 Dorfmitte, L1 Fotomodus, L2 Wetter, L3 Feste, L4 Nachbardörfer, L5 Familien, L6 Alter und Abschied. Damit ist der Plan umgesetzt. Auftrag des Besitzers: lebendigere Nachbardörfer, Feste je Jahreszeit, Familien, Wetter mit Wirkung, Fotomodus; dazu Alter und Tod der Waldlinge.

**Zeitmaß:** Ein Dorftag dauert bei einfachem Tempo 4 Minuten, eine Jahreszeit 3 Dorftage (12 Minuten), ein Dorfjahr 12 Dorftage (48 Minuten). Alle Fristen unten rechnen damit.

## Reihenfolge

| Stufe | Inhalt | Warum an dieser Stelle | Neue Bilder |
| --- | --- | --- | --- |
| L0 | Dorfmitte: Linde im eigenen Dorf, ein Wahrzeichen in jedem Nachbardorf | Nachträglicher Wunsch des Besitzers; wird Festplatz für L3 | 7 |
| L1 | Fotomodus | Klein, unabhängig, sofort nützlich (auch für Prüfbilder) | 0 |
| L2 | Wetter mit Wirkung | Liefert „alle gehen nach Hause“, das die Familien später brauchen | 2 |
| L3 | Feste je Jahreszeit | Braucht das Wetter (kein Gewitter am Festtag); liefert „alle kommen zum Platz“ | 8 |
| L4 | Lebendigere Nachbardörfer | Liefert Spaziergänger ohne Arbeit (Besucher), die L5 für Kinder nutzt; Besucher kommen auch zu Festen | 0 |
| L5 | Familien | Größter Eingriff in die Bewohner, steht auf allem anderen | 0 |
| L6 | Alter und Abschied | Direkt nach den Familien: Erst wenn Kinder nachkommen, darf jemand gehen | 3 |

Jede Stufe wird einzeln gebaut, getestet, gesichert und hochgeladen. Nach L3 ist ein guter Punkt für eine Spielrunde des Besitzers.

## Regeln für alle Stufen

- **Keine Strafen:** Waldlinge sterben nur an hohem Alter (L6), nie durch Hunger, Wetter oder Fehler des Spielers. Nichts geht durch Wetter oder verpasste Feste verloren. Verpasstes kommt im nächsten Dorfjahr wieder.
- **Alte Spielstände laden:** Jede Stufe speichert in einem eigenen, freiwilligen Abschnitt. Fehlt er, beginnt sie leer. Kein neues Speicherschema.
- **Nichts Unlösbares:** Verlangt wird nur, was das Dorf schon herstellen kann (`Favors.reachable()` gibt es dafür schon).
- **Leistung:** `tests/perf.gd` bleibt im Budget (82,5 ms je Spielsekunde), auch mit Kindern, Besuchern und Regen.
- **Spiel geschlossen:** Beete wachsen wie bisher weiter. Wetter, Feste, Besuche und Kinder stehen solange still, damit niemand etwas versäumt.

---

## L1 Fotomodus

**So spielt es sich:** Taste F12 oder „Foto“ im Menü. Die ganze Oberfläche verschwindet, auch Schilder, Symbole, Umrisse, Raster und Landgrenzen. Karte schieben und zoomen geht weiter, das Dorf läuft oder steht wie vorher. Unten liegt nur eine kleine Leiste: „Bild speichern“ (Eingabetaste) und „Zurück“ (Esc). Die Leiste ist auf dem Bild nicht zu sehen. Danach nennt eine Meldung den Ort, mit Knopf „Ordner öffnen“.

**Speicherort:** Bilderordner des Benutzers, Unterordner „Mooswinkel“, Name mit Datum und Uhrzeit. Nie überschreiben. Ist der Ordner nicht beschreibbar, sagt das eine Meldung.

**Technik:** `game.gd` hat schon `panels_visible` (Tab-Taste); der Fotomodus setzt dasselbe und zusätzlich einen Schalter `photo`, den `world_view` für Schilder, Symbole und Linien abfragt. Funktioniert auch beim Besuch im Nachbardorf.

**Abnahme:** Bild enthält keine Oberfläche; zwei Bilder in derselben Sekunde überschreiben sich nicht; nach „Zurück“ ist alles wie vorher (offenes Baumenü, Tempo, Kamera); kein Foto während eines Minispiels.

---

## L2 Wetter mit Wirkung

**So spielt es sich:** Oben neben Tag und Uhrzeit steht ein Wettersymbol, beim Überfahren die Aussicht für morgen. Das Wetter wechselt weich.

| Wetter | Wann | Wirkung |
| --- | --- | --- |
| Sonne | meistens | wie bisher |
| Regen, 60 bis 100 Sekunden | Frühling und Herbst an etwa jedem zweiten Tag, Sommer seltener | gießt alle Beete: derselbe Vorteil wie Gießen von Hand (35 % schneller bis zur Ernte), zählt nicht doppelt |
| Gewitter, etwa 45 Sekunden | nur Sommer, höchstens einmal je Jahreszeit | wer draußen ist, geht nach Hause oder ins nächste Gebäude; wer in einer Werkstatt arbeitet, arbeitet weiter |
| Schneefall | Winter | nur zu sehen |

**Pilze:** Nach jedem Regen wachsen im Wald 4 bis 8 Pilzgruppen. Anklicken sammelt sie (wie das Ernten auch durch Ziehen). Sie bleiben einen Dorftag stehen und verschwinden dann. Neue Ware „Pilze“: zählt als Nahrung, lässt sich verkaufen und taucht in Anliegen auf. Alle Pilze sind essbar, Giftpilze gibt es nicht.

**Technik:**
- Neu `scripts/sim/weather.gd` mit kleiner Schnittstelle: `step`, `now`, `forecast`, `serialize`, `restore`. Das Wetter eines Tages ergibt sich aus Dorftag und Jahreszeit, ist also vorhersagbar und testbar.
- Regen setzt bei gesäten Beeten das vorhandene Feld `tended`. Waldlinge gießen dann von selbst nicht mehr.
- Gewitter: neue Aufgabe `shelter` in `residents.gd`, gebaut wie `rest`. Laufende Arbeit wird sauber abgebrochen (`abort_task` legt getragene Waren schon richtig zurück).
- Das vorhandene Zufallsereignis „Sturm“ fällt künftig mit einem Gewitter zusammen, statt bei Sonnenschein zu kommen.
- Pilze: Liste von Feldern im Wettermodul, nicht als Gebäude; Bauen auf einem Pilzfeld bleibt erlaubt.
- Darstellung: Regenstreifen, dunklerer Himmel, Ringe auf dem See, kurzes Aufhellen beim Blitz. **Blitze sanft und abschaltbar** (Lichtempfindlichkeit). Regen- und Donnergeräusch aus dem vorhandenen Klangbaukasten.

**Abnahme:** Regen gießt jedes gesäte Beet genau einmal; beim Gewitter ist nach 20 Sekunden niemand mehr im Freien, der einen Weg nach Hause hat; danach arbeiten alle weiter und keine Ware fehlt; Pilze stehen nie auf Wasser, Wegen oder Gebäuden; Speichern mitten im Gewitter.

---

## L3 Feste je Jahreszeit

**Gebaut am 21. Dezember 2026.** Abweichungen: Feste ab Dorfstufe 3; jedes große Fest schenkt eine Deko, zu kaufen gibt es sie nicht; keine Lampions über Wegen, keine Tafel und kein Lichterzug; keine Gruppen zum Zuklappen im Reiter „Aufträge“, der Festwunsch ist dort ein einzelner Knopf.

**So spielt es sich:** Am zweiten Tag jeder Jahreszeit ist Fest. Einen Tag vorher kündigt es sich an, und es erscheint ein Festwunsch. Wird er erfüllt, wird das Fest groß, sonst klein; gefeiert wird immer.

| Fest | Festwunsch (Beispiel) | Schmuck im Dorf | Höhepunkt | Wirkung am Festtag | Eigene Deko bei großem Fest |
| --- | --- | --- | --- | --- | --- |
| Frühlingsfest | 6 Blumenbeete oder blühende Bäume im Dorf | Blütengirlanden an Häusern, Maibaum | Tanz um den Maibaum | Wachstum 25 % schneller | Blütenbogen |
| Sommernacht | 20 Saft oder Beeren, 10 Fisch | Lampions über den Wegen, Lagerfeuer | abends am Feuer, Glühwürmchen | Waldlinge werden nicht müde | Lampionbaum |
| Erntedank | 3 verschiedene Feldsorten, je 15 | Kürbisse, Garben, Erntekrone | lange Tafel am Platz | 25 % mehr Ertrag von Hand | Erntewagen |
| Lichterfest | 10 Holzkohle und 10 Honig (Kerzen) | Kerzen in allen Fenstern, Lichterbaum | Lichterzug durchs Dorf bei Nacht | halber Nahrungsbedarf | Schneelaterne |

- **Festplatz:** Das Spiel nimmt den schönsten vorhandenen Ort in dieser Reihenfolge: Dorflinde, Dorfbrunnen, Rathaus, Brunnen, sonst das älteste Haus. Das Festsymbol steht auf einem freien Feld daneben und verschwindet nach dem Fest. Der Spieler muss nichts bauen.
- **Am Abend** (18 bis 22 Uhr) kommen alle Waldlinge, die einen Weg haben, zum Platz, stehen im Kreis, tanzen oder setzen sich. Nachts gehen sie heim.
- Die Deko gibt es je Fest einmal als Geschenk, danach im Baumenü. Im Sammelbuch kommt die Seite „Festjahr“ dazu.
- Die Zufallsereignisse „Frühlingsfest“ und „Erntefest“ entfallen, weil es sie jetzt richtig gibt. Das bezahlte Dorffest und das Minispiel „Dorffest planen“ bleiben. Wer dort am Festtag drei Sterne holt, macht das Fest ebenfalls groß.
- Die Feste sind bewusst erfunden und religionsneutral.

**Technik:** Neu `scripts/sim/feasts.gd` (Kalender, Festwunsch, Festplatz, Belohnung), Tabelle `Content.FEASTS`. Neue Aufgabe `feast` und Bewegung `dance` in `anim_defs.gd` und `woodling_rig.gd`. Schmuck zeichnet `world_view` aus wenigen Teilen an vorhandene Hauskanten und Wege; er steht nicht im Gebäudemodell und kann deshalb nichts blockieren.

**Bilder:** 4 Festsymbole (Maibaum, Lagerfeuer mit Bänken, Erntekrone, Lichterbaum) und 4 Dekorationen, eines nach dem anderen auf diesem PC erzeugt. Vorher zeige ich die Entwürfe.

**Abnahme:** Jedes Fest findet genau einmal im Dorfjahr statt, auch bei vierfachem Tempo und nach dem Laden mitten im Fest; kein Gewitter am Festtag; in einem Dorf ohne Rathaus und Brunnen klappt es ebenso; nach dem Fest sind Schmuck und Aufgaben weg; 169 Waldlinge am Platz bleiben im Leistungsbudget.

---

## L4 Lebendigere Nachbardörfer

**Gebaut am 21. Dezember 2026.** Abweichungen: 15 Sätze für Erinnerungen gelten für alle Dörfer gemeinsam statt je Dorf; Berufe der Nachbarn können sich ändern, wenn ihr Dorf wächst.

### Geschichten der Dorfoberhäupter

Jedes der sechs Dörfer bekommt eine kleine Geschichte in fünf Kapiteln, eines je Freundschaftsherz. Ein Kapitel ist: Gespräch, Aufgabe, Dank.

| Dorf | Oberhaupt | Geschichte |
| --- | --- | --- |
| Schilfhafen | Wellmut | Baut heimlich das Boot seiner Jugend wieder auf und traut sich nicht, es zu Wasser zu lassen. |
| Steinklamm | Grantel | Brummig, weil der singende Stollen verstummt ist; am Ende singt der Berg wieder, und Grantel mit. |
| Rebenau | Mirabella | Sucht die verlorene Apfelsorte ihrer Großmutter; die Spur führt durch andere Dörfer. |
| Markt Eichenfurt | Talerine | Kann alles verkaufen, nur keine Freunde gewinnen; plant einen Markt, bei dem nichts Geld kostet. |
| Nebelmoor | Nebula | Alle fürchten die Lichter im Moor. Nebula kennt ihr Geheimnis und möchte, dass jemand zuhört. |
| Hochalm | Almfried | Wettet seit Jahren mit Grantel um den besseren Käse; beide wollen eigentlich nur wieder miteinander reden. |

- **Aufgaben** benutzen Bekanntes: Waren bringen, ein Minispiel schaffen, etwas Bestimmtes zu Hause bauen, etwas im Nachbardorf suchen, einen Brief in ein anderes Dorf tragen (verbindet die Geschichten). Ohne Zeitlimit, höchstens eine offene Aufgabe je Dorf.
- **Belohnung:** Münzen, Freundschaft und nach Kapitel 5 ein Andenken als Deko. Dafür reichen vorhandene Bilder mit eigenem Namensschild; eigene Bilder nur, wenn der Besitzer sie möchte.

### Bewohner erinnern sich

- Jeder Nachbar hat Name, Aussehen und Beruf, die bei jedem Besuch gleich bleiben.
- Das Spiel merkt sich je Dorf: Zahl der Besuche, letzter Besuch, mit wem gesprochen wurde, letzte große Lieferung. Daraus entstehen Sätze wie „Schön, dass du wieder da bist“, „Lange nicht gesehen“ oder „Von deinem Brot reden sie heute noch“.
- Dieselbe Person sagt nie zweimal hintereinander dasselbe. Ziel: 12 allgemeine Sätze je Dorf (heute 4) und je 3 Sätze für jede Erinnerung.

### Nachbarn kommen zu Besuch

- Ab zwei Herzen kommt alle paar Dorftage jemand aus einem befreundeten Dorf über den Kartenrand herein, geht herum und bleibt einen halben Dorftag. Höchstens zwei Besucher gleichzeitig; bei Festen kommen sie gern.
- Anklicken öffnet ein Gespräch. Besucher bringen etwas mit, wollen etwas kaufen (guter Preis), möchten ein bestimmtes Gebäude sehen oder erzählen Neues aus ihrer Geschichte. Unbeachtet gehen sie zufrieden wieder.

**Technik:**
- Neu `scripts/sim/walkers.gd`: Figuren, die **nicht arbeiten**, mit eigener Liste `v.walkers`. Sie benutzen Wegsuche und Bewegung der Bewohner, belegen aber keinen Arbeitsplatz und kein Bett. Besucher (L4) und Kinder (L5) sind beide solche Spaziergänger; deshalb ein Modul statt zwei. Schnittstelle: `add`, `step`, `remove`, `serialize`, `restore`.
- Neu `scripts/sim/stories.gd`: Kapitel, offene Aufgabe, Fortschritt. Prüfung und Fortschritt der Aufgaben kommen aus `favors.gd`. Texte stehen in einer eigenen Datei `scripts/data/stories.gd`, weil es viele werden.
- Erinnerungen liegen im eigenen Dorf im vorhandenen Abschnitt `neighbors`, nicht im Gastdorf, das bei jedem Besuch neu entsteht.

**Abnahme:** Alle 30 Kapitel werden im Test bis zum Ende gespielt; in 1000 zufälligen Dörfern gibt es keine unlösbare Aufgabe; Namen und Aussehen sind nach Speichern und Laden gleich; Besucher verlassen die Karte immer, auch wenn ihr Weg zugebaut wird; Abriss oder Zubauen schließt niemanden ein.

---

## L5 Familien

**Gebaut am 21. Dezember 2026.** Abweichungen: Paare finden sich nach Nähe der Häuser, nicht nach gemeinsamen Wegen; die Familie steht im Fenster des Waldlings, nicht in der Liste „Wer macht was“; zum Großwerden gibt es eine Meldung statt eines eigenen Festes, umbenennen kann man Kinder jederzeit, bis sie einziehen; statt Fangen und Ball tanzen, klatschen und schauen sie.

**So spielt es sich:**
1. **Zusammenfinden:** Zwei Waldlinge, die oft in derselben Gegend unterwegs sind, werden ein Paar. Das Spiel sagt es an, über beiden schwebt kurz ein Herz, und wenn es geht, ziehen sie in dasselbe Haus. Jede Zusammenstellung ist möglich. Besondere Bewohner mit eigenem Haus bleiben für sich.
2. **Nachwuchs:** Ein Paar in einem Haus ab Ausbaustufe 2 bekommt nach einiger Zeit ein Kind, wenn das Dorf satt ist. Eines Morgens hängt ein bunter Wimpel am Haus, und das Kind ist da.
3. **Kindheit, 12 Dorftage (etwa 48 Minuten):**
   - Tag 1 bis 4: klein, bleibt in der Nähe des Hauses, läuft einem Elternteil nach.
   - Tag 5 bis 12: spielt mit anderen Kindern am Platz (Fangen, Ball, zuschauen), geht vormittags zur Waldschule, falls es eine gibt.
4. **Großwerden:** Ein kleines Fest, der Spieler darf den Namen ändern. Das Kind wird ein normaler Waldling, sobald irgendwo ein Platz frei ist, und wird dabei neuen Zuzüglern vorgezogen. Bis dahin hilft es zu Hause. Wer zur Schule ging, arbeitet dauerhaft 10 % schneller.

**Grenzen:** höchstens ein Kind je Paar gleichzeitig, höchstens ein Kind je sechs Erwachsene und nie mehr als 12 Kinder. Kinder brauchen halb so viel Nahrung, arbeiten nie und belegen kein Bett. Paare trennen sich nicht. Altern und Tod kommen mit L6.

**Anzeige:** In der Liste „Wer macht was“ und im Fenster des Waldlings steht die Familie (Eltern, Kinder, Partner) mit Sprung zur Person. Dorfchronik: „Erstes Kind“, „Drei Generationen“.

**Technik:**
- Neu `scripts/sim/families.gd`: Paare, Kinder, Alter, Schule. Kinder selbst laufen über `walkers.gd` aus L4.
- **Heikelste Stelle:** `Residents.sync_population()` füllt heute jeden freien Platz sofort mit einem Zuzügler. Künftig fragt es zuerst `Families`, ob ein großes Kind wartet. Das Umziehen eines Paares ist ein Tausch zweier Bewohner und ändert keine Belegungszahl.
- **Abriss:** Wird ein Haus abgerissen, zieht heute weg, wer dort wohnt. Bei Familien warnt die Rückfrage vorher. Ziehen beide Eltern weg, geht das Kind mit; bleibt ein Elternteil, bleibt es.
- **Aussehen:** dieselben gemalten Teile mit Kindermaßen (kürzere Beine und Arme, größerer Kopf). Kein neues Bild nötig; ein Probebild zeige ich vorher.
- Abgelaufene Nummern: Partner, Eltern und Kinder verweisen über die Bewohnernummer; beim Laden werden Verweise auf fehlende Bewohner entfernt.

**Abnahme:** Langzeitlauf über fünf Dorfjahre: Einwohnerzahl stimmt immer mit den Plätzen überein, kein Verweis ins Leere, Nahrung reicht im normalen Spiel weiterhin; Abriss jedes Hauses in jeder Lebensphase; Speichern und Laden an jedem Tag der Kindheit; Spielstand des Besitzers (Stufe 31, 36 Waldlinge) bekommt erst nach und nach Familien, nicht alle am ersten Tag.

---

## L6 Alter und Abschied

**Gebaut am 21. Dezember 2026.** Abweichungen: Besondere Bewohner lernen vorher niemanden an, ihr Nachfolger zieht am selben Morgen ein; alte Waldlinge gehen nachmittags spazieren und erzählen Kindern keine Geschichten; ohne Hain sieht man nur die Meldung, die Namen bleiben aber gespeichert und erscheinen, sobald er steht.

**Wunsch des Besitzers (20. Dezember 2026):** Dorfbewohner sollen auch sterben.

**So spielt es sich:**
1. **Lebenszeit:** Ein Waldling lebt nach der Kindheit etwa fünf Dorfjahre, bei jedem etwas anders (54 bis 66 Dorftage, rund 4 Stunden bei einfachem Tempo).
2. **Alter:** Im letzten Dorfjahr bekommt er graue Haare und einen Gehstock, geht langsamer und arbeitet nur noch halbe Tage. Er sitzt öfter auf der Bank und erzählt Kindern Geschichten. Im Fenster des Waldlings steht „im hohen Alter“, es kommt also nie überraschend.
3. **Abschied:** Er schläft nachts friedlich zu Hause ein. Am Morgen sagt es eine ruhige Meldung mit Namen und einem Satz über sein Leben, gebildet aus Beruf, Familie und Freundschaft. Die Familie und seine Freunde kommen kurz zusammen. Es ist nichts Schlimmes zu sehen.
4. **Erinnerung:** Im Erinnerungshain, einem kleinen Platz mit Gedenkstein, erscheint eine Laterne mit seinem Namen. Der Hain ist kostenlos zu bauen; gibt es keinen, stehen die Namen nur in der Chronik. Anklicken zeigt alle Verstorbenen mit Lebenslauf. Am Lichterfest leuchten dort alle Laternen.
5. **Wie es weitergeht:** Sein Platz im Haus geht zuerst an ein großes Kind der Familie, dann an ein anderes wartendes Kind, sonst an einen Zuzügler. Das Dorf schrumpft dadurch nicht.

**Todesursache ist nur das Alter.** Hunger macht weiterhin nur langsamer, Gewitter und Arbeit sind ungefährlich, Kinder sterben nicht.

**Was mit dem Rest passiert:**
- **Freundschaft:** Geschenke wie der Herzbaum bleiben. Wer aus der Familie nachrückt, beginnt mit zwei Herzen.
- **Offenes Anliegen:** Niemand stirbt, solange du sein Anliegen angenommen hast. Ein nicht angenommenes verschwindet ohne Nachteil.
- **Arbeitsplatz:** Getragene Waren kommen ins Lager, die Stelle wird wie bisher neu besetzt. Eine feste Zuteilung von Hand geht an das nachrückende Kind.
- **Besondere Bewohner** altern auch. Im letzten Jahr lernen sie jemanden an, der Haus, Kostüm und Wirkung übernimmt, mit eigenem Namen. Die Wirkung fällt nie aus.
- **Nachbardörfer:** Dorfoberhäupter und Besucher altern nicht, damit die Geschichten aus L4 zu Ende gehen können.

**Schutz gegen ein Massensterben:** höchstens ein Abschied je Dorftag und keiner am Festtag. Vorhandene Spielstände bekommen gestreute Alter zwischen einem und dreieinhalb Dorfjahren, der erste Abschied kommt dort also frühestens nach einem Dorfjahr. Bei geschlossenem Spiel altert niemand.

**Gleichgewicht:** Ein Kind je sechs Erwachsene und ein Dorfjahr Kindheit ersetzen in fünf Jahren höchstens etwa fünf von sechs Bewohnern. Das Dorf erneuert sich also zum größten Teil selbst, den Rest füllen Zuzügler.

**Technik:** Geburtstag und Lebenszeit am Bewohner (gespeichert), Ablauf in `families.gd`, weil Tod, Erbe und Nachwuchs dieselben Plätze betreffen. Alle Verweise (Partner, Anliegen, Reservierung, ausgewählter Waldling, Minispiel) löst eine einzige Funktion `farewell()`; sie benutzt das vorhandene `_drop_resident`. Verstorbene stehen nur als kurze Zeile in der Chronik, höchstens 200.

**Bilder:** Erinnerungshain, Laterne, ein Satz grauer Haare und Bärte mit Gehstock. Entwürfe zeige ich vorher.

**Abnahme:** Langzeitlauf über 20 Dorfjahre: Einwohnerzahl bleibt bei den vorhandenen Plätzen, nie mehr als ein Abschied je Dorftag, kein Verweis ins Leere, Wirkung besonderer Bewohner ohne Lücke; Abschied während jeder Tätigkeit, auch beim Warentragen, Folgen mit der Kamera und geöffneten Fenster; Speichern und Laden davor und danach; Spielstand des Besitzers ohne Sterbewelle.

---

## Entscheidungen des Besitzers

Ohne andere Ansage gilt der Vorschlag.

1. **Tempo der Kindheit:** ein Dorfjahr (48 Minuten). Schneller wirkt gehetzt, langsamer sieht kaum jemand ein Kind groß werden.
2. **Kinder ohne freien Platz:** Sie warten zu Hause, bis ein Haus gebaut oder ausgebaut wird. Alternative: Sie ziehen in ein Nachbardorf und man trifft sie dort wieder.
3. **Feste:** fester Termin in jeder Jahreszeit. Alternative: Der Spieler löst sie selbst aus.
4. **Gewitter:** kostet kurz Arbeitszeit, zerstört nichts.
5. **Lebenszeit:** fünf Dorfjahre nach der Kindheit (rund 4 Stunden). Länger hieße weniger Abschiede, aber auch seltener neue Gesichter.
6. **Todesursache:** nur das Alter. Alternative: Auch langer Hunger kann töten; dann verliert man Bewohner durch Fehler oder wenn man das Spiel unbeaufsichtigt laufen lässt.

## Größte Risiken

- **Zu viel auf einmal:** Anliegen, Dorfwünsche, Bestellungen, Festwunsch, Geschichten und Besucher wollen alle etwas. Deshalb bekommt der Reiter „Aufträge“ in L3 Gruppen zum Auf- und Zuklappen, und es meldet sich höchstens eine neue Sache je Spielminute.
- **Gleichgewicht:** Regen, Feste und Schule beschleunigen das Dorf. Nach L2, L3, L5 und L6 läuft der vorhandene Langzeit-Bot (`tests/campaign.gd`) und wird mit heute verglichen.
- **Texte:** Rund 150 neue Sätze für L4. Automatik prüft Länge und Lücken, ob sie Spaß machen, entscheidet der Besitzer.
