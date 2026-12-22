# Architektur – 1.0.0

## Überblick und Trennung

| Bereich | Datei | Verantwortung |
| --- | --- | --- |
| Wirtschaft / Welt | `scripts/village.gd` | Bauobjekte, Ressourcen, Belegung, Wege, Produktion, Aufträge, Handel, Spezialisten-Effekte, Speicherschema 3 und Migration |
| Bewohner-Aufgaben | `scripts/sim/residents.gd` | Zustände, Aufgabenwahl, Reservierungen, Aktionsereignisse, Warenübergabe, Abbruch, Speichern der Bewohner |
| Dorfgesellschaft | `scripts/sim/society.gd` | Forschung, Gemeindekasse und Kredite, Nachbarhandel mit Karawanen und Routen, Ereignisse, Chronik; Zustand im Dorfmodell, Tabellen in `data/content.gd` |
| Großprojekte | `scripts/sim/projects.gd` | Bauplatz als Gebäude mit `site` (fehlende Waren), Träger (Aufgabe `haul`), Fertigstellung, Rückgabe beim Abriss |
| Nachbardörfer | `scripts/sim/neighbors.gd`, `scripts/ui/forest_map.gd` | Große Bestellungen, Einkauf, Aufbau der Gastdörfer; Waldkarte und Besuchsleiste |
| Angeln | `scripts/sim/fishing.gd`, `scripts/ui/fishing_stage.gd` | Regeln (Schwimmen, Biss, Drill) ohne Zeichnung und ohne Maus testbar; die Bühne zeichnet sie und nimmt Maus und Finger an. Fische und Köder: `FISH`, `BAITS` in `content.gd`. Jeder Fisch wird beim Landen sofort gutgeschrieben (`Progress.fishing_catch`). |
| Übrige Minispiele | `scripts/sim/mining.gd`, `baking.gd`, `smithing.gd`, `herding.gd`, `festival.gd`; `scripts/ui/*_stage.gd` | Regeln je Spiel ohne Zeichnung. Alle Bühnen erben von `scripts/ui/mini_stage.gd` (Schwierigkeitswahl, Hinweise, Ergebnis, Maus und Finger) und füllen die dort markierten Funktionen. Neues Spiel: Eintrag in `MINIGAMES` (`content.gd`) und `STAGES` (`game.gd`). |
| Belohnung und Funde | `scripts/sim/progress.gd` | Mitwachsende Belohnung, Verkauf bei vollem Lager, Bestwerte, Tatendrang, Pause des Dorffests, gespeicherter Zähler für Gold-, Edelstein- und Fischfunde, Eselweide; Abschnitt `progress` im Spielstand. |
| Inhaltsdaten | `scripts/data/content.gd` | Waren, Gebäude, Rezepte, Sorten, Aufträge, Spezialisten, Forschungen, Kredite, Nachbardörfer, Ereignisse, Chronik, Gebiete, Farbtöne |
| Navigation | `scripts/sim/navigation.gd` | 8-Nachbarn-A* mit Binärheap, Wegevorliebe, Erreichbarkeitsregionen, Pfadglättung, Cache |
| Animations-Timing | `scripts/anim/anim_defs.gd` | Einzige Quelle für Bildanzahl, Bilddauer, Schrittzyklus und Ereignisbilder |
| Figur | `scripts/anim/woodling_rig.gd` | 2D-Skelett, Posen aller Aktionen, Projektion und Zeichnung |
| Gelände | `scripts/view/terrain_view.gd`, `assets/shaders/terrain.gdshader` | Wiese, Ufer und Wasser als eine Fläche mit Shader; eine Karte mit dem Abstand zum Ufer (ein Bildpunkt je Feld) wird nur neu berechnet, wenn sich Teiche oder Landbesitz ändern. Dazu Uferpflanzen in der Y-Sortierung und Wiesenblumen |
| Darstellung | `scripts/view/world_view.gd`, `woodling_view.gd` | Ebenen, Y-Sortierung, Effekte, Statussymbole, Verdeckung, Bildauswahl |
| Klang | `scripts/audio/sfx.gd` | Synthetisierte Aktionsgeräusche und Atmosphäre, Busse „Ambience“ und „SFX“ |
| Spielhülle | `scripts/game.gd` | Oberfläche, Eingaben, Optionen, Speichern/Laden, Beenden |

