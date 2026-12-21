extends RefCounted
## Texts and tasks of the neighbour villages: the stories of the elders (one
## chapter per heart of friendship), what the villagers say, and visitors.
##
## A chapter: "say" what the elder tells, "tasks" [kind, key, amount, sentence]
## in order of preference (the first one the village can do is asked), "thanks".
## The last task of every chapter needs nothing but wood, stone, food or a walk.
## Kinds: bringen (good), minispiel (game), bauen (decoration at home),
## suchen (lost thing in that village), brief (letter to another village).

const CHAPTERS := {
	"schilfhafen": [
		{"say": "Du kannst schweigen, ja? Hinter dem Räucherhaus liegt etwas unter einer Plane. Mein altes Boot. Als ich jung war, ist es gesunken, und seitdem flicke ich heimlich daran.",
		"tasks": [["bringen", "bretter", 12, "Der Rumpf hat ein Loch, so groß wie ein Kürbis. Ein paar gute Bretter wären ein Anfang."], ["bringen", "holz", 20, "Der Rumpf hat ein Loch, so groß wie ein Kürbis. Ein paar Stämme wären ein Anfang."]],
		"thanks": "Die passen, als wären sie dafür gewachsen. Und zu niemandem ein Wort, ja?"},
		{"say": "Der Rumpf ist dicht! Jetzt fehlt mir nur noch der Bootshaken. Den habe ich gestern im Dunkeln verlegt, weil ich ja kein Licht machen darf.",
		"tasks": [["suchen", "Bootshaken", 1, "Schaust du dich im Dorf um? Er blinkt ein bisschen, wenn die Sonne darauf fällt."]],
		"thanks": "Da lag er? Genau dort bin ich heute früh darübergestolpert. Auf dich ist Verlass."},
		{"say": "Ein Boot braucht ein Segel. Nebula aus dem Moor näht die schönsten, aber ich traue mich nicht zu fragen. Sie würde wissen wollen, wofür.",
		"tasks": [["brief", "nebelmoor", 1, "Bringst du ihr diesen Brief? Lies ihn ruhig. Es steht nur „bitte“ darin."]],
		"thanks": "Sie hat gleich eines mitgegeben? Und gar nicht gefragt? Dann weiß sie es schon. Nebula weiß immer alles."},
		{"say": "Es ist fertig. Seit drei Tagen. Ich stehe jeden Morgen davor und finde einen neuen Grund, warum es heute nicht geht. Zu windig. Zu still. Zu mittwochs.",
		"tasks": [["minispiel", "angeln", 3, "Weißt du was? Fang du zuerst drei Fische. Wenn das Wasser zu dir freundlich ist, ist es das vielleicht auch zu mir."], ["bringen", "nahrung", 15, "Weißt du was? Bring mir Proviant. Mit vollem Korb gibt es keine Ausrede mehr."]],
		"thanks": "Gut. Gut! Dann also morgen früh. Wenn es nicht regnet. Nein: auch wenn es regnet."},
		{"say": "Heute. Das ganze Dorf steht am Ufer, irgendwer hat geplaudert. Ich habe weiche Knie wie damals mit zwölf.",
		"tasks": [["bauen", "Laterne", 1, "Stell bei dir zu Hause eine Laterne auf. Dann weiß ich, dass jemand auf mich wartet, wenn ich hinausfahre."], ["bringen", "holz", 25, "Bring mir Holz für ein Feuer am Ufer. Dann weiß ich, dass jemand auf mich wartet, wenn ich hinausfahre."]],
		"thanks": "Es schwimmt! Hast du gesehen? Es schwimmt, und ich auch, beinahe. Nimm diesen kleinen Leuchtturm mit. Er brennt für alle, die sich erst spät trauen."}],
	"steinklamm": [
		{"say": "Was willst du. Hm. Setz dich halt. Hörst du das? Eben. Nichts. Früher hat der große Stollen gesungen, jeden Abend. Seit dem Winter ist er still.",
		"tasks": [["bringen", "stein", 15, "Ich will nachsehen, aber der Eingang bröckelt. Bring Steine zum Abstützen. Bitte. Das Wort sage ich nur einmal."]],
		"thanks": "Hm. Ordentliche Steine. Mehr sage ich nicht."},
		{"say": "Der Eingang hält. Drinnen ist es dunkel wie im Hosenbein, und meine Augen sind auch nicht mehr die besten.",
		"tasks": [["minispiel", "schuerfen", 1, "Geh du einmal bei dir in den Berg und schau, ob du das Graben im Dunkeln kannst. Zwei Sterne, sonst nehme ich dich nicht mit."], ["bringen", "holz", 20, "Bring Holz für Fackeln. Eine ganze Menge. Ich stolpere ungern."]],
		"thanks": "Nicht schlecht. Hm. Eigentlich sogar gut. Aber bild dir nichts ein."},
		{"say": "Ich habe es gefunden. Vor dem Loch, durch das der Wind pfeift, liegt eine Stimmgabel. Lag. Jetzt liegt sie irgendwo im Dorf, weil ich sie vor Schreck fallen ließ.",
		"tasks": [["suchen", "Stimmgabel", 1, "Such sie. Und lach nicht."]],
		"thanks": "Da ist sie. Meine Großmutter hat sie geschmiedet. Damit hat sie dem Berg den Ton gegeben. Das hatte ich vergessen."},
		{"say": "Der Berg brummt wieder. Aber falsch, einen halben Ton zu tief. Almfried hat das beste Gehör weit und breit. Wir reden nur seit der Sache mit dem Käse nicht mehr.",
		"tasks": [["brief", "hochalm", 1, "Bring ihm den Brief hier. Sag nicht, dass ich gelächelt habe. Habe ich nämlich nicht."]],
		"thanks": "Er kommt? Mit Käse? Seinen Käse bringt er mit. Na, wartet nur. Hm. Danke."},
		{"say": "Heute Abend stimmen wir ihn. Almfried hört, ich schlage an. Und weil du daran schuld bist, sollst du etwas beitragen.",
		"tasks": [["bringen", "kaese", 6, "Bring Käse mit, einen neutralen. Dann muss keiner entscheiden, wessen Käse besser ist."], ["bringen", "brot", 8, "Bring Brot mit. Zu zwei Sorten Käse braucht es sehr viel Brot."], ["bringen", "nahrung", 20, "Bring etwas zu essen mit, irgendetwas. Hauptsache, keinen Käse."]],
		"thanks": "Hörst du? Er singt. Ich habe mitgesungen, das hast du nicht gehört, verstanden? Hier. Ein Stück vom singenden Fels. Stell ihn in den Wind."}],
	"rebenau": [
		{"say": "Meine Großmutter hatte einen Apfel, der schmeckte nach Zimt und Sommer. Der Baum ist lange fort, und den Namen der Sorte wusste nur sie. Ich möchte ihn so gern noch einmal schmecken.",
		"tasks": [["suchen", "Gartenbuch", 1, "Ihr Gartenbuch muss noch irgendwo hier im Dorf liegen. Hilfst du mir suchen?"]],
		"thanks": "Das ist ihre Schrift! Ganz krumm vor lauter Eile. Hier steht: „Den Zweig habe ich dem Hirten gegeben.“"},
		{"say": "Der Hirte, das kann nur die Hochalm sein. Dort oben wachsen doch gar keine Äpfel. Oder?",
		"tasks": [["brief", "hochalm", 1, "Fragst du Almfried für mich? Ich habe alles aufgeschrieben, samt einer Zeichnung vom Blatt."]],
		"thanks": "Er hat ihn wirklich gehabt! Und dann gegen einen Regenschirm getauscht. In Eichenfurt. Ach, Almfried."},
		{"say": "In Eichenfurt wird alles aufgeschrieben, was je getauscht wurde. Talerine findet es bestimmt, wenn man sie freundlich fragt.",
		"tasks": [["brief", "eichenfurt", 1, "Gehst du noch einmal für mich? Ich lege ihr getrocknete Kirschen in den Brief."]],
		"thanks": "Ein Reisender nahm ihn mit ins Moor, sagt sie, weil dort die Erde so schwarz ist. Dort wächst er vielleicht noch!"},
		{"say": "Nebula hat geantwortet: Ein krummer Baum mit roten Äpfeln steht hinter ihrem Haus. Sie schickt mir einen Zweig. Jetzt muss alles vorbereitet sein.",
		"tasks": [["bringen", "glas", 4, "Ein junger Zweig friert leicht. Aus Glas könnte ich ihm ein kleines Haus bauen."], ["bringen", "holz", 20, "Ein junger Zweig friert leicht. Aus Holz baue ich ihm einen Windschutz."]],
		"thanks": "Wie schön das geworden ist. Er hat schon eine Knospe, siehst du? Ganz oben, die kleine."},
		{"say": "Er wächst. Und weißt du, was ich gelernt habe? Der Apfel war nie verloren. Er ist nur weitergegeben worden. Das möchte ich jetzt auch tun.",
		"tasks": [["bauen", "Baum", 1, "Pflanz bei dir einen Baum. Irgendeinen. Dann blüht bei uns beiden etwas."], ["bauen", "Blumenbeet", 2, "Leg bei dir zwei Blumenbeete an. Dann blüht bei uns beiden etwas."], ["bringen", "nahrung", 20, "Bring etwas für die Tafel unter dem Baum mit. Heute wird geteilt."]],
		"thanks": "Nimm diesen jungen Baum. Er schmeckt nach Zimt und Sommer. Und wenn jemand fragt: Gib einen Zweig weiter."}],
	"eichenfurt": [
		{"say": "Willkommen, willkommen! Was darf es sein? Ich verkaufe dir alles. Nur eines habe ich nicht im Regal: jemanden, der einfach so vorbeikommt. Du? Einfach so? Oh.",
		"tasks": [["bringen", "brot", 5, "Dann, äh, essen wir zusammen? Du bringst Brot, ich bringe … ich weiß gar nicht, was man da bringt."], ["bringen", "nahrung", 15, "Dann, äh, essen wir zusammen? Du bringst etwas mit, ich bringe … ich weiß gar nicht, was man da bringt."]],
		"thanks": "Das war schön. Was schulde ich dir? Nichts? Wie bucht man denn nichts?"},
		{"say": "Ich habe nachgedacht. Vielleicht muss man Freunde beschenken. Ich habe mein schönstes Stück verschenkt, und der Beschenkte hat mir Geld dafür hingelegt!",
		"tasks": [["suchen", "Silberknopf", 1, "Vor Ärger ist mir der Silberknopf vom Mantel gesprungen. Hilfst du mir suchen? Das ist kein Auftrag. Nur … helfen."]],
		"thanks": "Du hast ihn! Und wir haben dabei zweimal gelacht. Ich habe mitgezählt. Alte Gewohnheit."},
		{"say": "Wellmut unten am See, der verschenkt seine Fische einfach! Und alle mögen ihn. Wie macht der das?",
		"tasks": [["brief", "schilfhafen", 1, "Frag ihn für mich. Ich habe die Frage aufgeschrieben. Den Brief habe ich nicht verkauft, siehst du, ich lerne."]],
		"thanks": "„Setz dich dazu, bevor du etwas anbietest“, schreibt er. So einfach? Kein Haken? Kein Kleingedrucktes?"},
		{"say": "Jetzt weiß ich es. Ich mache einen Markt, auf dem nichts Geld kostet. Jeder bringt etwas mit, jeder nimmt etwas mit. Mir wird ganz schwindelig.",
		"tasks": [["minispiel", "dorffest", 1, "Du hast doch schon Feste geplant. Zeig mir an deinem Dorfplatz, wie man so etwas aufstellt!"], ["bringen", "bretter", 15, "Ich brauche Tische. Aus deinen Brettern werden sie am schönsten."], ["bringen", "holz", 25, "Ich brauche Tische. Dafür reicht einfaches Holz, es soll ja nichts kosten."]],
		"thanks": "Genau so machen wir es. Und an jedem Tisch ein freier Stuhl. Den Trick habe ich von Wellmut."},
		{"say": "Morgen ist der Markt. Was, wenn niemand kommt? Eine leere Kasse kenne ich. Aber ein leerer Platz …",
		"tasks": [["bringen", "marmelade", 4, "Stellst du auch etwas auf einen Tisch? Marmelade vielleicht. Dann ist wenigstens einer nicht leer."], ["bringen", "beeren", 12, "Stellst du auch etwas auf einen Tisch? Beeren vielleicht. Dann ist wenigstens einer nicht leer."], ["bringen", "nahrung", 20, "Stellst du auch etwas auf einen Tisch? Dann ist wenigstens einer nicht leer."]],
		"thanks": "Alle waren da. Alle! Einer hat mir einen Stein geschenkt, einfach so, weil er hübsch war. Hier, mein kleiner Marktpavillon. Er kostet nichts. Er ist geschenkt."}],
	"nebelmoor": [
		{"say": "Du bist geblieben, obwohl es dunkel wird. Die meisten laufen. Sie haben die Lichter gesehen, draußen im Moor. Möchtest du wissen, was sie sind?",
		"tasks": [["bauen", "Leuchtpilze", 1, "Dann lerne zuerst, im Dunkeln zu schauen. Pflanze bei dir Leuchtpilze und sieh ihnen eine Weile zu."], ["bringen", "holz", 15, "Dann bleib noch. Bring Holz mit, wir machen ein kleines Feuer, keines, das blendet."]],
		"thanks": "Du hast hingesehen. Das merkt man. Deine Augen sind ruhiger geworden."},
		{"say": "Die Lichter wandern. Immer dieselbe Strecke, jede Nacht. Als würden sie etwas suchen. Ich glaube, sie haben etwas verloren.",
		"tasks": [["suchen", "Glasperle", 1, "Vielleicht findest du es eher als ich. Etwas Kleines. Es schimmert."]],
		"thanks": "Eine Glasperle. Von einer Laterne. Also waren es einmal Laternen, die Lichter. Das hatte ich gehofft."},
		{"say": "Vor langer Zeit trugen die Moorleute Laternen, um Verirrte heimzubringen. Wer hat sie gebaut? In Steinklamm wurde früher solches Glas geschliffen.",
		"tasks": [["brief", "steinklamm", 1, "Frag Grantel. Er brummt, aber er vergisst nichts. Das Moor auch nicht."]],
		"thanks": "Sein Urgroßvater hat sie geschliffen, eine für jede Familie. Er hat dir das einfach erzählt? Dann mag er dich."},
		{"say": "Sie leuchten noch immer. Nicht, um jemanden zu erschrecken. Sie zeigen den Weg, und niemand geht ihn. Stell dir vor, du hilfst jede Nacht, und alle laufen weg.",
		"tasks": [["bauen", "Laterne", 2, "Antworte ihnen. Stell bei dir zwei Laternen auf. Licht versteht Licht."], ["bringen", "holz", 25, "Antworte ihnen. Bring Holz für ein Feuer am Rand des Moores. Licht versteht Licht."]],
		"thanks": "Gestern standen sie still. Zum ersten Mal. Sie haben zu dir hinübergesehen."},
		{"say": "Heute Nacht gehen wir ihren Weg. Das ganze Dorf. Wellmut kommt, Mirabella auch. Es wird kalt, und sie werden trotzdem kommen.",
		"tasks": [["bringen", "honig", 4, "Bring Honig für den Tee. Mut geht leichter mit etwas Süßem."], ["bringen", "beeren", 12, "Bring Beeren für den Tee. Mut geht leichter mit etwas Süßem."], ["bringen", "nahrung", 20, "Bring etwas Warmes zu essen. Mut geht leichter mit vollem Bauch."]],
		"thanks": "Sie haben uns heimgebracht, bis vor jede Tür. Niemand hat mehr Angst. Nimm diesen Pilz. In seinem Licht wohnt eine kleine Erinnerung. Hör ihr manchmal zu."}],
	"hochalm": [
		{"say": "Komm herauf, komm herauf! Probier meinen Käse. Und? Besser als der von Grantel, stimmt’s? Seit elf Jahren wetten wir darum, wer den besseren macht. Es hat nur noch nie jemand entschieden.",
		"tasks": [["bringen", "milch", 6, "Dieses Jahr gewinne ich! Mir fehlt nur noch etwas Milch. Meine Ziegen streiken."], ["bringen", "nahrung", 15, "Dieses Jahr gewinne ich! Aber erst müssen meine Ziegen besser fressen. Bring ihnen etwas Gutes."]],
		"thanks": "Damit wird es ein Laib wie ein Vollmond. Grantel wird Augen machen. Also, falls er kommt. Er kommt ja nie."},
		{"say": "Früher saßen wir jeden Herbst zusammen, Grantel und ich. Dann sagte er, mein Käse sei „ganz nett“. Ganz nett! Seitdem reden wir nicht.",
		"tasks": [["suchen", "Almglöckchen", 1, "Er hat mir damals ein Glöckchen geschenkt. Ich habe es weggeworfen. Und dann drei Tage gesucht. Findest du es?"]],
		"thanks": "Es klingt noch. Hör nur. Ganz nett, klingt es. Nein. Wunderschön."},
		{"say": "Mal angenommen, nur angenommen, jemand wollte wissen, wie es Grantel geht. Ohne zu fragen. Wie stellt man das an?",
		"tasks": [["brief", "steinklamm", 1, "Ich habe ihm ein Rezept aufgeschrieben. Nur das Rezept! Schau, was er für ein Gesicht macht."]],
		"thanks": "Er hat gelächelt? Er sagt, hat er nicht? Dann hat er gelächelt!"},
		{"say": "Ich will ihn einladen. Aber der Weg herauf ist steil, und sein Knie ist auch elf Jahre älter geworden. Er bräuchte unterwegs einen Platz zum Sitzen.",
		"tasks": [["bauen", "Bank", 1, "Bau bei dir eine Bank zum Ausruhen, du liegst ja auf halbem Weg. Er würde nie zugeben, dass er eine braucht."], ["bringen", "holz", 20, "Bring mir Holz, dann stelle ich selbst eine Bank auf. Er würde nie zugeben, dass er eine braucht."]],
		"thanks": "Er hat darauf gesessen! Eine Stunde! „Nur wegen der Aussicht“, sagt er."},
		{"say": "Er kommt. Heute. Beide Käse liegen auf dem Tisch, und keiner von uns traut sich, zuerst zu probieren.",
		"tasks": [["minispiel", "hueten", 1, "Lenk uns ab: Treib bei dir die Herde zusammen, wir schauen von oben zu und feuern dich an!"], ["bringen", "brot", 8, "Bring Brot. Viel Brot. Dann essen wir beide Käse zugleich, und keiner war der Erste."], ["bringen", "nahrung", 20, "Bring etwas zum Dazuessen. Dann essen wir beide Käse zugleich, und keiner war der Erste."]],
		"thanks": "Weißt du, was er gesagt hat? „Deiner ist besser.“ Und ich: „Nein, deiner.“ Jetzt streiten wir darüber. Herrlich! Hier, eine Glocke von der Alm. Läute, wenn du Streit hast. Sie klingt nach Vertragen."}],
}

