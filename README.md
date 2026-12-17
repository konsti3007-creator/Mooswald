# Mooswinkel – Dein kleines Walddorf

**Fassung 1.1.0 – 1.0 und 0.11 zusammengeführt**, 7. Dezember 2026. Enthält Bergbau, Forschung, Gemeindekasse, Nachbardörfer und die Minispiele. Keine Vollversion: offen sind Spieltests mit Menschen, Feinbalance, eigene Bilder für einige Gebäude und ein Installer: [STATUS](docs/STATUS.md).

Das vollständige Projekt liegt jetzt unter **E:\Unternehmen\Spielerei\Mooswinkel**. Die frühere Projektkopie unter Maniac wurde nach einem Dateivergleich entfernt. Die editierbare Fassung 0.2 bleibt als ZIP unter `archive/0.2` erhalten.

## Starten

Im Windows-Spielordner **Mooswinkel.exe** starten. Das Spiel startet jetzt im Vollbild. F11 wechselt jederzeit zwischen Vollbild und Fenster; die Seitenleisten und Anzeigen passen sich an das Bildschirmformat an. **Mooswinkel.pck muss daneben bleiben.** Alternativ `Start-Mooswinkel.cmd` verwenden. ZIP-Dateien zuerst vollständig entpacken. Internet oder Installation sind nicht erforderlich.

- Direkt spielbar: `dist/Mooswinkel-Windows/Mooswinkel.exe`
- Installieren (ohne Adminrechte, mit Startmenü-Eintrag): `Installieren.cmd` im selben Ordner; entfernen mit `Deinstallieren.cmd`. Spielstände bleiben erhalten.
- Windows-ZIP: `dist/Mooswinkel-Windows.zip`
- Editierbares Projekt-ZIP: `dist/Mooswinkel-Quellprojekt.zip`
- **Aus dem Git-Ordner (PC, Laptop): `Spielen.cmd` doppelklicken.** Das Skript liest nach jedem `git pull` zuerst neue Bilder ein; ohne diesen Schritt fehlen sie im Spiel. Godot 4.7.2 muss einmalig in `build\tools` liegen (oder im Ordner Downloads).
- Godot-Projekt: `project.godot` in Godot importieren, F5 drücken.

Mit der vorhandenen Godot-Version **4.7.2 stable** unter Windows getestet. GDScript, GL Compatibility, keine Zusatzpakete oder kostenpflichtigen Abhängigkeiten. Sind die Godot-Exportvorlagen 4.7.2 installiert, erzeugt das Buildskript einen regulären Release-Export; sonst enthält das Paket eine Kopie der Godot-Engine plus exportiertem PCK und ist größer. Das Spiel ist nicht signiert: Windows kann beim ersten Start warnen.

## Neu in 1.0

- Bergbau und Metall: Köhlerei, Lehm- und Sandgrube, Töpferei, Bergwerk, Schmelze, Schmiede, Glashütte, Weberei, Schmuckwerkstatt. Werkzeug im Lager macht alle Werkstätten 20 % schneller.
- Forschung: Waldschule, Bibliothek, Universität, Akademie; 13 Forschungen und endlose Meisterforschung.
- Gemeindekasse: Rathaus mit Abgaben, Unterhalt, Krediten der Waldsparkasse, Dorffest und Wünschen der Waldlinge.
- Nachbardörfer: Handelskontor, Karawanen zu sechs Dörfern, Freundschaft und Handelsrouten.
- Ereignisse, Dorfchronik mit Dorfruf, fünf weitere besondere Bewohner, zwei neue Gebiete (Hügelland, Moorwiesen).
- Dorfbuch (Taste B), Knopf „Zeig mir, wie“, Tipps, Regler für die Größe der Oberfläche.

## Neu in 0.11