Simulation und Navigation laufen ohne Renderer (headless testbar). Simulationsfunktionen sind statisch und halten ihren Zustand im Modell (keine Referenzzyklen).

## Bewohner: Zustände und Aufgaben

Ablauf: Ruht → sucht Aufgabe → geht zum Arbeitsplatz → richtet sich aus → arbeitet → trägt Waren → übergibt → ruht. Bei wenig Kraft geht ein Waldling nach Hause und sitzt (Ruheanimation).

Aufgaben sind Schrittlisten (`STEPS` in residents.gd), z. B. Holz: `go_work, draw, chop, stow, pickup, go_drop, putdown`. Weitere: Stein (Findling oder eigene Felswand), Pflanzen, Säen, Gießen, Waren holen, Werkstattarbeit, Ruhen, Leerlauf/Schlendern.

- **Arbeitsplätze**: Jede Werkstatt, Forsthütte und jeder Steinbruch hat so viele Plätze wie Ausbaustufen. Zuteilung automatisch, Spezialisten zuerst in ihr Handwerk. Pausieren gibt Plätze frei. `Residents.assign(v, r, id)` legt einen Platz von Hand fest (`r.pin`, gespeichert); `assign_jobs` besetzt diese Plätze zuerst.
- **Wer macht was**: `Residents.doing(v, r)` liefert Symbol und Text für jede Tätigkeit; Liste (`scripts/ui/people_list.gd`, zeichnet nur sichtbare Zeilen), Kopf-Symbole und Schilder fragen nur dort.
- **Säen geht vor**: `choose_task` fragt zuerst nach leeren oder verwelkten Beeten, erst danach nach dem eigenen Arbeitsplatz; gegossen wird nur ohne andere Arbeit. Geerntet wird nur vom Spieler (`village.harvest`). `Residents.sowing(v, beet)` sagt, wer kommt und wann, oder warum niemand kommt.
- **Anliegen und Freundschaft**: `scripts/sim/favors.gd`, Texte und Mengen in `Content.FAVOR_*`. Höchstens ein Anliegen je Waldling, drei im Dorf; `make()` wählt nur aus, was `reachable()` (Gebäude, Sorten, Jahreszeit) hergibt. Ernte, Minispiel und Fang melden sich über `note()`. Speicherung im Abschnitt `favors`; fehlt er oder ist er beschädigt, beginnt das Dorf ohne Anliegen. Das Schema bleibt deshalb 11.
- **Verderben**: `ripe_time` zählt echte Sekunden seit der Reife (`ripe_window` frisch, danach gleich lange `overripe`, danach `withered` bzw. `_drop_fruit`); `grow_offline` rechnet die Abwesenheit nach. Spielstände vor Version 11 beginnen bei null.
- **Aussehen der Oberfläche**: nur `scripts/ui/look.gd`. `theme()` liefert alles für Fenster und Knöpfe, `card()` und `sign_board()` zeichnen dieselben Teile auf Bühnen und Karte. Fenster brauchen `Look.dress()` und öffnen über `Look.open()`, damit Rahmen und Titelschild auf den Bildschirm passen.
- **Reservierungen** (`village.reserved`): Ziele (Baum, Felsen, Beet), Standzellen, Werkstatt-Holauftrag, Pflanzzelle. Sie werden beim Laden aus den Aufgaben neu aufgebaut, nicht gespeichert.
- **Arbeitsort**: begehbare Nachbarzelle des Ziels, Kameraseite bevorzugt (Arbeit bleibt sichtbar), Standpunkt 30–40 % zur Zielmitte gezogen, damit Werkzeug und Ziel sich berühren.
- **Änderungen der Welt** (`revision`): Bauen, Abriss, Verschieben, Ausbau, Pause und Laden erhöhen die Revision. Jeder Bewohner prüft dann Ziel, Standplatz und Weg; verschobene Ziele werden neu angelaufen, entfernte Ziele brechen die Aufgabe ab, überbaute Bewohner werden auf die nächste freie Zelle gesetzt.
- **Eingeschlossen**: Häuser ohne begehbaren Nachbarn markieren ihre Bewohner als eingeschlossen (Symbol „!“ am Haus, Hinweis im Infofeld); sie erscheinen, sobald ein Ausgang frei ist.
- **Blockiert**: Kein Weg zum Ziel → Aufgabe abgebrochen, Symbol „?“, neuer Versuch nach kurzer Wartezeit.

