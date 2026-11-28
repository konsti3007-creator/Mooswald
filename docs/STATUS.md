# Stand und offene Aufgaben – 0.11.0

**Entwicklungsfassung. Keine Vollversion.** Etappen A–D sind im Spiel umgesetzt und automatisiert geprüft; Etappe E (Wirtschaft, Inhalte, Oberfläche, Veröffentlichung) ist begonnen, aber nicht abgeschlossen.

## Etappen

| Etappe | Stand |
| --- | --- |
| A Bewohner mit überzeugendem Laufen | Umgesetzt: 2D-Skelett, 8 Richtungen, 8 Gehphasen, bewegungsgekoppelt, weiches Drehen, Ruhe/Umschauen/Sitzen, Y-Sortierung. Visuell geprüft über Kontaktbögen und Spielbilder. Feinschliff offen (s. u.). |
| B Holzabbau | Umgesetzt: Waldbäume mit Bestand, Arbeitsort am Baum, Ausrichten, Axt ziehen, 4 Schläge mit Splittern/Wackeln/Geräusch, Fällen, Stumpf → Setzling → Baum, Förster pflanzen nach, Holz erst bei Übergabe. |
| C Steinabbau und Ernte | Umgesetzt: Findlinge (nachwachsend) bzw. eigene Felswand, Spitzhacke mit Funken/Staub; Säen, Gießen, Sichelernte, Beerenpflücken mit Korb, Transport nach Hause. |
| D Warentransport und Werkstätten | Umgesetzt: Rohstoffe holen und bringen, Arbeit an Sägemühle, Kornmühle, Ofenstube, Imkerei, Marmeladenküche, Gasthaus mit eigenen Animationen; Produktion nur mit Arbeiter. |
| E Wirtschaft, Inhalte, Oberfläche, Veröffentlichung | Teilweise: 8 besondere Bewohnerhäuser, Optionen mit drei Lautstärken, Beenden-Dialog, Bildauswahl, Statussymbole, Bewohner-Infos. Offen: siehe Liste. |

## Neu auf Wunsch: besondere Bewohnerhäuser

Kategorie „Bewohner“, je Haus genau einmal baubar, jedes bringt einen bestimmten Waldling mit Effekt:
Birka (Holzmeisterin, +2 Holz/Gang) · Ilvi (Gärtnerin, Beete +20 %) · Kolbo (Steinkundiger, +2 Stein, Findlinge schneller) · Zimmerling (Baumeister, Ausbau −20 %) · Mehlwin (Bäcker, +1 Brot) · Summa (Imkerin, +1 Honig) · Salbei (Kräuterkundige, doppelte Erholung, −25 % Nahrung) · Taler (Händler, +30 % Verkauf, +20 % Auftragslohn).
Seit 0.8 hat jedes dieser Häuser ein eigenes gemaltes Bild.

## Ausbauplan

Der weitere Ausbau folgt [PLAN.md](PLAN.md). Stand der Phasen:

| Phase | Stand |
| --- | --- |
| 1 Fundament | Erledigt (0.5/0.6): Inhaltsdaten ausgelagert, endlose Stufen, Lieferwünsche, Warteplätze, Lageransicht, Lagergrenzen und Vorratsscheune. Offen: Balance der Einführung (in ~22 Spielminuten durch). |
| Jahreszeiten-Grafik (aus Phase 8 vorgezogen) | Erledigt in 0.5. Offen: mehr Schnee auf Dächern, eigene Wintergrafik für Beete. |
| 2 Felder und Angeln | Erledigt in 0.6: 8 Sorten, überreif, Anglerhütte, Räucherkate. Offen: Angel-Minispiel (optional), mehrere Fischarten, eigene Bilder für Anglerhütte/Scheune/Räucherkate. |
| 3 Tiere | Erledigt in 0.7: Tier-Skelett mit 8 Arten, drei Gehege, Käserei, Wildtiere mit Ausweichen, Winterruhe und Klick-Bonus. Offen: Esel als Lastenträger, Hofhund, Scheren/Melken als eigene Animationen, Wolle/Milch weiterverarbeiten (Weberei folgt in Phase 4). |
| 4 Rohstoffe und Metall | Kern erledigt in 0.9: Köhlerei, Lehmgrube, Töpferei, Bergwerk, Schmelze, Schmiede, Sandgrube, Glashütte, Weberei, Goldschmiede; zehn neue Waren; Werkzeug als Bedarf. In 0.10: Gold und Edelsteine als seltene Funde im Bergwerk, Schmuck aus Gold und Edelsteinen. Offen: eigenes Hügelland-Gebiet mit Erzadern (Bergwerk steht derzeit überall), Silber, Kristallgrotte, Schürf-Minispiel, Nägel, Krüge, Ziegel/Nägel als Ausbaukosten, eigene Bilder und eigene Arbeitsanimationen. |
| 5 Forschung | Erledigt in 0.11: Papiermühle, Waldschule, Bibliothek, Universität, Akademie, 14 Forschungen in fünf Zweigen, endlose Meisterstufen, Dorfbuch. Offen: sichtbares Forschen an Pulten (eigene Animation), Zweige Tiere/Finanzen/Kultur, mehr freischaltbare Inhalte. |
| 6–7 | Noch nicht begonnen. Nächste Phase: 6 Gemeindekasse (wartet auf Entscheidung zu Unterhalt und Überschuldung). |
| 8 Endloser Inhalt | Teilweise in 0.11: vier Ereignisse, Chronik mit 13 Auszeichnungen und Dorfruf, Bergmann als weiterer Spezialist. Offen: erzeugte Gebietsabschnitte, weitere Ereignisse, Sturm ohne eigenes Wetterbild. |
| Minispiele (aus Phase 2/4) | Erledigt in 0.11: Angeln, Schürfen, Backen. Offen: Schwierigkeitsstufen, Klang, Touch-Bedienung. |
| 9 | Noch nicht begonnen. |