- **Forschung**: Papiermühle, Waldschule, Bibliothek, Universität und Akademie erzeugen Wissen. Im **Dorfbuch** (Buch-Symbol in der Kopfleiste) kauft man damit 14 Forschungen in fünf Zweigen; die Akademie erlaubt Meisterstufen ohne Ende.
- **Ereignisse**: Alle paar Minuten Markttag, Erntefest, Wanderhändler (verkauft eine Kiste Waren) oder Sturm. Anzeige im Reiter „Aufträge“.
- **Chronik**: 13 Auszeichnungen mit Belohnung und ein Dorfruf in Sternen, ebenfalls im Dorfbuch.
- **Minispiele**: Angeln (Anglerhütte), Schürfen (Bergwerk), Backen (Ofenstube), Schmieden (Schmiede), Hüten (Schafweide, Ziegenstall, Hühnerhof) und Dorffest planen (Rathaus). Gebäude im Info-Modus anklicken, dann „Minispiel“ im Reiter „Gebäude“. Drei Sterne lassen das Gebäude eine Stunde lang 25 % schneller arbeiten. Alle gehen jederzeit, nur das Dorffest alle acht Minuten.
- **Schürfen**: Auf Erde neben dem Stollen klicken gräbt, jeder Schritt kostet Lampenöl. Lockeres Gestein mit Rissen erst anklicken und abstützen. „Nach Hause“, bevor das Öl knapp wird.
- **Backen**: Zutaten vom Regal der Reihe nach anklicken, Teig kneten, Goldbraunes aus dem Ofen nehmen.
- **Schmieden**: Halten heizt das Eisen; im grünen Bereich loslassen, dann klicken, wenn der Ring die Linie trifft.
- **Hüten**: Der Hund läuft zum Mauszeiger oder Finger. Geh hinter die Tiere und treibe sie zum Tor.
- **Dorffest planen**: Dinge auf den Platz ziehen oder nacheinander antippen, bis alle Wünsche passen, dann „Fest eröffnen“.
- **Angeln**: Köder und Schwierigkeit wählen, drücken, zurückziehen und loslassen zum Auswerfen. Geht der Schwimmer unter, klicken und festhalten; zieht der Fisch oder wird die Schnur rot, loslassen. Acht Fischarten je nach Jahreszeit, Tageszeit und Köder, Größenrekorde im Fischbuch. Drei gefangene Fische lassen die Anglerhütten eine Stunde lang 25 % schneller arbeiten.
- Neue Sorten Tomaten, Erdbeeren und Kräuter; Angler fangen gelegentlich Forellen und selten Hechte.
- Eselweide (nach Forschung „Lasttiere“), Kristalllaterne (nach „Kristallschliff“) und Stollo, der Bergmann, als neunter besonderer Bewohner.

## Neu in 0.10

- Im Bergwerk finden die Waldlinge manchmal Gold (etwa jeder dritte Gang) und seltener einen Edelstein (etwa jeder vierte Gang), mit Glitzern am Stollen.
- Die Goldschmiede macht jetzt aus 2 Gold und 1 Edelstein ein Schmuckstück (60 Münzen). Gold und Edelsteine lassen sich auch einzeln verkaufen.

## Neu in 0.9

- Zehn neue Betriebe (Reiter „Handwerk“, ab Dorfstufe 8): Köhlerei, Lehmgrube, Töpferei, Bergwerk, Schmelze, Schmiede, Sandgrube, Glashütte, Weberei, Goldschmiede.
- Zehn neue Waren: Holzkohle, Lehm, Sand, Erz, Ziegel, Barren, Glas, Werkzeug, Stoff, Schmuck – mit Symbolen, Preisen, Lagerplatz und Dorfwünschen.
- Werkzeug als Bedarf: Solange Werkzeug im Lager liegt, arbeiten alle Werkstätten 15 % schneller; pro Spielminute nutzt sich eines ab.
- Die neuen Betriebe zeigen vorerst vorhandene Bilder mit eigenem Schild.

## Neu in 0.8

- Logo, neue Oberfläche mit Symbolen und ausklappbarem Baumenü.
- Eigene gemalte Bilder für alle acht Bewohnerhäuser.
- Nachts leuchten Fenster, Laternen und Glühwürmchen.
- Verschieben und Abriss treffen genau das angeklickte Bild.

## Neu in 0.7

- Tiere: Hühnerhof, Schafweide, Ziegenweide, Käserei; Wildtiere in der Welt.
- Jede Katalogkarte sagt, was das Gebäude herstellt oder wer einzieht; Infofeld mit Fähigkeiten, Kosten und Fehlbetrag.
- Genaue Meldungen, was zum Bauen oder Ausbauen fehlt; Direktverkauf je Ware im Reiter „Lager“.

## Neu in 0.6

- Lagergrenzen und Vorratsscheune; „voll“-Symbol an betroffenen Betrieben.
- Ackerbeete mit 11 Sorten (Kacheln im Gebäude-Reiter). Reifes erntest du selbst; es verdirbt in echter Zeit: erst halber Ertrag, dann verwelkt das Beet oder das Obst fällt ab.
- Anglerhütte am Wasser mit Angel-Animationen und Räucherkate.
- Dorfwünsche sind Lieferwünsche aus dem Lager.