## Aktionsereignisse und Auszahlung

`anim_defs.gd` legt für jede Animation fest, an welchem Bild ein Ereignis stattfindet (Axt: Treffer an Bild 5; Ernte: Schnitt; Aufheben; Übergabe …). Die Simulation führt eine Animationsuhr pro Bewohner und meldet mit `events_between()` alle überschrittenen Ereignisse in Reihenfolge, auch wenn ein langer Zeitschritt mehrere Durchläufe überspringt. Die Darstellung wählt das Bild aus derselben Uhr. Dadurch stimmen Bild, Effekt und Spielregel bei Pause, 1×, 2× und 4× überein.

- Holz/Stein: Bestand des Ziels sinkt beim letzten Treffer, die Ladung wird getragen, **gutgeschrieben nur im Übergabe-Ereignis**.
- Werkstatt: Rohstoffe verlassen das Lager beim Aufheben, werden bei Übergabe zum Werkstattvorrat (`supply`), pro Zyklus genau einmal verbraucht. Produktion läuft nur, solange ein Waldling am Ort arbeitet.
- Abbruch (Abriss, Umzug, manuelle Ernte, Entfernen eines Bewohners): Reservierungen werden frei, getragene Waren genau einmal ins Lager gebucht (Rohstoffe zurück, Erzeugnisse geliefert).
- Speichern während einer Aktion speichert Schritt, Animationsuhr, Trefferzahl und Ladung; nach dem Laden geht es exakt dort weiter.

## Navigation

8-Nachbarn-A* (Diagonalen nur, wenn beide Nachbarn frei sind), Wege kosten 1,0, Wiese 1,8. Tümpel der Moorwiesen und steile Hänge des Hügellands kosten mehr (`scripts/sim/terrain.gd`, auch von der Darstellung und den Tieren benutzt); gesperrt sind sie nicht, damit niemand in alten Dörfern eingeschlossen wird. Die Glättung darf keine Abkürzung nehmen, die mehr Tümpel oder Hang kreuzt als der gesuchte Weg. Erreichbarkeitsregionen werden einmal pro Revision gefüllt, unerreichbare Ziele kosten daher keine Suche. Pfade werden geglättet (Linien bleiben auf freien Zellen, auf Wegen bleiben sie auf Wegen) und pro Revision zwischengespeichert. Das 4-Nachbarn-`route()` des Modells bleibt für bestehende Tests erhalten.

## Figur und Animation

Gewählt wurde ein **prozedurales 2D-Skelett** statt Einzelbildfolgen: Gelenke (Füße, Hüfte, Becken, Rumpf, Schultern, Ellbogen, Hände, Kopf) liegen in einem kleinen lokalen 3D-Raum und werden pro Blickrichtung isometrisch projiziert. An diesem Skelett hängen gemalte Teile aus `assets/painted/waldling/` (ein Bogen je Kleiderfarbe oder Kostüm: Kopf und Rumpf in fünf Ansichten, Stiefel, Unterarm, Ärmel, Hosenbein; dazu `werkzeug.png`), nach Tiefe sortiert. Die linken Ansichten sind gespiegelte rechte. Alle Lasten sind gemalte Teile (`ITEMS` im Rig, Bilder in `assets/painted/teile/`); nur Schnur, Schwimmer und Fisch am Haken der Angel sind gezeichnet. Schmieden, Lehren, Hauen und Graben haben eigene Posen; welche Werkstatt welche Bewegung zeigt, steht in `WORK_ANIM` (`anim_defs.gd`), Bergwerk und Gruben wählen sie in `Residents._step_anim()`. Beine und Arme nutzen Zwei-Knochen-IK.

