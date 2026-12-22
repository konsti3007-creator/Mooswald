extends RefCounted
## The story of Mooswinkel, told by Uhla, the old owl in the village linden.
## Its first parts belong to the quests of the introduction (content.gd,
## QUESTS, same index); STEPS go on from there. See sim/guide.gd.

const TELLER := "Uhla, die Eule in der Linde"

## First steps of a new village; game.gd knows when each one is done.
const TUTORIAL := [
	{"task": "Schau dich um", "text": "Schuhu! Ich bin Uhla und wohne in der alten Dorflinde. Der große Sturm hat den Wald zerzaust, und deine Waldlinge haben hier ein neues Zuhause gefunden. Sieh dir erst einmal alles an: Verschiebe die Karte mit W, A, S, D oder mit gedrückter mittlerer Maustaste und zoome mit dem Mausrad.", "tip": "Drücke die Taste D oder drehe am Mausrad, dann geht es weiter."},
	{"task": "Klicke einen Waldling oder ein Gebäude an", "text": "Gut! Deine Waldlinge arbeiten von selbst: Sie säen, gießen, fällen Bäume und tragen alles ins Lager. Klicke einen Waldling oder ein Gebäude an, dann siehst du rechts, was dort gerade geschieht.", "tip": "Klicke mit der linken Maustaste auf das Wurzelhäuschen oder auf einen Waldling. Rechts öffnet sich die Auskunft."},
	{"task": "Öffne das Baumenü", "text": "Du entscheidest, was gebaut wird, und du erntest. Links am Rand findest du die Bauleiste: Klicke dort auf „Wohnen“, dann klappen die Häuser auf.", "tip": "Ganz links ist eine schmale Leiste mit runden Knöpfen. Fahre mit der Maus darüber, bis „Wohnen“ erscheint, und klicke darauf."},
]

## Chapters start at a position in the story (quests first, then STEPS).
const CHAPTERS := [
	{"from": 0, "title": "Ankunft an der Linde"},
	{"from": 4, "title": "Brot und Handwerk"},
	{"from": 7, "title": "Süßer Sommer"},
	{"from": 11, "title": "Über die Lichtung hinaus"},
	{"from": 14, "title": "Die Meister kehren heim"},
	{"from": 21, "title": "Tief in der Erde"},
	{"from": 25, "title": "Ein Dorf mit Stimme"},
	{"from": 31, "title": "Freunde hinter den Hügeln"},
	{"from": 34, "title": "Das Licht von Mooswinkel"},
]