## Neu in 0.5

- Vier Jahreszeiten mit eigener Grafik: Blüten, Herbstlaub, Schnee, gefrorener Teich, Wetter, Winterschals. Winter lässt Beete und Bäume langsamer wachsen.
- Kein Endlevel: unbegrenzte Dorfstufen und immer neue Dorfwünsche nach den 14 Einführungsaufträgen.
- Lageransicht im Reiter „Lager“. Ausbauplan für die nächsten Phasen: [PLAN](docs/PLAN.md).

## Neu in 0.4

- **Waldlinge arbeiten sichtbar**: neues 2D-Skelett mit 8 Blickrichtungen, 8 Gehphasen und über 20 Aktionen (Hacken, Steinabbau, Säen, Gießen, Sichelernte, Beerenpflücken, Tragen, Absetzen, Sägen, Kneten, Rühren, Imkern, Ruhen …).
- **Aufgabensystem**: Holzfäller fällen Bäume und tragen das Holz zur Forsthütte, Kieselsammler holen Stein von Findlingen, Waldlinge säen leere Beete vor jeder anderen Arbeit und gießen sie, Werkstätten brauchen einen Waldling, der Rohstoffe holt und vor Ort arbeitet. Erträge zählen erst bei der Übergabe.
- Bäume wachsen nach (Stumpf → Setzling → Baum), Förster pflanzen neu, Jungbäume kann man selbst pflanzen.
- **Besondere Bewohnerhäuser** (Kategorie „Bewohner“): jedes bringt einen bestimmten Waldling mit eigener Fähigkeit ins Dorf.
- Gebäude per Klick auf ihr Bild auswählen; Waldlinge anklicken (Reiter „Bewohner“): Liste aller Waldlinge mit Tätigkeit, „Folgen“ und Arbeitsplatz von Hand.
- **Anliegen und Freundschaft**: Waldlinge mit gelbem Ausrufezeichen anklicken, ihren Wunsch erfüllen, Herzen sammeln; bei fünf Herzen gibt es einen Herzbaum.
- Beschrifteter **Beenden**-Knopf oben rechts, Esc oder Strg+Q öffnen das Menü: speichern, Optionen, Hilfe, „Speichern und beenden“. Pausiert das Spiel, steht das groß über der Karte. Leisten und Fenster passen auf jeden Bildschirm ab 1024 × 768, auch bei größerer Oberfläche. Optionen mit Gesamt-, Atmosphären- und Effektlautstärke, Statussymbolen, Nachtlicht, Raster, Vollbild.
- Synthetisierte Arbeitsgeräusche, Holzsplitter, Funken, Staub, Ernte- und Wassereffekte.
- Bestehende Spielstände (0.2/0.3) werden übernommen.

## Bedienung

| Aktion | Bedienung |
| --- | --- |
| Bauen | Kategorie und Motiv links wählen, freien Bauplatz anklicken |
| Infos | Modus „Info“, Gebäude (auch Dach/Krone) oder Waldling anklicken; Rechtsklick geht immer |
| Ernten / Säen von Hand | Reifes anklicken oder mit gedrückter Maus darüberziehen; leeres Beet ein zweites Mal anklicken (oder Rechtsklick) |
| Wege zeichnen | Waldweg wählen, linke Maustaste halten und ziehen |
| Verschieben / Abriss | Modus wählen, Gebäude anklicken (beim Verschieben danach Zielplatz) |
| Ausbau / Pause | Gebäude anklicken, Reiter „Gebäude“ |
| Kamera / Zoom | WASD oder mittlere Maustaste / Mausrad; auf Touch-Bildschirmen ein Finger / zwei Finger |
| Pause / Tempo | Leertaste, Knöpfe 1×/2×/4× |
| Speichern / Menü und Beenden | F5 / Esc, „Beenden“ oder Strg+Q (speichert) |
| Vollbild, Raster, Leisten | F11, G, Tab |
| Dorfbuch (Forschung, Kasse, Handel, Chronik, Hilfe) | Knopf „Dorfbuch“ oder B |
| Hilfe zum aktuellen Auftrag | Reiter „Aufträge“, „Zeig mir, wie“ |
| Minispiel | Gebäude mit Minispiel im Info-Modus anklicken, Knopf „Minispiel“; Esc oder „Aufhören“ beendet es |