Folgen: identische Proportionen, Kleidung und Fußpunkt in allen Richtungen; das Werkzeug bleibt immer in der rechten Hand (nur Kopf- und Rumpfbilder werden gespiegelt); 8 Blickrichtungen mit weichem Drehen über Zwischenrichtungen (Drehrate begrenzt). Gehen: 8 Phasen pro Zyklus, Standfuß bewegt sich linear mit Körpergeschwindigkeit zurück, Phase aus zurückgelegter Bodenstrecke → keine rutschenden Füße bei Wege-/Wiesentempo, Tragen und 1×–4×. Arbeitsanimationen: je 8 Bilder mit unterschiedlichen Bilddauern (Ausholen langsam, Schlag schnell).

`woodling_view.gd` zeichnet nur neu, wenn sich Animation, Bild, Richtung, Last oder Werkzeug ändern.

## Darstellung

- `ground`: Gelände, Ufer, Wege, Beetflächen, Grenzlinie des Baulandes – nur bei Weltänderung neu gezeichnet.
- `water`: Wellen und Schilf, jedes Bild.
- `objects`: Y-sortierte Knoten für Gebäude, Natur, Spezialistenhäuser (mit Schild) und Bewohner.
- `overlay`: Bauvorschau, Auswahl, Arbeitsradius, Partikel, Textanzeigen „+8 Holz“, Nacht, Vögel.
- Verdeckende Gebäude/Bäume vor Auswahl oder Baucursor werden transparent.
- Statussymbole: „?“ kein Arbeiter, „…“ wartet auf Waren, „II“ pausiert, „!“ kein Weg/eingeschlossen.
- Auswahl per Bild: Klick auf Dach, Wand oder Baumkrone wählt das Objekt (vorderstes gewinnt).

## Speichern und Migration

Schema 3 im bisherigen Dateinamen `village_v1.json`. Neu: Gebäude-IDs, Aussaat/Gießen, Bestände von Bäumen/Felsen, Werkstattvorrat, Bewohner (Position, Blickrichtung, Aufgabe, Schritt, Animationsuhr, Ladung, Kraft, Spezialist). Validierung wie bisher in ein temporäres Modell; ungültige Bewohnerzeilen werden verworfen und neu erzeugt, statt das Dorf abzulehnen. Schema 1/2 werden übernommen: IDs werden vergeben, Wald und Findlinge nur an Stellen ergänzt, die nichts blockieren, die Eigenproduktion alter Forsthütten/Steinbrüche wird durch Arbeitsgänge ersetzt. Getestet mit dem echten 0.3-Spielstand (`tests/fixtures`).

## Skalierung

Boden wird gecacht, Bewohner zeichnen nur bei Bildwechsel, Pfade werden gecacht, Erreichbarkeit vorab bestimmt. Eine gemessene Leistungsabnahme für sehr große Dörfer steht noch aus (siehe STATUS).

## Dorfgesellschaft (ab 1.0)

`society.gd` ist wie `residents.gd` zustandslos (statische Funktionen); der Zustand liegt im Dorfmodell: `research`, `loans`, `bonitaet`, `arrears`, `ledger`, `caravans`, `relations`, `saturation`, `routes`, `event`, `achievements`. `village._step()` ruft `Society.step()` auf: Karawanen laufen sekundengenau, Routen und Chronik alle 5 Sekunden, der Tagesabschluss (Abgaben, Unterhalt, Zinsen, Tilgung, Pfändung, Erholung der Nachfrage, Ereignis) einmal je Dorftag (240 s).

- Wirkungen greifen an wenigen Stellen in die Simulation: `Society.pace()` (Werkstatt-Tempo), `Society.growth()` (Wachstum), `Society.researched()` (Traglasten, Gehtempo, Lager, Ernte).
- Preise der Nachbarn: Grundpreis × Nachfragefaktor des Dorfes × Freundschaft, geteilt durch die Sättigung; jedes verkaufte Stück senkt den Preis des nächsten, die Sättigung fällt je Dorftag auf 60 %.
- Speichern: eigener Abschnitt `society` im Spielstand. Beim Laden werden ungültige Teile durch sichere Vorgaben ersetzt, das Dorf wird deshalb nie abgelehnt; versäumte Dorftage werden nicht nachgeholt.
- Neue Gebäude brauchen in der Regel nur eine Zeile in `content.gd` (Rezept, Schild, Bild, Farbton). Gräber (`gather` am eigenen Gebäude) nutzen die Schrittfolge des Steinsammlers mit eigener Ware.
- Lagergröße und vorhandene Spezialisten werden je `revision` einmal berechnet (`_refresh_cache`).