## Goals after the introduction, in the form of the quests.
const STEPS := [
	{"title": "Vorräte unter Dach", "hint": "Baue eine Vorratsscheune.", "kind": "Lager", "goal": 1, "coins": 120, "xp": 100},
	{"title": "Birka kehrt heim", "hint": "Baue die Hütte der Holzmeisterin.", "kind": "HausHolz", "goal": 1, "coins": 120, "xp": 100},
	{"title": "Stille am Wasser", "hint": "Baue eine Anglerhütte.", "kind": "Angler", "goal": 1, "coins": 130, "xp": 110},
	{"title": "Gackern am Morgen", "hint": "Baue einen Hühnerhof.", "kind": "Huehnerhof", "goal": 1, "coins": 140, "xp": 120},
	{"title": "Ein Korb voll Eier", "hint": "Sammle insgesamt zwölf Eier.", "product": "eier", "goal": 12, "coins": 150, "xp": 130},
	{"title": "Der kleine Obstgarten", "hint": "Pflanze zwei Apfelbäume.", "kind": "Apfelbaum", "goal": 2, "coins": 160, "xp": 130},
	{"title": "Goldener Saft", "hint": "Presse insgesamt sechs Krüge Saft.", "product": "saft", "goal": 6, "coins": 200, "xp": 160},
	{"title": "Lehm vom Ufer", "hint": "Baue eine Lehmgrube am Wasser.", "kind": "Lehmgrube", "goal": 1, "coins": 220, "xp": 170},
	{"title": "Der Meiler raucht", "hint": "Baue eine Köhlerei.", "kind": "Koehlerei", "goal": 1, "coins": 220, "xp": 170},
	{"title": "Stein auf Stein", "hint": "Brenne insgesamt zwölf Ziegel.", "product": "ziegel", "goal": 12, "coins": 280, "xp": 200},
	{"title": "Wollige Nachbarn", "hint": "Baue eine Schafweide.", "kind": "Schafweide", "goal": 1, "coins": 280, "xp": 200},
	{"title": "Die Waldschule", "hint": "Baue eine Waldschule.", "kind": "Schule", "goal": 1, "coins": 350, "xp": 240},
	{"title": "Ein Haus für alle", "hint": "Baue das Rathaus.", "kind": "Rathaus", "goal": 1, "coins": 400, "xp": 260},
	{"title": "Der erste Stollen", "hint": "Baue ein Bergwerk.", "kind": "Bergwerk", "goal": 1, "coins": 400, "xp": 260},
	{"title": "Glühendes Erz", "hint": "Schmilz insgesamt sechs Barren.", "product": "barren", "goal": 6, "coins": 450, "xp": 280},
	{"title": "Hammer und Amboss", "hint": "Schmiede insgesamt vier Werkzeuge.", "product": "werkzeug", "goal": 4, "coins": 500, "xp": 300},
	{"title": "Feines Tuch", "hint": "Webe insgesamt sechs Ballen Stoff.", "product": "stoff", "goal": 6, "coins": 500, "xp": 300},
	{"title": "Karawanen", "hint": "Baue das Handelskontor.", "kind": "Kontor", "goal": 1, "coins": 600, "xp": 340},
	{"title": "Das Hügelland", "hint": "Erschließe das Hügelland im Osten.", "expansion": 3, "goal": 3, "coins": 700, "xp": 380},
	{"title": "Durchsichtig wie Tau", "hint": "Blase insgesamt sechs Scheiben Glas.", "product": "glas", "goal": 6, "coins": 700, "xp": 380},
	{"title": "Tausend Seiten", "hint": "Baue die Bibliothek.", "kind": "Bibliothek", "goal": 1, "coins": 800, "xp": 420},
	{"title": "Kristalllicht", "hint": "Stelle sechs Kristalllaternen auf.", "kind": "Kristalllaterne", "goal": 6, "coins": 900, "xp": 460},
	{"title": "Die hohe Schule", "hint": "Baue die Universität.", "kind": "Universitaet", "goal": 1, "coins": 1200, "xp": 600},
	{"title": "Das Licht von Mooswinkel", "hint": "Baue die Akademie der Meister.", "kind": "Akademie", "goal": 1, "coins": 2000, "xp": 900},
]