Symbole über Gebäuden: **?** kein Waldling frei · **…** wartet auf Waren · **II** pausiert · **!** kein Weg oder eingeschlossen.

## Wirtschaft

| Gebäude | Arbeit | Ergebnis |
| --- | --- | --- |
| Wurzelhäuschen | – | 2 Waldlinge je Ausbaustufe |
| Besondere Häuser | – | je 1 benannter Waldling mit Dorfeffekt, einmalig |
| Ackerbeet | Helfer säen die gewählte Sorte, gießen (+35 % Wachstum); geerntet wird von Hand | Korn 6 + 2 Nahrung + 3 Münzen · Karotten 5 · Kohl 4 · Kartoffeln 6 · Zwiebeln 5 · Kürbisse 3 · Flachs 5 · Sonnenblumen 4 (je mit Nahrung/Münzen, siehe Spiel) |
| Anglerhütte | Angler am Ufer (nur in Wassernähe) | 4 Fisch pro Gang |
| Räucherkate | Waldling holt Fisch und Holz | 3 Fisch + 2 Holz → 3 Räucherfisch + 3 Nahrung, 16 s |
| Vorratsscheune | – | +150 Lagerplatz je Ware und Ausbaustufe (Grundlager 120) |
| Hühnerhof (3 × 3) | Hirtin füttert | 2 Korn → 4 Eier, 20 s |
| Schafweide (3 × 3) | Hirte füttert | 2 Korn → 3 Wolle, 30 s |
| Ziegenweide (3 × 3) | Hirtin füttert | 1 Korn → 3 Milch, 24 s |
| Käserei | Waldling holt Milch | 3 Milch → 2 Käse + 3 Nahrung, 20 s |
| Beerengarten | Helfer pflücken | 5 Beeren, 2 Nahrung |
| Apfelbaum | Helfer pflücken | 30 Äpfel, 20 Nahrung, alle 15 min |
| Kirschbaum | Helfer pflücken | 20 Kirschen, 6 Nahrung, alle 10 min |
| Pflaumenbaum | Helfer pflücken | 40 Pflaumen, 20 Nahrung, alle 30 min |
| Forsthütte | Holzfäller, Umkreis 8 Felder | 8 Holz pro Gang, pflanzt nach |
| Kieselsammler | Steinsammler an Findlingen, sonst Felswand | 5 (bzw. 3) Stein pro Gang |
| Sägemühle | Waldling holt Holz | 6 Holz → 4 Bretter, 14 s |
| Kornmühle | Waldling holt Korn | 4 Korn → 3 Mehl, 12 s |
| Ofenstube | Waldling holt Mehl | 3 Mehl → 3 Brot + 3 Nahrung, 16 s |
| Sonnenimkerei | Waldling imkert | 3 Honig, 20 s |
| Mosterei | Waldling holt Obst | 4 Äpfel, Kirschen oder Pflaumen → 3 Saft, 2 Nahrung, 18 s |
| Marmeladenküche | Waldling holt Honig/Beeren | 2 Honig + 4 Beeren → 3 Marmelade, 18 s |
| Gasthaus | Waldling holt Brot/Marmelade | 30 Münzen + 2 Nahrung, 24 s |
| Köhlerei | Waldling holt Holz | 4 Holz → 3 Holzkohle, 18 s |
| Lehmgrube, Sandgrube (am Wasser), Bergwerk | Gräber am eigenen Gebäude | 4 Lehm, Sand bzw. Erz pro Gang (Bergwerk im Hügelland +2); im Bergwerk manchmal Gold, seltener ein Edelstein |
| Töpferei | Waldling holt Lehm und Holz | 4 Lehm + 1 Holz → 3 Ziegel, 18 s |
| Schmelze | Waldling holt Erz und Kohle | 3 Erz + 2 Holzkohle → 2 Barren, 20 s |
| Schmiede | Waldling holt Barren und Kohle | 2 Barren + 1 Holzkohle → 2 Werkzeug, 22 s |
| Glashütte | Waldling holt Sand und Kohle | 3 Sand + 2 Holzkohle → 2 Glas, 24 s |
| Weberei | Waldling holt Wolle und Flachs | 2 Wolle + 2 Flachs → 3 Stoff, 22 s |
| Schmuckwerkstatt | Waldling holt Barren und Glas | 2 Barren + 1 Glas → 1 Schmuck, 30 s |
| Waldschule / Bibliothek / Universität / Akademie | Lehrkraft | 2 / 5 / 10 / 6 Wissen je Durchgang |
| Rathaus (einmalig) | – | Abgaben 2 Münzen je Waldling und Dorftag, Unterhalt 1 Münze je Betrieb, Kredite |
| Handelskontor (einmalig) | – | 1 Karawane je Ausbaustufe, bis 30 Stück je Fahrt |
| Eselweide (3 × 3) | – | Waldlinge gehen mit Last so schnell wie ohne |
| Kristalllaterne | – | Leuchtet nachts; kostet 2 Glas und 1 Edelstein |