## Further lines of the villagers; the first four are in Content.NEIGHBOR_VILLAGES.
const TALK := {
	"schilfhafen": ["Hinter dem Räucherhaus hämmert nachts jemand. Wir sagen alle nichts.", "Der Leuchtturm blinzelt dreimal. Das heißt: Suppe ist fertig.", "Meine Netze flicke ich am liebsten im Regen. Da stört keiner.", "Kennst du den Hecht mit der krummen Flosse? Der kennt dich.", "Ein Boot ohne Namen fährt nur im Kreis, sagt Wellmut.", "Im Schilf wohnt eine Rohrdommel. Man hört sie, aber sie sieht dich zuerst.", "Meine Stiefel sind seit dem Frühling nicht trocken geworden.", "Setz dich auf den Steg und lass die Füße baumeln. Mehr muss man hier nicht können."],
	"steinklamm": ["Grantel hat mich heute gegrüßt. Ich mache mir Sorgen.", "Unsere Suppe ist so dick, da bleibt der Löffel stehen. Aus Respekt.", "Klopf dreimal an den Fels, dann klopft jemand zurück. Meistens das Echo.", "Im Winter ist es im Stollen wärmer als im Bett.", "Ich habe einen Stein gefunden, der aussieht wie mein Onkel.", "Wer hier flüstert, den hört man bis ins Tal.", "Mein Helm hat eine Beule für jede gute Geschichte.", "Moos auf dem Dach hält warm. Moos im Bart auch."],
	"rebenau": ["Mirabella redet mit den Bäumen. Letzte Woche hat einer geantwortet.", "Kirschkerne spucken ist hier Schulfach.", "Der Igel unter dem Pflaumenbaum heißt Herr Direktor.", "Wer im Herbst nicht klebrig ist, war nicht dabei.", "Die krummen Äpfel schmecken am besten. Die haben mehr erlebt.", "Heute Nacht hat es Blüten geregnet. Ich habe das Fenster offen gelassen.", "Unser Saft braucht keinen Zucker, nur gute Laune.", "Wenn die Bienen tanzen, tanzen wir mit. Mit Abstand."],
	"eichenfurt": ["Hier zählt man Schafe zum Einschlafen und danach den Gewinn.", "Talerine hat heute etwas verschenkt! Wir haben es zweimal nachgeprüft.", "Der Wecker auf dem Uhrturm geht vor. Damit alle pünktlich sind.", "Ich sammle Knöpfe. Hast du einen, der keinen Mantel mehr hat?", "Der beste Stand ist der neben dem Kuchen.", "Man sagt, unter dem Markt liegt noch ein Markt.", "Drei Tauben wohnen in der Halle. Sie zahlen Miete in Federn.", "Wenn du etwas suchst, das es nicht gibt: zweite Reihe, links."],
	"nebelmoor": ["Der Nebel ist heute besonders gut gelungen.", "Nebula wusste gestern schon, dass du kommst. Sie hat Tee für zwei gekocht.", "Frösche singen nur, wenn ihnen jemand zuhört.", "Wir gehen langsam. Das Moor mag keine Eile.", "Mein Haus ist im letzten Jahr ein kleines Stück gewandert. Die Aussicht ist jetzt besser.", "Siehst du das Licht dort? Nein? Dann war es für mich.", "Birkenrinde brennt auch nass. Das ist das ganze Geheimnis.", "Manchmal findet man hier Dinge wieder, die man woanders verloren hat."],
	"hochalm": ["Almfried übt vor dem Spiegel, nicht an Grantel zu denken.", "Unsere Wolken sind frisch. Fass ruhig an.", "Das Echo hier oben ist höflich. Es wartet, bis du fertig bist.", "Mein Schaf heißt Dienstag. Frag nicht.", "Bergab geht es schneller, aber man sieht weniger.", "Eine Mütze reicht nicht. Zwei Mützen sind eine Aussicht.", "Wer die Glocke läutet, bekommt Käse. Darum läutet es so oft.", "Nachts hört man die Sterne, wenn die Ziegen schlafen."],
}