## What Uhla tells when a part begins, by position in the story.
const TEXTS := [
	"Nach dem Sturm ist nur ein Wurzelhäuschen stehen geblieben. Drüben im Farn warten noch Waldlinge, die kein Dach haben. Bau ihnen ein zweites Häuschen, dann ziehen zwei weitere bei uns ein.",
	"Vier hungrige Mäuler mehr! Korn wächst schnell. Lege Ackerbeete an, die Waldlinge säen von selbst. Das Ernten ist deine Sache: Reife Beete anklicken.",
	"Auf Wegen laufen die Waldlinge schneller, und jedes Haus braucht einen Ausgang. Zieh Waldwege durchs Dorf, mit gedrückter Maustaste geht es in einem Zug.",
	"Der Sturm hat viele Bäume umgeworfen. In einer Forsthütte fällen die Waldlinge Holz und pflanzen junge Bäume nach, so bleibt der Wald unser Freund.",
	"Aus Stämmen werden Bretter, aus Korn wird Mehl. Mit einer Sägemühle und einer Kornmühle beginnt in Mooswinkel das Handwerk.",
	"Riechst du das? Noch nicht! Uns fehlt eine Ofenstube. Aus Mehl wird dort Brot, und satte Waldlinge arbeiten flinker.",
	"Ein Dorf braucht einen Platz zum Plaudern. Ein Brunnen und ein paar Blumen, mehr braucht es nicht. Dann singen die Waldlinge wieder.",
	"Am Waldrand habe ich Beeren gesehen. In einem Beerengarten wachsen sie dicht an dicht, und pflücken darfst wieder du.",
	"Hörst du das Summen? Die Bienen suchen ein Zuhause. In einer Sonnenimkerei schenken sie uns Honig.",
	"Honig und Beeren! Daraus kocht die Marmeladenküche Gläser voller Sommer. Die mögen sogar die Nachbarn.",
	"Wanderer klopfen an und möchten bleiben. Ein Gasthaus gibt ihnen Brot und Marmelade, und sie lassen Münzen da.",
	"Es wird eng unter der Linde. Hinter den Brombeeren liegt die östliche Lichtung. Mit Brettern, Stein und Münzen machen wir sie urbar.",
	"Früher leuchtete der ganze Wald. Der Sturm hat die Lichter gelöscht. Stell Glühwürmchenlaternen auf, dann finden auch die Verirrten zu uns.",
	"Die Laternen sind weit zu sehen. Von Süden her winkt eine Wiese. Dort ist Platz für alles, was noch kommt.",
	"Jetzt beginnt der schönere Teil. Der Sturm hat unsere Meister in alle Winde verstreut, und ich will sie heimrufen. Vorher brauchen wir Platz für Vorräte: eine Vorratsscheune.",
	"Birka, die Holzmeisterin, sitzt bei den Birken und traut sich nicht her. Bau ihr eine Hütte, dann kommt sie, und die Holzfäller tragen mehr.",
	"Am Teich springt der Fisch. Eine Anglerhütte am Wasser bringt Abwechslung auf den Tisch.",
	"Was wäre ein Morgen ohne Gackern? Ein Hühnerhof braucht nur etwas Korn.",
	"Die Hühner legen fleißig, wenn jemand sie füttert. Sorge dafür, dass Korn im Lager bleibt, dann füllt sich der Eierkorb.",
	"Apfelbäume brauchen Geduld und tragen nur in der warmen Zeit. Pflanze zwei, und denk daran: Im Winter ruht das Obst.",
	"Aus Äpfeln presst die Mosterei goldenen Saft. Baue eine und ernte deine Bäume, wenn die Äpfel rot sind.",
	"Die Meister erzählen von Häusern aus Stein, die kein Sturm umwirft. Dafür brauchen wir Ziegel. Der erste Schritt: Lehm vom Ufer.",
	"Für den Brennofen braucht es Holzkohle. In der Köhlerei wird aus Holz langsam Kohle.",
	"Lehm und Holz hast du. Die Töpferei brennt daraus Ziegel. Mit Ziegeln wachsen deine Häuser in die Höhe.",
	"Flocke, die Hirtin, sucht eine Weide für ihre Schafe. Eine Schafweide gibt Wolle für warme Tücher.",
	"Die Kinder im Dorf stellen mehr Fragen, als ich Federn habe. Eine Waldschule sammelt Wissen, und mit Wissen lässt sich forschen. Schau danach ins Dorfbuch, Taste B.",
	"Ein Dorf, das wächst, muss sich beraten. Im Rathaus gibt es eine Gemeindekasse, Feste und große Vorhaben.",
	"Stollo, der Bergmann, klopft schon lange an die Felsen. Im Berg liegt Erz. Baue ein Bergwerk.",
	"Erz allein glänzt nicht. Die Schmelze macht daraus mit Kohle feste Barren.",
	"Glut, die Schmiedin, wartet auf Barren. In der Schmiede werden daraus Werkzeuge, und mit Werkzeug gelingen die Meisterausbauten.",
	"Wolle von den Schafen, Flachs vom Beet: Die Weberei macht daraus Stoff. Säe Flachs auf einem Ackerbeet.",
	"Hinter den Hügeln leben andere Dörfer, und sie haben den Sturm auch überstanden. Ein Handelskontor schickt Karawanen zu ihnen. Die Waldkarte öffnest du mit K.",
	"Die Karawanen erzählen vom Hügelland im Osten. Dort ist Platz für Stollen und Weiden. Erschließe es.",
	"Sand, Kohle und Feuer: In der Glashütte entsteht Glas. Damit bekommen die großen Häuser ihre Fenster.",
	"Alles, was wir gelernt haben, soll nicht wieder verwehen. Eine Bibliothek bewahrt es auf und bringt die Forschung voran.",
	"Weißt du noch, die Lichter im Wald? Kristalllaternen leuchten heller als alle Glühwürmchen. Stell sechs davon auf.",
	"Aus der Schule ist längst mehr geworden. Eine Universität zieht Gelehrte aus allen Dörfern an.",
	"Ein letzter Wunsch, kleiner Baumeister: eine Akademie der Meister. Dann leuchtet Mooswinkel weiter, als der Sturm je gereicht hat.",
]

const ENDING := "Schuhu! Der Wald leuchtet wieder, heller als vor dem Sturm. Meine Geschichte ist erzählt, deine geht weiter: Die Dorfwünsche, die Feste, die Nachbarn und die Familien bleiben. Und ich bleibe in der Linde und gebe dir Tipps, wann immer du nicht weiterweißt."