Werkstätten arbeiten nur mit einem Waldling vor Ort; jede Ausbaustufe schafft einen weiteren Arbeitsplatz. Je zwei Waldlinge brauchen pro Spielminute eine Nahrung; fehlt sie, arbeiten alle langsamer (niemand stirbt). Der Waldspaziergang (alle 12 s) hilft immer aus einer Flaute.

## Speichern

Automatisch alle 60 realen Sekunden und beim normalen Schließen; zusätzlich per Button/F5. Temporäre Datei, Validierung, vorheriger Stand als `.bak`. Beschädigte Hauptdateien führen zum Versuch, die Sicherung zu laden. Ungültiges manuelles Laden verändert das Dorf nicht.

Windows-Speicherort: `%APPDATA%/Godot/app_userdata/Mooswinkel - Dein kleines Walddorf/village_v1.json`. Der Dateiname bleibt gleich, das interne Schema ist jetzt Version 10 (inkl. Bewohneraufgaben, Forschung, Kasse, Handel, Chronik, Minispiele, Fundzähler). Ältere Stände werden beim Laden übernommen; eine Sicherung des 0.3-Stands liegt unter `archive/0.3.1/spielstand`. Die APK und die ältere Deluxe-Demo werden nicht importiert. Kein Fortschritt bei geschlossenem Spiel.

## Entwicklungsstand

Automatisiert und bestanden: Regelprüfungen in zwölf Suiten (Grundregeln, Erweiterungen, Bewohner, endloses Dorf, Felder und Angeln, Bergbau, Minispiele und Funde, Dorfgesellschaft, Umgebung), Komplettdurchlauf aller 14 Aufträge plus 6 Dorfwünsche, Langzeit-Bot über zehn Spielstunden bis ins Spätspiel, Laufzeitintegration mit der echten Hauptszene, Leistungsmessung eines großen Dorfes. Dazu visuelle Prüfungen per Kontaktbogen und Spielaufnahmen. **Offen**: Spieltests mit Menschen und Feinbalance, eigene Bilder für neue Gebäude, Installer. Details: [Testbericht](docs/TESTBERICHT.md), [Architektur](docs/ARCHITEKTUR.md), [offene Aufgaben](docs/STATUS.md), [Ressourcen](docs/RESSOURCEN.md), [Änderungen](CHANGELOG.md).

## Neu bauen und testen

PowerShell:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\build.ps1 -GodotConsole '.\build\tools\Godot_v4.7.2-stable_win64_console.exe'
```

Das setzt die Ausführungsrichtlinie nur für diesen einen PowerShell-Prozess und verändert keine Systemeinstellung. Das Skript isoliert Testspielstände, importiert Ressourcen, prüft Simulation und Laufzeit, exportiert das PCK und erstellt beide ZIPs. Protokolle: `build/*.log`. Grafische Prüfungen:

```powershell
$env:APPDATA = Join-Path $PWD '.runtime'
$godot = '.\build\tools\Godot_v4.7.2-stable_win64_console.exe'
& $godot --path . --script res://tests/road_atlas.gd
& $godot --path . --script res://tests/rig_sheet.gd -- --anims=walk,chop,mine,reap,pick
& $godot --path . --script res://tests/qa.gd
& $godot --path . --script res://tests/qa4.gd                 # Bergbau, Gemeinde, Dorfbuch
& $godot --headless --path . --script res://tests/longplay.gd  # zehn Spielstunden, dauert lange
```

Die Tests erzeugen und entfernen Testspielstände: dafür stets ein isoliertes APPDATA benutzen. Für reguläres Spielen danach eine neue PowerShell öffnen. Engine-Lizenz und Drittkomponentenhinweise liegen dem Windows-Paket bei.