## What villagers say to somebody they know. "%s": the good delivered last.
const AGAIN := ["Schön, dass du wieder da bist! Setz dich doch.", "Da bist du ja! Ich habe schon nach dir Ausschau gehalten.", "Dich kenne ich doch! Komm, erzähl, was gibt es Neues in Mooswinkel?"]
const LONG := ["Lange nicht gesehen! Ich dachte schon, du hast den Weg vergessen.", "Na so etwas, dich gibt es noch! Du hast uns gefehlt.", "So viele Tage! In der Zeit ist mir der Bart gewachsen. Fast."]
const GOOD := ["Weißt du noch, eure Lieferung? %s aus Mooswinkel, davon reden sie heute noch.", "Seit ihr uns %s geschickt habt, fragt mich jeder, wann du wiederkommst.", "%s aus Mooswinkel! Ich habe mir etwas davon aufgehoben, für besondere Tage."]
const FRIEND := ["Du gehörst hier inzwischen dazu. Dein Platz auf der Bank bleibt immer frei.", "Neulich hat jemand gefragt, wo du wohnst. „Na, hier“, habe ich gesagt.", "Für dich lege ich immer ein Stück Kuchen zur Seite."]

## Visitors in the own village. %s: good, building or amount of coins.
const VISIT_GIFT := ["Mit leeren Händen kommt man nicht! Hier, %s, frisch von uns.", "Das soll ich euch mitbringen: %s. Mit vielen Grüßen!", "Ich habe %s dabei. Unterwegs wollte ich schon alles selbst behalten."]
const VISIT_BUY := ["Bei uns ist das gerade knapp: Verkaufst du mir %s? Ich zahle gut.", "Meine Leute haben mir eine Liste mitgegeben. Ganz oben steht: %s.", "Riecht das gut hier! Dürfte ich euch %s abkaufen?"]
const VISIT_SEE := ["Das ist also %s! Zu Hause glaubt mir das keiner.", "Wegen %s bin ich hier. Der weite Weg hat sich gelohnt!", "So etwas wie %s bräuchten wir auch. Darf ich noch ein bisschen schauen?"]
const VISIT_BYE := ["Ich schaue mich noch ein wenig um, wenn ich darf.", "Schön habt ihr es hier. Man möchte gleich bleiben.", "Euer Dorfplatz ist wirklich der schönste weit und breit.", "Danke für die Gastfreundschaft! Kommt uns bald besuchen."]
const NEWS := {
	"schilfhafen": ["Wellmut verschwindet jeden Abend hinter dem Räucherhaus. Wir tun so, als ob wir nichts wüssten.", "Neulich hatte Wellmut Farbe an der Nase. Blaue Farbe. Bootsfarbe!", "Wellmut fährt jetzt jeden Morgen hinaus. Und er singt dabei. Leider."],
	"steinklamm": ["Der Stollen schweigt, und Grantel schweigt noch lauter.", "Grantel war gestern im Berg und kam mit staubigen Augen wieder. Vom Staub, sagt er.", "Der Berg singt wieder! Abends stehen wir alle vor der Tür und hören zu."],
	"rebenau": ["Mirabella blättert schon wieder in alten Büchern.", "Mirabella schreibt Briefe in alle Dörfer. Es geht um einen Apfel!", "Bei uns gibt es Zimtäpfel! Mirabella verteilt Zweige an jeden, der vorbeikommt."],
	"eichenfurt": ["Talerine hat mich gefragt, wie es mir geht. Einfach so. Ich wusste gar nicht, was ich sagen soll.", "Talerine plant etwas Großes, und niemand darf nach dem Preis fragen.", "Der Markt ohne Geld war das schönste Fest seit Jahren!"],
	"nebelmoor": ["Nachts sieht man wieder die Lichter. Ich mache lieber die Läden zu.", "Nebula sagt, die Lichter seien traurig. Seitdem winke ich ihnen.", "Wir gehen jetzt nachts spazieren, stell dir vor. Mit den Lichtern voraus."],
	"hochalm": ["Almfried hat den Käse versteckt, falls Grantel kommt. Grantel kommt aber nie.", "Almfried hat ein Glöckchen am Hut und tut, als wäre nichts.", "Almfried und Grantel streiten wieder, aber jetzt lachen sie dabei."],
}

## What the children of the own village say: small, playing, grown.
const KIDS := [
	["Guck mal, ein Käfer! Der heißt jetzt Horst.", "Trag mich! Nein, selber laufen!", "Wo wohnt die Sonne, wenn sie schläft?", "Ich kann schon bis drei zählen: eins, zwei, viele!"],
	["Fang mich doch! Du kriegst mich nie!", "Wenn ich groß bin, werde ich Bäcker. Oder Drache.", "Wir haben eine geheime Höhle. Sie ist unter der Linde. Oh.", "Heute habe ich einen Buchstaben gelernt. Er sieht aus wie eine Schlange."],
	["Ich bin schon so groß wie der Zaun! Darf ich auch arbeiten?", "Zu Hause wird es eng. Baust du bald ein neues Haus?", "Ich übe schon mal: Säge, Hammer, Pause. Pause kann ich am besten.", "Ein eigenes Bett, davon träume ich. Im Moment noch auf dem Teppich."],
]