## Minispiele, Sammelbuch und Tagesaufgabe

`progress.gd` hält den Zustand der Minispiele im Dorfmodell: Bestwerte, Fischbuch, meiste Sterne je Spiel (`mini_stars`), gefundene Schätze (`treasures`) und den Tag der zuletzt erfüllten Tagesaufgabe (`daily_done`). Die Seiten des Sammelbuchs werden aus diesem Zustand abgeleitet (`page()`), nicht eigens gespeichert; Geschenke sind Dekorationen mit `book` in `content.gd`, je eine im Dorf. Die Tagesaufgabe hängt nur vom Kalendertag und den vorhandenen Gebäuden ab (`daily(v, tag)`); `pay()` merkt sich den Lohn der laufenden Runde (`round_pay`, nicht gespeichert), `game_end()` zahlt ihn bei erfüllter Aufgabe ein zweites Mal. Alte Spielstände laden ohne diese Felder und behalten ihre Fische und Rezepte.

## Besuche und Höhen

- **Dorfmitte**: Gebäude mit `centre` in `Content.DEFS`; `village.centre()` nennt den Ort (oder -1, -1), `near_centre()` den Umkreis für besseres Ausruhen. Die Wahrzeichen der Nachbarn haben die Kategorie „Nachbarn“, die es im Baumenü nicht gibt.
- **Wetter**: `sim/weather.gd`. `plan(tag)` rechnet das Wetter allein aus dem Dorftag, deshalb wird es nicht gespeichert und lässt sich vorhersagen; gespeichert werden nur stehende Pilze. Bei Gewitter bricht `Residents.step` Arbeit im Freien ab, `_job_shelter` schickt zum nächsten Dach (`village.shelters`).
- **Feste**: `sim/feasts.gd`, Tabelle `Content.FEASTS`. Der Festtag folgt allein aus dem Dorftag (jeder zweite Tag einer Jahreszeit); gespeichert werden Festwunsch, gefeierte Feste und Geschenke. `Residents.step` ruft einmal je Tag alle zum Platz (`r.called`), `Feasts.cells` merkt sich die Standplätze bis zur nächsten Änderung im Dorf. Festsymbol und Girlanden zeichnet nur `world_view`, sie stehen nicht im Gebäudemodell.
- **Geschichten und Erinnerungen**: `sim/stories.gd`, Texte in `data/stories.gd`. Jedes Kapitel hat mehrere Aufgaben; genommen wird die erste, die das Dorf schon kann, die letzte geht immer. Stand in `v.stories`, Erinnerungen in `v.met` (eigenes Dorf, nicht im Gastdorf). `Stories.mark` setzt Ausrufezeichen und Fundstück in das besuchte Dorf.
- **Figuren ohne Arbeit**: `sim/walkers.gd` (`v.walkers`) bewegt Besucher und Kinder mit der Wegsuche der Bewohner; wohin sie gehen, entscheidet ihr Besitzer (`sim/visits.gd` für Besucher). Gespräche mit ihnen und den Oberhäuptern zeigt `ui/talk_window.gd`.
- **Familien und Alter**: `sim/families.gd`. Einmal je Dorftag höchstens ein Abschied, ein neues Paar und eine Geburt. Kinder sind Figuren in `v.walkers` (`"kind"`) und belegen kein Bett. `Residents.sync_population` fragt für jedes freie Bett zuerst `Families.heir`, danach räumt `Families.tidy` Verweise auf. Ein Leben endet nur über `Families.farewell`: Waren ins Lager, Anliegen und Herzen weg, Erbe zieht ein. Geburtszeit und Lebenszeit (`since`, `life`) stehen am Bewohner; älteren Spielständen fehlen sie, dort werden sie beim Laden gestreut.
- **Pflücken nach der Ernte von Hand**: `Residents.send_picker` (aus `village.harvest`) gibt dem nächsten freien Waldling die Aufgabe `gather`; sie ist reine Anzeige und bucht nichts. `Residents.picking` sagt der Ansicht, wie viel noch hängt. Der Verweis `b.picker` wird nicht gespeichert.
- **Beete**: dieselbe Aufgabe `gather` mit der Bewegung der Frucht (`CROPS[..].anim`, `reap` oder `dig`); solange sie läuft, ist das Beet über `reserved["b<id>"]` für die Aussaat gesperrt und `_field_crop` zeichnet die reifen Pflanzen weiter (weniger, je kleiner `Residents.picking`). Ereignisse einer `gather`-Aufgabe buchen nie etwas (`_event` kehrt vorher um).
- **Werkstatt-Bewegungen**: `AnimDefs.WORK_ANIM` ordnet jeder Werkstatt eine Bewegung zu (`shear`, `milk`, `weave`, `throw`, `press`, `stoke`, `hang` neben den älteren). Werkplätze ohne gemaltes Bild (Schere, Eimer, Webstuhl, Töpferscheibe, Hebelpresse) zeichnet `woodling_rig.gd` selbst (`DRAWN`). Im Schritt `work` dreht `_action` den Waldling zur Seite, wenn er sonst von hinten zu sehen wäre.
- **Nachtschlaf**: `_job_idle` startet nachts (`Families.NIGHT`) die Aufgabe `rest` mit `sleep`; sie dauert nur `NAP` Sekunden und wird dann neu gewählt, damit Arbeit Vorrang behält.
- **Besondere Waldlinge**: `assign_jobs` gibt ihnen nur einen Betrieb ihres Handwerks (`SPECIALISTS[..].job`), ohne dort einen Platz zu verbrauchen; `choose_task` lässt für sie Baustellen und Beete aus (`Residents.helps`: nur die Gärtnerin hilft auf den Beeten), `Residents.hands` zählt die Arbeitskräfte ohne sie.
- **Geschichte und Tipps**: `scripts/data/storyline.gd` hält Kapitel, Texte, Einführung und die Ziele nach den Aufträgen (`STEPS`, gleiche Form wie `QUESTS`); `village.story` zählt sie, `check_quests` zahlt sie. `scripts/sim/guide.gd` rechnet rein aus dem Dorf: Stelle in der Geschichte, Ziel, Aufgabenzeile und die Tipps (`tips`, dringendste zuerst, nie leer). Der Kasten und die Uhr dazu stehen in `game.gd` (`_guide_tick`, `_show_tip`, `_update_guide`); gespeichert werden `story`, `story_seen`, `tutorial`.
- **Warenbilanz**: `village._note_flow` vergleicht vor jedem Schritt das Lager mit dem Stand davor und zählt Zugang und Abgang je Ware und Dorftag (`flow`, `flow_last`); so zählt jede Quelle mit, ohne dass sie davon weiß. `village.balance()` liefert die Zeilen für die Seite „Waren“ im Dorfbuch (`game.balance_text`).
- **Spiele, Geschichten, Lehre**: ebenfalls `sim/families.gd`. Laufende Spiele stehen in `v.games` und werden nicht gespeichert; nach dem Laden beginnen die Kinder neu. Bewohneraufgaben `tell`, `learn` und `parade` in `residents.gd`; Tafel, Sitzplätze und Weg des Lichterzugs berechnet `Feasts.cells` mit den Standplätzen.
- **Fotomodus**: `ui/photo_mode.gd`, geöffnet solange `game.photo` gesetzt ist. `world_view` zeichnet dann alles unter `_paint_marks` nicht.
- **Gastdorf**: `Neighbors.build()` füllt ein zweites Dorfmodell (`guest = true`) aus `Content.NEIGHBOR_VILLAGES`, immer gleich für denselben Freundschaftsstand. `game.visit()` tauscht nur das angezeigte Modell aus, das eigene liegt solange in `game.home` und läuft weiter. Gespeichert, gekauft und geliefert wird immer über `own_village()`. Im Gastdorf laufen weder Aufträge noch Hunger, Anliegen oder Gemeindekasse.
- **Höhen**: `Terrain.lift()` ist nur Darstellung, die Regeln kennen keine Höhe. `world_view.grid_to_screen()` zieht sie ab, `game.ground_at()` rechnet sie für Klicks zurück. Das Gelände zeichnet über die flache Fläche ein angehobenes Netz und gibt dem Shader den flachen Ort als UV mit. `Terrain.raised` schaltet die Darstellung mit dem Hügelland ein. Über etwa 40 Bildpunkten Höhe würden Hänge sich überdecken; `auswahl_test` prüft das.