## Bekannte Fehler und Mängel

1. Wartende Waldlinge weichen jetzt aus; Träger können sich an Abladestellen kurz überlappen.
2. Einführung in ca. 22 Spielminuten durch; danach Stufen deutlich langsamer (Stufe 8 nach ca. 57 Minuten). Langzeitbalance offen.
3. Neue Gebäude (Anglerhütte, Vorratsscheune, Räucherkate) nutzen vorhandene Bilder mit Schild; eigene Grafiken fehlen. Feldfrüchte färben sich im Herbst mit dem Laub um.
4. Rechte Reiterleiste ist bei 4 Reitern knapp; kleine Bildschirme nicht geprüft.
5. Im Winter liegt auf Gebäudedächern nur wenig Schnee; im Schnee bleiben vereinzelt grünlich-graue Grasflecken.
6. Findlinge, Stümpfe und Gehege sind Vektorgrafik und etwas flacher als die gemalten Gebäude; Anglerhütte, Vorratsscheune, Räucherkate und Käserei nutzen noch Platzhalterbilder mit Schild.
7. Kein Zurück-Weg für Bewohner, die dauerhaft blockiert sind, außer Neuversuch; keine Benachrichtigung über die Statusleiste.
8. Nach dem Laden eines migrierten Standes kann die erste Statusmeldung von einer anderen Meldung überdeckt werden.
9. Die zehn Betriebe aus 0.9 nutzen Platzhalterbilder mit Schild und vorhandene Arbeitsanimationen (z. B. Sägen für das Weben). Im Infofeld heißt die Arbeit in Grube und Bergwerk noch „Steinsammler“.
11. Die Gebäude aus 0.11 (Schulen, Papiermühle, Stollenhaus, Kristalllaterne) nutzen ebenfalls Platzhalterbilder; die Kristalllaterne leuchtet wie die normale Laterne. Esel sind schlicht gezeichnet.
12. Forschungskosten, Ereignisse, Auszeichnungen und Minispiel-Belohnungen sind nur rechnerisch gesetzt und nicht von Menschen gespielt. Minispiele wurden automatisch und per Standbild geprüft, nicht von Hand gespielt.
10. Balance der neuen Ketten ist nur rechnerisch gesetzt und nicht von Menschen gespielt. Der Reiter „Handwerk“ hat jetzt 21 Einträge und muss gescrollt werden.

## Noch notwendig für eine Vollversion

1. Langzeitbalance mit menschlichen Spieltests; Erfahrungskurve, Kosten, Erträge, Lagergrenzen, Nachfrage.
2. Mehr Inhalte nach den 14 Aufträgen: weitere Produktionsketten, Ereignisse, Gebiete mit eigenem Charakter, Aufträge für die Spezialisten.
3. Eigene gemalte Grafiken für Spezialistenhäuser, Findlinge, Werkstatt-Requisiten; Rig-Feinschliff (Hände, Gesichtsausdruck, Übergänge zwischen Aktionen).
4. Ausweichen und Warteplätze für Bewohner; Anzeige „wer arbeitet wo“ in der Welt.
5. Einführung als geführtes Tutorial statt nur Hilfefenster; Kontexthilfe.
6. Leistungsmessung mit großem Dorf; ggf. Bewohner-Bilder vorrendern (SpriteFrames-Cache).
7. Hörprüfung, Musik.
8. Auflösungen/Schriftgrößen, UI-Skalierung.
9. Regulärer Export mit Templates, Installer, Signierung; danach Android/Touch.
