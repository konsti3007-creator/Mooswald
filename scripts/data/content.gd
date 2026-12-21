extends RefCounted
## Game content as data: goods, buildings, recipes, quests, specialists,
## natural positions and seasons. Balancing and new content are edited here;
## the simulation reads these tables. Positions use Vector2i, sizes too.

const NAMES := {"holz":"Holz","stein":"Stein","nahrung":"Nahrung","getreide":"Korn","mehl":"Mehl","bretter":"Bretter","brot":"Brot","muenzen":"Münzen","beeren":"Beeren","honig":"Honig","marmelade":"Marmelade","karotten":"Karotten","kartoffeln":"Kartoffeln","kohl":"Kohl","zwiebeln":"Zwiebeln","kuerbis":"Kürbisse","flachs":"Flachs","sonnenblumen":"Sonnenblumen","fisch":"Fisch","raeucherfisch":"Räucherfisch","eier":"Eier","wolle":"Wolle","milch":"Milch","kaese":"Käse","kohle":"Holzkohle","erz":"Erz","lehm":"Lehm","sand":"Sand","barren":"Barren","werkzeug":"Werkzeug","ziegel":"Ziegel","glas":"Glas","stoff":"Stoff","schmuck":"Schmuck","wissen":"Wissen","gold":"Gold","edelstein":"Edelsteine","tomaten":"Tomaten","erdbeeren":"Erdbeeren","kraeuter":"Kräuter","forelle":"Forellen","hecht":"Hechte","aepfel":"Äpfel","kirschen":"Kirschen","pflaumen":"Pflaumen","pilze":"Pilze","saft":"Saft"}

const INITIAL := {"holz":100, "stein":45, "nahrung":12, "getreide":0, "mehl":0, "bretter":0, "brot":0, "muenzen":220, "beeren":0, "honig":0, "marmelade":0, "karotten":0, "kartoffeln":0, "kohl":0, "zwiebeln":0, "kuerbis":0, "flachs":0, "sonnenblumen":0, "fisch":0, "raeucherfisch":0, "eier":0, "wolle":0, "milch":0, "kaese":0, "kohle":0, "erz":0, "lehm":0, "sand":0, "barren":0, "werkzeug":0, "ziegel":0, "glas":0, "stoff":0, "schmuck":0, "wissen":0, "gold":0, "edelstein":0, "tomaten":0, "erdbeeren":0, "kraeuter":0, "forelle":0, "hecht":0, "aepfel":0, "kirschen":0, "pflaumen":0, "pilze":0, "saft":0}

const SPECIAL_HOUSES := ["HausHolz","HausGarten","HausStein","HausBau","HausBaecker","HausImker","HausKraeuter","HausHandel","HausAngler","HausHirte","HausGelehrt","HausKasse","HausSchmied","HausBerg"]

const DECORATIONS := ["Weg","Baum","Blumenbeet","Brunnen","Bank","Laterne","Strauch","Wildbaum","Felsen","Leuchtpilze","Laternenpilz","Kristall","Kristalllaterne","Herzbaum","Karpfenbrunnen","Kristallfelsen","Backhaeuschen","Festbaum","Dorfbrunnen","Markthalle","Handelstor","Uhrturm","Denkmal","Bluetenbogen","Lampionbaum","Erntewagen","Schneelaterne","Festfeuer","Erinnerungshain","AndenkenSchilfhafen","AndenkenSteinklamm","AndenkenRebenau","AndenkenEichenfurt","AndenkenNebelmoor","AndenkenHochalm","Dorflinde","MitteHafen","MitteBerg","MitteObst","MitteMarkt","MitteMoor","MitteAlm"]

const DEFS := {
	# Enchanted decorations with their own pictures ("file" in assets/painted/natur); "glow" lights up at night.
	"Leuchtpilze":{"label":"Leuchtpilze", "category":"Natur", "size":Vector2i.ONE, "cost":{"muenzen":10}, "level":2, "file":"leuchtpilze", "glow":Color(0.45, 0.95, 0.9)},
	"Laternenpilz":{"label":"Laternenpilz", "category":"Natur", "size":Vector2i.ONE, "cost":{"muenzen":14}, "level":3, "file":"laternenpilz", "glow":Color(1.0, 0.75, 0.35)},
	"Kristall":{"label":"Mondkristall", "category":"Natur", "size":Vector2i.ONE, "cost":{"stein":6,"muenzen":25}, "level":5, "file":"kristall", "glow":Color(0.75, 0.55, 1.0)},
	# Phases 5-7: learning, town hall and trade office.
	"Schule":{"label":"Waldschule", "category":"Gemeinde", "size":Vector2i(2,2), "cost":{"bretter":20,"ziegel":10,"muenzen":150}, "level":8, "duration":20.0, "input":{"beeren":2,"holz":1}, "output":{"wissen":2}, "sign":"book", "art":"Gasthaus"},
	"Rathaus":{"label":"Rathaus mit Waldsparkasse", "category":"Gemeinde", "size":Vector2i(2,2), "cost":{"bretter":24,"stein":30,"ziegel":10,"muenzen":200}, "level":8, "unique":true, "sign":"scale", "art":"Gasthaus"},
	"Kontor":{"label":"Handelskontor", "category":"Gemeinde", "size":Vector2i(2,2), "cost":{"bretter":30,"ziegel":16,"muenzen":250}, "level":9, "unique":true, "sign":"cart", "art":"Saegewerk"},
	"Bibliothek":{"label":"Bibliothek", "category":"Gemeinde", "size":Vector2i(2,2), "cost":{"bretter":30,"ziegel":20,"glas":6,"muenzen":300}, "level":12, "duration":24.0, "input":{"flachs":2,"beeren":2}, "output":{"wissen":5}, "sign":"book", "art":"Gasthaus", "unique":true},
	"Universitaet":{"label":"Universität", "category":"Gemeinde", "size":Vector2i(2,2), "cost":{"ziegel":40,"glas":16,"werkzeug":6,"muenzen":600}, "level":15, "duration":30.0, "input":{"stoff":1,"glas":1}, "output":{"wissen":10}, "sign":"book", "art":"Gasthaus", "unique":true},
	"Akademie":{"label":"Akademie der Meister", "category":"Gemeinde", "size":Vector2i(2,2), "cost":{"ziegel":80,"glas":30,"schmuck":4,"muenzen":1500}, "level":22, "duration":30.0, "input":{}, "output":{"wissen":6}, "sign":"book", "art":"Gasthaus", "unique":true},
	# Landmarks: large projects of the town hall ("project" in RESEARCH), see sim/projects.gd.
	"Dorfbrunnen":{"label":"Großer Dorfbrunnen", "category":"Gemeinde", "size":Vector2i(2,2), "cost":{}, "level":8, "unique":true, "project":"grosser_brunnen"},
	"Markthalle":{"label":"Markthalle", "category":"Gemeinde", "size":Vector2i(2,2), "cost":{}, "level":8, "unique":true, "project":"markthalle"},
	"Handelstor":{"label":"Tor der Handelsstraße", "category":"Gemeinde", "size":Vector2i(2,2), "cost":{}, "level":8, "unique":true, "project":"handelsstrasse"},
	"Uhrturm":{"label":"Uhrturm", "category":"Gemeinde", "size":Vector2i(2,2), "cost":{}, "level":8, "unique":true, "project":"uhrturm", "scale":1.35},
	"Denkmal":{"label":"Denkmal der Waldlinge", "category":"Gemeinde", "size":Vector2i(2,2), "cost":{}, "level":8, "unique":true, "project":"denkmal"},
	# The middle of a village ("centre"). Woodlings meet there and rest better near it;
	# the other six belong to the neighbours and cannot be built.
	"Dorflinde":{"label":"Dorflinde", "category":"Gemeinde", "size":Vector2i(2,2), "cost":{}, "level":1, "unique":true, "centre":true, "scale":1.4},
	"MitteHafen":{"label":"Leuchtturm von Schilfhafen", "category":"Nachbarn", "size":Vector2i(2,2), "cost":{}, "level":1, "unique":true, "centre":true, "scale":1.25},
	"MitteBerg":{"light":Color(0.55, 0.6, 1.0), "label":"Singender Fels", "category":"Nachbarn", "size":Vector2i(2,2), "cost":{}, "level":1, "unique":true, "centre":true, "scale":1.25},
	"MitteObst":{"label":"Alter Apfelbaum", "category":"Nachbarn", "size":Vector2i(2,2), "cost":{}, "level":1, "unique":true, "centre":true, "scale":1.5},
	"MitteMarkt":{"label":"Marktpavillon", "category":"Nachbarn", "size":Vector2i(2,2), "cost":{}, "level":1, "unique":true, "centre":true, "scale":1.25},
	"MitteMoor":{"light":Color(0.35, 0.7, 1.0), "label":"Großer Leuchtpilz", "category":"Nachbarn", "size":Vector2i(2,2), "cost":{}, "level":1, "unique":true, "centre":true, "scale":1.25},
	"MitteAlm":{"label":"Almglocke", "category":"Nachbarn", "size":Vector2i(2,2), "cost":{}, "level":1, "unique":true, "centre":true, "scale":1.25},
	"HausAngler":{"label":"Pfahlhaus der Anglerin", "category":"Bewohner", "size":Vector2i(2,2), "cost":{"bretter":16,"stein":10,"muenzen":90}, "level":4, "special":"angel"},
	"HausHirte":{"label":"Hirtenkate", "category":"Bewohner", "size":Vector2i(2,2), "cost":{"bretter":18,"stein":10,"muenzen":110}, "level":6, "special":"hirte"},
	"HausGelehrt":{"label":"Studierstube des Gelehrten", "category":"Bewohner", "size":Vector2i(2,2), "cost":{"bretter":20,"ziegel":12,"muenzen":180}, "level":9, "special":"wissen"},
	"HausKasse":{"label":"Haus der Kämmerin", "category":"Bewohner", "size":Vector2i(2,2), "cost":{"bretter":22,"ziegel":14,"muenzen":220}, "level":9, "special":"kasse"},
	"HausSchmied":{"label":"Haus der Schmiedin", "category":"Bewohner", "size":Vector2i(2,2), "cost":{"bretter":22,"ziegel":16,"muenzen":240}, "level":10, "special":"schmied"},
	# Phase 4: mining, metal, clay, glass, cloth. Diggers work at their own building ("gather").
	"Koehlerei":{"label":"Köhlerei", "category":"Bergbau", "size":Vector2i(2,2), "cost":{"holz":30,"stein":15,"muenzen":60}, "level":6, "duration":18.0, "input":{"holz":4}, "output":{"kohle":3}, "sign":"coal", "art":"Kochhaus"},
	"Lehmgrube":{"label":"Lehmgrube", "category":"Bergbau", "size":Vector2i(2,2), "cost":{"holz":20,"muenzen":50}, "level":6, "gather":"lehm", "sign":"clay", "art":"Steinbruch", "near_water":true},
	"Toepferei":{"label":"Töpferei", "category":"Bergbau", "size":Vector2i(2,2), "cost":{"holz":24,"stein":16,"muenzen":70}, "level":6, "duration":18.0, "input":{"lehm":4,"holz":1}, "output":{"ziegel":3}, "sign":"pot", "art":"Baeckerei"},
	"Bergwerk":{"label":"Bergwerk", "category":"Bergbau", "size":Vector2i(2,2), "cost":{"holz":40,"bretter":12,"stein":20,"muenzen":120}, "level":8, "gather":"erz", "sign":"ore", "art":"Steinbruch"},
	"Schmelze":{"label":"Schmelze", "category":"Bergbau", "size":Vector2i(2,2), "cost":{"stein":30,"ziegel":10,"muenzen":120}, "level":8, "duration":20.0, "input":{"erz":3,"kohle":2}, "output":{"barren":2}, "sign":"ingot", "art":"Baeckerei"},
	"Weberei":{"label":"Weberei", "category":"Handwerk", "size":Vector2i(2,2), "cost":{"bretter":18,"stein":10,"muenzen":90}, "level":8, "duration":22.0, "input":{"wolle":2,"flachs":2}, "output":{"stoff":3}, "sign":"cloth", "art":"Saegewerk"},
	"Schmiede":{"label":"Schmiede", "category":"Bergbau", "size":Vector2i(2,2), "cost":{"bretter":16,"ziegel":12,"muenzen":140}, "level":9, "duration":22.0, "input":{"barren":2,"kohle":1}, "output":{"werkzeug":2}, "sign":"anvil", "art":"Saegewerk"},
	"Sandgrube":{"label":"Sandgrube", "category":"Bergbau", "size":Vector2i(2,2), "cost":{"holz":24,"muenzen":70}, "level":9, "gather":"sand", "sign":"sand", "art":"Steinbruch", "near_water":true},
	"Glashuette":{"label":"Glashütte", "category":"Bergbau", "size":Vector2i(2,2), "cost":{"ziegel":16,"stein":20,"muenzen":160}, "level":10, "duration":24.0, "input":{"sand":3,"kohle":2}, "output":{"glas":2}, "sign":"glass", "art":"Kochhaus"},
	"Goldschmiede":{"label":"Schmuckwerkstatt", "category":"Bergbau", "size":Vector2i(2,2), "cost":{"bretter":20,"ziegel":14,"glas":6,"muenzen":220}, "level":12, "duration":30.0, "input":{"barren":2,"glas":1}, "output":{"schmuck":1}, "sign":"gem", "art":"Imkerei"},
	"Huehnerhof":{"label":"Hühnerhof", "category":"Tiere", "size":Vector2i(3,3), "cost":{"holz":30,"bretter":6,"muenzen":50}, "level":4, "duration":20.0, "input":{"getreide":2}, "output":{"eier":4}, "herd":"huhn", "pen":true},
	"Schafweide":{"label":"Schafweide", "category":"Tiere", "size":Vector2i(3,3), "cost":{"holz":40,"bretter":10,"muenzen":70}, "level":6, "duration":30.0, "input":{"getreide":2}, "output":{"wolle":3}, "herd":"schaf", "pen":true},
	"Ziegenstall":{"label":"Ziegenweide", "category":"Tiere", "size":Vector2i(3,3), "cost":{"holz":35,"stein":10,"bretter":8,"muenzen":70}, "level":7, "duration":24.0, "input":{"getreide":1}, "output":{"milch":3}, "herd":"ziege", "pen":true},
	"Kaeserei":{"label":"Käserei", "category":"Tiere", "size":Vector2i(2,2), "cost":{"bretter":14,"stein":12,"muenzen":80}, "level":8, "duration":20.0, "input":{"milch":3}, "output":{"kaese":2,"nahrung":3}, "sign":"cheese", "art":"Baeckerei"},
	"Lager":{"label":"Vorratsscheune", "category":"Handwerk", "size":Vector2i(2,2), "cost":{"holz":30,"stein":10,"muenzen":40}, "level":2, "storage":150, "sign":"crate", "art":"Saegewerk"},
	"Angler":{"label":"Anglerhütte", "category":"Handwerk", "size":Vector2i(2,2), "cost":{"holz":25,"muenzen":40}, "level":3, "gather":"fisch", "sign":"fish", "art":"Forsthaus", "near_water":true},
	"Raeucherei":{"label":"Räucherkate", "category":"Handwerk", "size":Vector2i(2,2), "cost":{"holz":30,"stein":12,"muenzen":60}, "level":5, "duration":16.0, "input":{"fisch":3,"holz":2}, "output":{"raeucherfisch":3,"nahrung":3}, "sign":"smoke", "art":"Kochhaus"},
	"Haus":{"label":"Wurzelhäuschen", "category":"Wohnen", "size":Vector2i(2,2), "cost":{"holz":12,"stein":4,"muenzen":25}, "level":1},
	"Feld":{"label":"Ackerbeet", "category":"Ernte", "size":Vector2i.ONE, "cost":{"holz":3,"muenzen":5}, "level":1, "duration":24.0, "harvest":{"getreide":6,"nahrung":2,"muenzen":3}},
	"Forsthaus":{"label":"Forsthütte", "category":"Handwerk", "size":Vector2i(2,2), "cost":{"holz":15,"muenzen":25}, "level":1, "gather":"holz"},
	"Steinbruch":{"label":"Kieselsammler", "category":"Handwerk", "size":Vector2i(2,2), "cost":{"holz":12,"muenzen":20}, "level":1, "gather":"stein"},
	"Saegewerk":{"label":"Sägemühle", "category":"Handwerk", "size":Vector2i(2,2), "cost":{"holz":20,"stein":8,"muenzen":35}, "level":2, "duration":14.0, "input":{"holz":6}, "output":{"bretter":4}},
	"Muehle":{"label":"Kornmühle", "category":"Handwerk", "size":Vector2i(2,2), "cost":{"holz":18,"stein":10,"muenzen":35}, "level":2, "duration":12.0, "input":{"getreide":4}, "output":{"mehl":3}},
	"Baeckerei":{"label":"Ofenstube", "category":"Handwerk", "size":Vector2i(2,2), "cost":{"bretter":6,"stein":12,"muenzen":45}, "level":3, "duration":16.0, "input":{"mehl":3}, "output":{"brot":3,"nahrung":3}},
	"Weg":{"label":"Waldweg", "category":"Wege", "size":Vector2i.ONE, "cost":{"muenzen":1}, "level":1},
	"Baum":{"label":"Honigbaum", "category":"Natur", "size":Vector2i.ONE, "cost":{"muenzen":4}, "level":1},
	"Wildbaum":{"label":"Jungbaum für den Forst", "category":"Natur", "size":Vector2i.ONE, "cost":{"muenzen":3}, "level":1, "wild":true},
	"Felsen":{"label":"Findling", "category":"Wildnis", "size":Vector2i.ONE, "cost":{}, "level":99, "wild":true},
	"Blumenbeet":{"label":"Wiesenblumen", "category":"Natur", "size":Vector2i.ONE, "cost":{"muenzen":6}, "level":1},
	"Imkerei":{"label":"Sonnenimkerei", "category":"Handwerk", "size":Vector2i(2,2), "cost":{"bretter":12,"stein":8,"muenzen":55}, "level":4, "duration":20.0, "input":{}, "output":{"honig":3}},
	"Beeren":{"label":"Beerengarten", "category":"Ernte", "size":Vector2i.ONE, "cost":{"holz":6,"muenzen":12}, "level":3, "duration":30.0, "harvest":{"beeren":5,"nahrung":2}},
	# Fruit trees bear again and again without sowing; "tree" names their pictures in assets/painted/baum.
	"Apfelbaum":{"label":"Apfelbaum", "category":"Ernte", "size":Vector2i.ONE, "cost":{"holz":10,"muenzen":40}, "level":4, "duration":900.0, "harvest":{"aepfel":30,"nahrung":20}, "tree":"apfel"},
	"Kirschbaum":{"label":"Kirschbaum", "category":"Ernte", "size":Vector2i.ONE, "cost":{"holz":10,"muenzen":60}, "level":6, "duration":600.0, "harvest":{"kirschen":20,"nahrung":6}, "tree":"kirsche"},
	"Pflaumenbaum":{"label":"Pflaumenbaum", "category":"Ernte", "size":Vector2i.ONE, "cost":{"holz":10,"muenzen":90}, "level":8, "duration":1800.0, "harvest":{"pflaumen":40,"nahrung":20}, "tree":"pflaume"},
	"Kochhaus":{"label":"Marmeladenküche", "category":"Handwerk", "size":Vector2i(2,2), "cost":{"bretter":16,"stein":14,"muenzen":75}, "level":4, "duration":18.0, "input":{"honig":2,"beeren":4}, "output":{"marmelade":3}},
	# "any": takes whichever of these goods the village has most of.
	"Mosterei":{"label":"Mosterei", "category":"Handwerk", "size":Vector2i(2,2), "cost":{"bretter":16,"stein":14,"muenzen":80}, "level":5, "duration":18.0, "input":{"aepfel":4}, "any":["aepfel","kirschen","pflaumen"], "output":{"saft":3,"nahrung":2}},
	"Gasthaus":{"label":"Gasthaus zum Blätterdach", "category":"Wohnen", "size":Vector2i(2,2), "cost":{"bretter":24,"stein":20,"muenzen":110}, "level":5, "duration":24.0, "input":{"brot":2,"marmelade":1}, "output":{"muenzen":30,"nahrung":2}},
	"Bank":{"label":"Waldliege", "category":"Natur", "size":Vector2i.ONE, "cost":{"bretter":2,"muenzen":8}, "level":2},
	"Laterne":{"label":"Glühwürmchenlaterne", "category":"Natur", "size":Vector2i.ONE, "cost":{"holz":4,"muenzen":12}, "level":3},
	"Strauch":{"label":"Farninsel", "category":"Natur", "size":Vector2i.ONE, "cost":{"muenzen":5}, "level":1},
	"Brunnen":{"label":"Quellbrunnen", "category":"Natur", "size":Vector2i.ONE, "cost":{"stein":10,"muenzen":20}, "level":2},
	"HausHolz":{"label":"Hütte der Holzmeisterin", "category":"Bewohner", "size":Vector2i(2,2), "cost":{"holz":30,"stein":6,"muenzen":60}, "level":2, "special":"holz"},
	"HausGarten":{"label":"Gärtnerhäuschen", "category":"Bewohner", "size":Vector2i(2,2), "cost":{"holz":24,"stein":8,"muenzen":60}, "level":2, "special":"garten"},
	"HausStein":{"label":"Kate des Steinkundigen", "category":"Bewohner", "size":Vector2i(2,2), "cost":{"holz":20,"stein":20,"muenzen":70}, "level":3, "special":"stein"},
	"HausBau":{"label":"Werkhaus des Baumeisters", "category":"Bewohner", "size":Vector2i(2,2), "cost":{"bretter":14,"stein":14,"muenzen":90}, "level":3, "special":"bau"},
	"HausBaecker":{"label":"Stübchen des Bäckers", "category":"Bewohner", "size":Vector2i(2,2), "cost":{"bretter":16,"stein":12,"muenzen":90}, "level":4, "special":"brot"},
	"HausImker":{"label":"Wabenhäuschen der Imkerin", "category":"Bewohner", "size":Vector2i(2,2), "cost":{"bretter":18,"stein":10,"muenzen":100}, "level":5, "special":"honig"},
	"HausKraeuter":{"label":"Kräuterhütte", "category":"Bewohner", "size":Vector2i(2,2), "cost":{"bretter":18,"stein":16,"muenzen":110}, "level":5, "special":"kraeuter"},
	"HausHandel":{"label":"Haus des Händlers", "category":"Bewohner", "size":Vector2i(2,2), "cost":{"bretter":24,"stein":18,"muenzen":140}, "level":6, "special":"handel"},
	# From 0.11: donkeys, crystal lantern (uses a gem), miner.
	"Eselstall":{"label":"Eselweide", "category":"Tiere", "size":Vector2i(3,3), "cost":{"holz":40,"bretter":12,"muenzen":90}, "level":9, "herd":"esel", "pen":true},
	"Kristalllaterne":{"label":"Kristalllaterne", "category":"Natur", "size":Vector2i.ONE, "cost":{"glas":2,"edelstein":1,"muenzen":20}, "level":12, "art":"Laterne"},
	# Cannot be bought: a present of a woodling with five hearts (sim/favors.gd).
	# Gifts of the collection book (BOOK_PAGES): one each, never for sale.
	"Karpfenbrunnen":{"label":"Karpfenbrunnen", "category":"Natur", "size":Vector2i.ONE, "cost":{}, "level":1, "file":"gabe_fisch", "tall":70.0, "book":"fische", "unique":true},
	"Kristallfelsen":{"label":"Kristallfelsen", "category":"Natur", "size":Vector2i.ONE, "cost":{}, "level":1, "file":"gabe_kristall", "tall":72.0, "book":"schaetze", "unique":true, "glow":Color(0.7, 0.6, 1.0)},
	"Backhaeuschen":{"label":"Backhäuschen", "category":"Natur", "size":Vector2i.ONE, "cost":{}, "level":1, "file":"gabe_backhaus", "tall":76.0, "book":"rezepte", "unique":true, "glow":Color(1.0, 0.65, 0.3)},
	"Festbaum":{"label":"Festbaum", "category":"Natur", "size":Vector2i.ONE, "cost":{}, "level":1, "file":"gabe_sterne", "tall":120.0, "book":"sterne", "unique":true},
	# Presents of big feasts (FEASTS).
	"Bluetenbogen":{"label":"Blütenbogen", "category":"Natur", "size":Vector2i.ONE, "cost":{}, "level":1, "file":"deko_bluetenbogen", "tall":92.0, "feast":0},
	"Lampionbaum":{"label":"Lampionbaum", "category":"Natur", "size":Vector2i.ONE, "cost":{}, "level":1, "file":"deko_lampionbaum", "tall":112.0, "feast":1, "glow":Color(1.0, 0.6, 0.3)},
	"Erntewagen":{"label":"Erntewagen", "category":"Natur", "size":Vector2i.ONE, "cost":{}, "level":1, "file":"deko_erntewagen", "tall":72.0, "feast":2},
	"Schneelaterne":{"label":"Schneelaterne", "category":"Natur", "size":Vector2i.ONE, "cost":{}, "level":1, "file":"deko_schneelaterne", "tall":58.0, "feast":3, "glow":Color(1.0, 0.8, 0.4)},
	"Festfeuer":{"label":"Festfeuer", "category":"Natur", "size":Vector2i.ONE, "cost":{}, "level":1, "file":"fest_feuer", "tall":56.0, "book":"feste", "unique":true, "glow":Color(1.0, 0.55, 0.2)},
	# Keepsakes of the elders' stories (sim/stories.gd): small versions of their landmarks.
	"AndenkenSchilfhafen":{"label":"Wellmuts kleiner Leuchtturm", "category":"Natur", "size":Vector2i.ONE, "cost":{}, "level":1, "unique":true, "story":"schilfhafen", "own":"MitteHafen", "scale":1.3},
	"AndenkenSteinklamm":{"label":"Grantels Singstein", "category":"Natur", "size":Vector2i.ONE, "cost":{}, "level":1, "unique":true, "story":"steinklamm", "own":"MitteBerg", "scale":1.15},
	"AndenkenRebenau":{"label":"Mirabellas Zimtapfelbaum", "category":"Natur", "size":Vector2i.ONE, "cost":{}, "level":1, "unique":true, "story":"rebenau", "own":"MitteObst", "scale":1.4},
	"AndenkenEichenfurt":{"label":"Talerines Geschenkpavillon", "category":"Natur", "size":Vector2i.ONE, "cost":{}, "level":1, "unique":true, "story":"eichenfurt", "own":"MitteMarkt", "scale":1.2},
	"AndenkenNebelmoor":{"label":"Nebulas Erinnerungspilz", "category":"Natur", "size":Vector2i.ONE, "cost":{}, "level":1, "unique":true, "story":"nebelmoor", "own":"MitteMoor", "scale":1.3},
	"AndenkenHochalm":{"label":"Almfrieds Friedensglocke", "category":"Natur", "size":Vector2i.ONE, "cost":{}, "level":1, "unique":true, "story":"hochalm", "own":"MitteAlm", "scale":1.2},
	"Erinnerungshain":{"label":"Erinnerungshain", "category":"Gemeinde", "size":Vector2i.ONE, "cost":{}, "level":1, "unique":true, "file":"hain", "tall":104.0, "glow":Color(1.0, 0.8, 0.45)},
	"Herzbaum":{"label":"Herzbaum", "category":"Natur", "size":Vector2i.ONE, "cost":{}, "level":1, "file":"herzbaum", "tall":112.0, "gift":true, "glow":Color(1.0, 0.6, 0.65)},
	"HausBerg":{"label":"Stollenhaus des Bergmanns", "category":"Bewohner", "size":Vector2i(2,2), "cost":{"bretter":20,"ziegel":12,"muenzen":150}, "level":10, "special":"berg", "sign":"ore", "art":"HausStein"}
}

const SPECIALISTS := {
	"holz":{"name":"Birka","role":"Holzmeisterin","effect":"Holzfäller tragen 2 Holz mehr pro Gang.","job":"Forsthaus","palette":5,"sign":"axe"},
	"garten":{"name":"Ilvi","role":"Gärtnerin","effect":"Beete, Beerengärten und Obstbäume wachsen 20 % schneller.","job":"","palette":6,"sign":"sprout"},
	"stein":{"name":"Kolbo","role":"Steinkundiger","effect":"Steinsammler tragen 2 Stein mehr; Findlinge wachsen schneller nach.","job":"Steinbruch","palette":7,"sign":"pick"},
	"bau":{"name":"Zimmerling","role":"Baumeister","effect":"Ausbauten kosten 20 % weniger.","job":"Saegewerk","palette":8,"sign":"hammer"},
	"brot":{"name":"Mehlwin","role":"Bäcker","effect":"Jede Ofenstube backt 1 Brot mehr pro Durchgang.","job":"Baeckerei","palette":9,"sign":"bread"},
	"honig":{"name":"Summa","role":"Imkerin","effect":"Jede Imkerei liefert 1 Honig mehr.","job":"Imkerei","palette":10,"sign":"bee"},
	"kraeuter":{"name":"Salbei","role":"Kräuterkundige","effect":"Waldlinge erholen sich doppelt so schnell und brauchen ein Viertel weniger Nahrung.","job":"","palette":11,"sign":"leaf"},
	"angel":{"name":"Welle","role":"Anglerin","effect":"Angler bringen 2 Fisch mehr pro Fang.","job":"Angler","palette":13,"sign":"fish"},
	"hirte":{"name":"Flocke","role":"Hirtin","effect":"Jedes Gehege liefert 1 Erzeugnis mehr.","job":"Schafweide","palette":14,"sign":"cloth"},
	"wissen":{"name":"Federkiel","role":"Gelehrter","effect":"Schulen und Bibliotheken schaffen 1 Wissen mehr pro Durchgang.","job":"Schule","palette":15,"sign":"book"},
	"kasse":{"name":"Silberia","role":"Kämmerin","effect":"Die Gemeindekasse nimmt 50 % mehr Abgaben ein.","job":"","palette":16,"sign":"scale"},
	"schmied":{"name":"Glut","role":"Schmiedin","effect":"Jede Schmiede fertigt 1 Werkzeug mehr.","job":"Schmiede","palette":17,"sign":"anvil"},
	"handel":{"name":"Taler","role":"Händler","effect":"Der Händler zahlt 30 % mehr; Handelsaufträge bringen 20 % mehr Münzen.","job":"","palette":12,"sign":"coin"},
	"berg":{"name":"Stollo","role":"Bergmann","effect":"Bergleute tragen 2 Erz mehr und finden häufiger Gold und Edelsteine.","job":"Bergwerk","palette":18,"sign":"ore"},
}

const CONTRACTS := [
	{"kind":"getreide","amount":6,"coins":18,"xp":12,"title":"Korn für die Waldküche","level":1},
	{"kind":"bretter","amount":6,"coins":38,"xp":18,"title":"Bretter für den Brückenbauer","level":2},
	{"kind":"brot","amount":6,"coins":58,"xp":22,"title":"Ein Korb für unterwegs","level":3},
	{"kind":"honig","amount":4,"coins":44,"xp":22,"title":"Sonnengold im Glas","level":4},
	{"kind":"marmelade","amount":4,"coins":65,"xp":28,"title":"Süßer Gruß aus Mooswinkel","level":4}
]

const QUESTS := [
	{"title":"Neue Nachbarn", "hint":"Baue ein zweites Wurzelhäuschen.", "kind":"Haus", "goal":2, "coins":35,"xp":45},
	{"title":"Vorräte für alle", "hint":"Lege vier Ackerbeete an.", "kind":"Feld", "goal":4, "coins":40,"xp":50},
	{"title":"Kurze Wege", "hint":"Verbinde das Dorf mit 18 Wegfeldern.", "kind":"Weg", "goal":18, "coins":40,"xp":40},
	{"title":"Nachwachsender Wald", "hint":"Errichte eine Forsthütte.", "kind":"Forsthaus", "goal":1, "coins":45,"xp":45},
	{"title":"Das erste Handwerk", "hint":"Baue eine Sägemühle und eine Kornmühle.", "kind":"Muehle", "goal":1, "extra":"Saegewerk", "coins":70,"xp":70},
	{"title":"Frisches Brot", "hint":"Produziere insgesamt sechs Brote.", "product":"brot", "goal":6, "coins":100,"xp":100},
	{"title":"Unser Dorfplatz", "hint":"Baue einen Brunnen und sechs Blumenbeete.", "kind":"Blumenbeet", "goal":6,"extra":"Brunnen", "coins":100,"xp":100},
	{"title":"Süße Waldbeeren", "hint":"Lege zwei Beerengärten an.", "kind":"Beeren","goal":2,"coins":65,"xp":80},
	{"title":"Summendes Handwerk", "hint":"Baue eine Sonnenimkerei.", "kind":"Imkerei","goal":1,"coins":90,"xp":90},
	{"title":"Ein Glas Sommer", "hint":"Koche insgesamt neun Gläser Marmelade.", "product":"marmelade","goal":9,"coins":120,"xp":120},
	{"title":"Ein offenes Haus", "hint":"Baue das Gasthaus zum Blätterdach.", "kind":"Gasthaus","goal":1,"coins":140,"xp":120},
	{"title":"Platz zum Träumen", "hint":"Erschließe die östliche Waldlichtung.", "expansion":1,"goal":1,"coins":120,"xp":120},
	{"title":"Lichter im Wald", "hint":"Stelle sechs Glühwürmchenlaternen auf.", "kind":"Laterne","goal":6,"coins":150,"xp":140},
	{"title":"Weit über die Lichtung", "hint":"Erschließe auch die südliche Wiese.", "expansion":2,"goal":2,"coins":200,"xp":180}
]

const WILD_TREES := [Vector2i(5,5),Vector2i(6,6),Vector2i(7,4),Vector2i(4,7),Vector2i(6,3),Vector2i(3,6),Vector2i(18,5),Vector2i(19,6),Vector2i(20,4),Vector2i(21,6),Vector2i(19,3),Vector2i(17,4),Vector2i(20,17),Vector2i(21,18),Vector2i(19,18),Vector2i(5,17),Vector2i(2,19),Vector2i(1,12),Vector2i(26,20),Vector2i(27,22),Vector2i(33,4),Vector2i(35,6),Vector2i(37,18),Vector2i(12,27),Vector2i(16,28),Vector2i(30,27)]

const WILD_ROCKS := [Vector2i(22,11),Vector2i(23,12),Vector2i(26,17),Vector2i(4,3),Vector2i(2,5),Vector2i(9,21),Vector2i(34,12),Vector2i(36,9),Vector2i(22,26),Vector2i(8,27)]

## Buildings that share a painted picture get their own colour cast (and
## a sign), so they can be told apart at a glance.
const TINTS := {
	"Koehlerei": Color(0.66, 0.64, 0.66), "Lehmgrube": Color(1.0, 0.82, 0.7), "Toepferei": Color(1.0, 0.84, 0.74), "Bergwerk": Color(0.8, 0.86, 1.0),
	"Schmelze": Color(1.0, 0.76, 0.66), "Weberei": Color(0.84, 0.9, 1.0), "Schmiede": Color(0.74, 0.74, 0.82), "Sandgrube": Color(1.0, 0.95, 0.74),
	"Glashuette": Color(0.8, 1.0, 1.0), "Goldschmiede": Color(1.0, 0.94, 0.68), "Schule": Color(0.9, 0.86, 1.0), "Rathaus": Color(1.0, 0.9, 0.78),
	"Kontor": Color(0.96, 0.86, 0.7), "Bibliothek": Color(0.8, 0.9, 1.0), "Universitaet": Color(0.86, 0.8, 0.96), "Akademie": Color(1.0, 0.96, 0.74),
	"Kaeserei": Color(1.0, 0.97, 0.8), "Lager": Color(0.92, 0.86, 0.76), "Angler": Color(0.82, 0.93, 1.0), "Raeucherei": Color(0.78, 0.75, 0.73),
	"HausHolz": Color(0.94, 0.86, 0.76), "HausGarten": Color(0.88, 1.0, 0.86), "HausStein": Color(0.86, 0.88, 0.92), "HausBau": Color(1.0, 0.9, 0.8),
	"HausBaecker": Color(1.0, 0.92, 0.76), "HausImker": Color(1.0, 0.96, 0.7), "HausKraeuter": Color(0.84, 0.96, 0.9), "HausHandel": Color(1.0, 0.9, 0.9),
	"HausAngler": Color(0.8, 0.92, 1.0), "HausHirte": Color(0.96, 0.96, 0.9), "HausGelehrt": Color(0.9, 0.84, 1.0), "HausKasse": Color(1.0, 0.94, 0.72), "HausSchmied": Color(0.78, 0.78, 0.86),
}

## Small pictures that dress a building up according to what lies around
## it (see village.surroundings): two per kind of neighbourhood.
const SURROUND_PROPS := {"water": ["schilf", "steg"], "forest": ["farn", "holzstapel"], "neighbour": ["blumenkuebel"], "rock": ["steine_klein"]}
const FIRST_NAMES := ["Moosbart","Eichela","Farnwin","Lindel","Kieselin","Birkla","Tannjo","Holunda","Wurzelin","Fili","Haselmut","Ilmi","Bucheck","Mirabel","Schlehwin","Ahornia","Rindel","Distelin","Weidrun","Erlo","Brombel","Quendel","Mispel","Ulmo"]
const CHILD_NAMES := ["Pippa","Knirps","Tautropf","Klee","Maja","Nuri","Flitz","Butterblum","Zapfi","Lenni","Wichtelin","Moosi","Krümel","Sanni","Toni","Fienchen","Purzel","Hummel","Lotta","Jori","Mika","Blatti","Nele","Spatz"]
const NATURE_FILES := ["pilze", "fest_maibaum", "fest_feuer", "fest_erntekrone", "fest_lichterbaum", "deko_bluetenbogen", "deko_lampionbaum", "deko_erntewagen", "deko_schneelaterne", "hain", "fest_tafel", "herzbaum", "gabe_fisch", "gabe_kristall", "gabe_backhaus", "gabe_sterne", "leuchtpilze", "laternenpilz", "kristall", "schilf", "steg", "farn", "wurzeln", "trittsteine", "blumenkuebel", "zaun",
	"felsen", "felsnase", "steine_klein", "holzstapel", "hackklotz", "baumstumpf"]  # "wurzeln" is drawn but not used: it reads as a dead tree
const TREE_SORTS := ["baum", "birke", "tanne", "apfel"]  # grow wild
const ORCHARD_SORTS := ["kirsche", "pflaume"]  # only planted
## A wild apple tree can be picked once a year, in summer or autumn.
const WILD_APPLES := {"aepfel": 4, "nahrung": 2}
const TREE_SEASONS := ["fruehling", "sommer", "herbst", "winter"]

## Land the village can buy, in this order.
const AREAS := [
	{"name": "Die östliche Waldlichtung", "level": 4, "cost": {"bretter":30,"stein":30,"muenzen":120}},
	{"name": "Die südliche Wiese", "level": 6, "cost": {"bretter":60,"stein":60,"muenzen":250}},
	{"name": "Das Hügelland im Osten", "level": 10, "cost": {"bretter":80,"ziegel":40,"muenzen":600}},
	{"name": "Die Moorwiesen im Süden", "level": 14, "cost": {"bretter":120,"ziegel":60,"glas":20,"muenzen":1200}},
]

## Display groups for the stock overview.
const RESOURCE_GROUPS := [
	["Rohstoffe", ["holz", "stein"]],
	["Ernte", ["getreide", "beeren", "honig", "karotten", "kartoffeln", "kohl", "zwiebeln", "kuerbis", "flachs", "sonnenblumen", "tomaten", "erdbeeren", "kraeuter", "aepfel", "kirschen", "pflaumen", "pilze"]],
	["Fang", ["fisch", "forelle", "hecht", "raeucherfisch"]],
	["Tiere", ["eier", "wolle", "milch", "kaese"]],
	["Waren", ["bretter", "mehl", "brot", "marmelade", "saft", "stoff"]],
	["Bergbau", ["kohle", "erz", "lehm", "sand", "gold", "edelstein"]],
	["Werkstoffe", ["barren", "werkzeug", "ziegel", "glas", "schmuck"]],
	["Vorrat", ["nahrung", "muenzen", "wissen"]],
]

## Seasons: name, growth factor for beds/bushes, tree regrowth factor.
const SEASONS := [
	{"name": "Frühling", "growth": 1.15, "trees": 1.3, "fish": 1.0},
	{"name": "Sommer", "growth": 1.0, "trees": 1.0, "fish": 1.25},
	{"name": "Herbst", "growth": 0.85, "trees": 0.8, "fish": 1.0},
	{"name": "Winter", "growth": 0.35, "trees": 0.3, "fish": 0.55},
]

## Endless village wishes after the introduction quests: templates the
## generator fills in from what the village can actually make.
## Requests of single woodlings (sim/favors.gd). Goods: basic amount and words.
const FAVOR_GOODS := {
	"holz": [12, "Mein Ofen ist fast kalt. Hast du %d Holz für mich übrig?"],
	"stein": [8, "Ich lege einen Steinkreis vor der Tür an. Mir fehlen noch %d Steine."],
	"getreide": [8, "Die Spatzen haben mein Korn gefunden. Kannst du mir mit %d Korn aushelfen?"],
	"mehl": [5, "Ich möchte Pfannkuchen für alle backen. Dafür brauche ich %d Säckchen Mehl."],
	"brot": [4, "Besuch hat sich angekündigt! %d Brote würden mich retten."],
	"bretter": [6, "Mein Regal wackelt bedenklich. Mit %d Brettern wäre es schnell geflickt."],
	"beeren": [8, "Heute wäre genau der richtige Tag für Beerengrütze. %d Beeren fehlen mir noch."],
	"honig": [3, "Mein Hals kratzt. %d Gläser Honig würden wahre Wunder wirken."],
	"marmelade": [3, "Frühstück ohne Marmelade ist nur ein halbes. Hast du %d Gläser für mich?"],
	"karotten": [8, "Den Hasen am Waldrand habe ich %d Karotten versprochen."],
	"kohl": [5, "Für meinen großen Suppentopf suche ich %d Kohlköpfe."],
	"kartoffeln": [10, "Am Feuer schmecken Kartoffeln am besten. Bringst du mir %d Stück?"],
	"zwiebeln": [6, "Ohne Zwiebeln keine Suppe! %d Stück würden reichen."],
	"kuerbis": [3, "Ich schnitze so gern Gesichter. %d Kürbisse wären wunderbar."],
	"flachs": [6, "Ich lerne gerade spinnen. Zum Üben brauche ich %d Bündel Flachs."],
	"sonnenblumen": [5, "%d Sonnenblumen würden meine Stube hell machen."],
	"tomaten": [6, "Ich probiere ein neues Rezept aus. Dafür brauche ich %d Tomaten."],
	"erdbeeren": [8, "Ich träume schon die ganze Woche von Erdbeeren. %d Stück, bitte!"],
	"kraeuter": [5, "Für einen Kräutertee fehlen mir %d Bund Kräuter."],
	"aepfel": [6, "Für meinen Apfelkuchen fehlen mir %d Äpfel."],
	"kirschen": [8, "Wer spuckt am weitesten? Für das Wettspucken brauchen wir %d Kirschen."],
	"pflaumen": [6, "Für Omas Kuchen fehlen mir %d Pflaumen."],
	"pilze": [4, "Es riecht nach Pilzen im Wald! %d Stück für meine Pfanne, das wäre ein Fest."],
	"saft": [3, "Nach der Arbeit wäre Saft genau das Richtige. Hast du %d Krüge?"],
	"fisch": [4, "Heute Abend gibt es Fischsuppe, wenn du mir %d Fische gibst."],
	"raeucherfisch": [3, "Räucherfisch hält sich lange. %d Stück für meine Wanderung, ja?"],
	"forelle": [2, "Am Feiertag gibt es bei uns Forelle. %d Stück bräuchte ich."],
	"hecht": [1, "Niemand glaubt mir, dass es hier Hechte gibt. Kannst du mir %d zeigen?"],
	"eier": [5, "Für meinen Kuchen fehlen mir %d Eier."],
	"wolle": [4, "Der Winter kommt bestimmt. Aus %d Knäueln Wolle stricke ich einen Schal."],
	"milch": [4, "Für den Pudding fehlen mir %d Kannen Milch."],
	"kaese": [2, "Ich könnte den ganzen Tag Käse essen. Hast du %d Laibe für mich?"],
	"kohle": [5, "Zum Zeichnen brauche ich %d Stück Holzkohle."],
	"ziegel": [5, "Mein Dach ist undicht. %d Ziegel, und ich schlafe wieder trocken."],
	"glas": [2, "Mein Fenster hat einen Sprung. %d Scheiben Glas würden helfen."],
	"stoff": [2, "Ich nähe neue Vorhänge. Dafür brauche ich %d Ballen Stoff."],
	"werkzeug": [2, "Mein altes Werkzeug ist stumpf. %d neue Stücke wären ein Traum."],
}
const FAVOR_LOST := {
	"Laterne": "Gestern Abend habe ich meine kleine Laterne im Gras verloren. Hilfst du mir suchen?",
	"Flöte": "Meine Flöte ist weg! Ohne sie bleibt es heute Abend still.",
	"Schlüssel": "Ich komme nicht mehr an meine Truhe: Der Schlüssel ist mir aus der Tasche gefallen.",
	"Glücksstein": "Mein Glücksstein ist verschwunden. Er glitzert ein bisschen, wenn man genau hinsieht.",
	"Korb": "Ich habe meinen Korb beim Spazieren irgendwo stehen lassen.",
	"Mütze": "Der Wind hat meine Lieblingsmütze davongetragen. Weit kann sie nicht sein.",
}
const FAVOR_DECO := {
	"Bank": "Eine Waldliege vor meinem Haus wäre schön. Dann könnte ich abends in die Sterne schauen.",
	"Blumenbeet": "Vor meinem Haus ist es so kahl. Ein paar Wiesenblumen würden mich jeden Morgen freuen.",
	"Strauch": "Ich mag das Rascheln von Farn. Ob neben meinem Haus noch Platz dafür ist?",
	"Laterne": "Nachts finde ich meine Tür kaum. Eine Glühwürmchenlaterne würde mir den Weg zeigen.",
	"Baum": "Ein Honigbaum neben dem Haus, und im Sommer hätte ich immer Schatten.",
	"Brunnen": "Das Wasserholen ist so weit. Ein Quellbrunnen in der Nähe wäre herrlich.",
	"Leuchtpilze": "Hast du schon einmal Leuchtpilze in der Nacht gesehen? Die hätte ich gern vor der Tür.",
	"Laternenpilz": "Im alten Wald stand ein Laternenpilz vor unserer Tür. So einen hätte ich gern wieder.",
	"Kristall": "Ein Mondkristall beim Haus soll schöne Träume bringen. Probieren wir es aus?",
}
const FAVOR_HARVEST := "Ich sehe so gern zu, wenn geerntet wird. Säst und erntest du einmal %s für mich?"
const FAVOR_GAMES := {
	"angeln": "Angeln beruhigt. Fängst du drei Fische, während ich zuschaue?",
	"forelle": "Zeig mir doch, wie man eine Bachforelle fängt! Tagsüber sollen sie am besten beißen.",
	"hecht": "Zeig mir, wie man einen Hecht fängt! Ich traue mich nicht allein.",
	"schuerfen": "Im Berg soll es glitzern. Schürfst du einmal so gut, dass es zwei Sterne gibt?",
	"backen": "Aus der Ofenstube duftet es so! Backst du eine Runde und holst zwei Sterne?",
	"schmieden": "Ich höre den Hammer so gern. Schmiedest du etwas, das zwei Sterne verdient?",
	"hueten": "Die Tiere sind wieder ausgebüxt. Treibst du sie zusammen? Zwei Sterne schaffst du bestimmt.",
	"dorffest": "Es wird Zeit für ein Fest! Planst du den Platz so, dass es zwei Sterne gibt?",
}

const WISH_TEXTS := {
	"getreide": "Korn für das Erntefest", "beeren": "Beeren für die Kinderstube",
	"bretter": "Bretter für einen neuen Steg", "mehl": "Mehl für die Wintervorräte",
	"brot": "Brot für die Wanderer", "honig": "Honig gegen den Husten",
	"marmelade": "Marmelade für den Jahrmarkt", "holz": "Holz für das Feuer am Dorfplatz",
	"stein": "Steine für eine Trockenmauer", "nahrung": "Vorräte für lange Abende",
	"karotten": "Karotten für die Hasenfreunde", "kartoffeln": "Kartoffeln für das Feuerfest", "kohl": "Kohl für die Wintersuppe",
	"zwiebeln": "Zwiebeln für die Waldküche", "kuerbis": "Kürbisse für die Herbstlaternen", "flachs": "Flachs für neue Leinen",
	"sonnenblumen": "Sonnenblumen für den Dorfplatz", "fisch": "Frischer Fisch für das Gasthaus", "raeucherfisch": "Räucherfisch für die Reise",
	"eier": "Eier für den Frühlingskuchen", "wolle": "Wolle für warme Mützen", "milch": "Milch für die Kleinsten", "kaese": "Käse für das Picknick",
	"kohle": "Holzkohle für die Schmiedefeuer", "erz": "Erz für den Glockengießer", "lehm": "Lehm für den Ofenbau", "sand": "Sand für die Wege im Park",
	"barren": "Barren für neue Beschläge", "werkzeug": "Werkzeug für die Nachbarn", "ziegel": "Ziegel für den Glockenturm", "glas": "Glas für die Laternen",
	"stoff": "Stoff für Festtagskleider", "schmuck": "Schmuck für das Brautpaar",
	"tomaten": "Tomaten für die Sommerküche", "erdbeeren": "Erdbeeren für den Kuchen", "kraeuter": "Kräuter für den Heiltee", "aepfel": "Äpfel für den Bratapfelabend", "kirschen": "Kirschen für den Sonntagskuchen", "pflaumen": "Pflaumen für das Mus", "saft": "Saft für die durstigen Wanderer", "forelle": "Forellen für das Festmahl",
}
## Crops for the field beds: grow time (s), harvest, seed cost, unlock
## level, harvest animation ("reap" = sickle, "dig" = kneel and pull).
const CROPS := {
	"korn": {"label": "Korn", "duration": 24.0, "harvest": {"getreide": 6, "nahrung": 2, "muenzen": 3}, "seed": 0, "level": 1, "anim": "reap", "color": Color("e7c169")},
	"karotten": {"label": "Karotten", "duration": 120.0, "harvest": {"karotten": 12, "nahrung": 8}, "seed": 2, "level": 2, "anim": "dig", "color": Color("e98a2e")},
	"kohl": {"label": "Kohl", "duration": 180.0, "harvest": {"kohl": 12, "nahrung": 12}, "seed": 3, "level": 3, "anim": "reap", "color": Color("8fb38a")},
	"kartoffeln": {"label": "Kartoffeln", "duration": 300.0, "harvest": {"kartoffeln": 24, "nahrung": 18}, "seed": 3, "level": 3, "anim": "dig", "color": Color("c9a46a")},
	"zwiebeln": {"label": "Zwiebeln", "duration": 120.0, "harvest": {"zwiebeln": 12, "nahrung": 6}, "seed": 2, "level": 4, "anim": "dig", "color": Color("d9a35a")},
	"kuerbis": {"label": "Kürbisse", "duration": 3600.0, "harvest": {"kuerbis": 36, "nahrung": 60, "muenzen": 140}, "seed": 5, "level": 5, "anim": "dig", "color": Color("e5782a")},
	"flachs": {"label": "Flachs", "duration": 300.0, "harvest": {"flachs": 22}, "seed": 3, "level": 6, "anim": "reap", "color": Color("7f9fd8")},
	"sonnenblumen": {"label": "Sonnenblumen", "duration": 1800.0, "harvest": {"sonnenblumen": 32, "muenzen": 70}, "seed": 4, "level": 6, "anim": "reap", "color": Color("f2c330")},
	"tomaten": {"label": "Tomaten", "duration": 600.0, "harvest": {"tomaten": 28, "nahrung": 20, "muenzen": 10}, "seed": 3, "level": 7, "anim": "reap", "color": Color("d8473a")},
	"erdbeeren": {"label": "Erdbeeren", "duration": 240.0, "harvest": {"erdbeeren": 20, "nahrung": 8, "muenzen": 10}, "seed": 3, "level": 8, "anim": "dig", "color": Color("e0405a")},
	"kraeuter": {"label": "Kräuter", "duration": 180.0, "harvest": {"kraeuter": 12, "nahrung": 3}, "seed": 2, "level": 9, "anim": "reap", "color": Color("6fae6a")},
}

## Lit windows, lanterns and ovens per painted picture (position inside
## the picture, 0..1). Found by colour analysis of the atlas and checked by
## eye (build/qa/windows_detect.png); roofs, flowers and hives removed.
const WINDOW_LIGHTS := {
	"Haus": [Vector2(0.319, 0.655), Vector2(0.447, 0.415), Vector2(0.455, 0.687), Vector2(0.783, 0.671)],
	"Forsthaus": [Vector2(0.335, 0.671)],
	"Saegewerk": [Vector2(0.378, 0.676)],
	"Muehle": [Vector2(0.527, 0.479), Vector2(0.559, 0.639), Vector2(0.655, 0.767)],
	"Baeckerei": [Vector2(0.37, 0.62), Vector2(0.70, 0.60)],
	"Steinbruch": [Vector2(0.517, 0.548)],
	"Kochhaus": [Vector2(0.351, 0.511), Vector2(0.655, 0.623)],
	"Gasthaus": [Vector2(0.407, 0.591), Vector2(0.644, 0.314), Vector2(0.612, 0.58), Vector2(0.415, 0.319), Vector2(0.527, 0.591)],
	"Laterne": [Vector2(0.477, 0.46)],
	"Kristalllaterne": [Vector2(0.503, 0.445)],
	# Own painted houses of the specialists (special-houses.png).
	"HausHolz": [Vector2(0.457, 0.639), Vector2(0.684, 0.630)],
	"HausGarten": [Vector2(0.347, 0.479), Vector2(0.543, 0.696), Vector2(0.627, 0.479), Vector2(0.342, 0.664)],
	"HausStein": [Vector2(0.386, 0.483), Vector2(0.652, 0.600)],
	"HausBau": [Vector2(0.381, 0.641), Vector2(0.576, 0.664)],
	"HausBaecker": [Vector2(0.35, 0.46), Vector2(0.58, 0.64), Vector2(0.72, 0.69)],
	"HausImker": [Vector2(0.32, 0.43), Vector2(0.68, 0.56), Vector2(0.31, 0.69)],
	"HausKraeuter": [Vector2(0.703, 0.381), Vector2(0.684, 0.599), Vector2(0.464, 0.649)],
	"HausHandel": [Vector2(0.588, 0.666), Vector2(0.726, 0.583)],
}

## Goods that count as food for winter demand in the neighbour villages.
const FOODS := ["brot", "fisch", "raeucherfisch", "kaese", "eier", "milch", "marmelade", "honig", "getreide", "mehl", "karotten", "kartoffeln", "kohl", "zwiebeln", "kuerbis", "beeren", "aepfel", "kirschen", "pflaumen", "saft", "pilze"]

## Research: cost in knowledge, the building that must stand in the
## village, an optional earlier research. "repeat" = endless master levels.
## "coins" and "goods" are paid on top; coins rise with each repeated level.
const RESEARCH := {
	"bewaesserung": {"label": "Bewässerung", "branch": "Landwirtschaft", "cost": 20, "coins": 150, "needs": "Schule", "text": "Beete, Beerengärten und Obstbäume wachsen 15 % schneller."},
	"fruchtwechsel": {"label": "Fruchtwechsel", "branch": "Landwirtschaft", "cost": 60, "coins": 800, "needs": "Bibliothek", "after": "bewaesserung", "text": "Jedes Beet bringt 1 Stück mehr je Ausbaustufe."},
	"saegen": {"label": "Bügelsägen", "branch": "Forst und Bergbau", "cost": 20, "coins": 150, "needs": "Schule", "text": "Holzfäller tragen 2 Holz mehr."},
	"stollen": {"label": "Tiefe Stollen", "branch": "Forst und Bergbau", "cost": 60, "coins": 800, "needs": "Bibliothek", "after": "saegen", "text": "Bergwerk und Gruben liefern 2 Stück mehr je Gang."},
	"werkbank": {"label": "Bessere Werkbänke", "branch": "Handwerk", "cost": 30, "coins": 300, "needs": "Schule", "text": "Alle Werkstätten arbeiten 10 % schneller."},
	"meisterbrief": {"label": "Meisterbrief", "branch": "Handwerk", "cost": 150, "coins": 3000, "needs": "Universitaet", "after": "werkbank", "text": "Alle Werkstätten arbeiten weitere 15 % schneller."},
	"zucht": {"label": "Tierzucht", "branch": "Tiere", "cost": 60, "coins": 800, "needs": "Bibliothek", "text": "Jedes Gehege liefert 1 Erzeugnis mehr."},
	"karren": {"label": "Handkarren", "branch": "Logistik", "cost": 30, "coins": 250, "needs": "Schule", "text": "Waldlinge gehen 15 % schneller."},
	"regale": {"label": "Hohe Regale", "branch": "Logistik", "cost": 50, "coins": 1000, "needs": "Bibliothek", "after": "karren", "text": "+60 Lagerplatz je Ware."},
	"feste": {"label": "Dorffeste", "branch": "Kultur", "cost": 25, "coins": 200, "needs": "Schule", "text": "Zufriedene Waldlinge brauchen 10 % weniger Nahrung."},
	"buchhaltung": {"label": "Doppelte Buchführung", "branch": "Finanzen", "cost": 60, "coins": 600, "needs": "Bibliothek", "text": "Neue Kredite kosten ein Viertel weniger Zinsen."},
	"kreditrahmen": {"label": "Gemeindeanleihen", "branch": "Finanzen", "cost": 120, "coins": 2000, "needs": "Universitaet", "after": "buchhaltung", "text": "Der Kreditrahmen wächst um die Hälfte."},
	"kartographie": {"label": "Kartographie", "branch": "Handel", "cost": 120, "coins": 2500, "needs": "Universitaet", "text": "Karawanen sind ein Viertel schneller zurück."},
	"meister_handwerk": {"label": "Meisterschaft im Handwerk", "branch": "Meisterforschung", "cost": 100, "coins": 1000, "needs": "Akademie", "repeat": true, "text": "Je Stufe arbeiten Werkstätten 2 % schneller."},
	"meister_ernte": {"label": "Meisterschaft im Gartenbau", "branch": "Meisterforschung", "cost": 100, "coins": 1000, "needs": "Akademie", "repeat": true, "text": "Je Stufe wachsen Beete 2 % schneller."},
	"haltbarkeit": {"label": "Trockene Scheunen", "branch": "Landwirtschaft", "cost": 80, "coins": 1200, "needs": "Bibliothek", "after": "fruchtwechsel", "text": "Reife Beete behalten dreimal so lange den vollen Ertrag."},
	"edelzucht": {"label": "Edle Zuchttiere", "branch": "Tiere", "cost": 180, "coins": 3500, "needs": "Universitaet", "after": "zucht", "text": "Jedes Gehege liefert noch 1 Erzeugnis mehr."},
	"pflaster": {"label": "Gute Schuhe", "branch": "Logistik", "cost": 160, "coins": 3500, "needs": "Universitaet", "after": "regale", "text": "Waldlinge gehen weitere 10 % schneller."},
	"ordnung": {"label": "Gemeindeordnung", "branch": "Finanzen", "cost": 90, "coins": 1500, "needs": "Bibliothek", "after": "buchhaltung", "text": "Die Abgaben ans Rathaus steigen um ein Viertel."},
	"marktrecht": {"label": "Marktrecht", "branch": "Handel", "cost": 200, "coins": 5000, "needs": "Universitaet", "after": "kartographie", "text": "Nachbardörfer zahlen 10 % mehr."},
	"meister_lager": {"label": "Meisterschaft im Lagerbau", "branch": "Meisterforschung", "cost": 100, "coins": 1000, "needs": "Akademie", "repeat": true, "text": "Je Stufe +20 Lagerplatz je Ware."},
	"meister_handel": {"label": "Meisterschaft im Handel", "branch": "Meisterforschung", "cost": 100, "coins": 1000, "needs": "Akademie", "repeat": true, "text": "Je Stufe zahlen Nachbardörfer 1 % mehr."},
	# Large village projects of the town hall: coins and many goods instead of knowledge.
	"grosser_brunnen": {"label": "Großer Dorfbrunnen", "branch": "Großprojekte", "cost": 0, "coins": 2500, "goods": {"stein": 100, "ziegel": 60}, "xp": 300, "needs": "Rathaus", "text": "Beete, Beerengärten und Obstbäume wachsen 10 % schneller."},
	"markthalle": {"label": "Markthalle", "branch": "Großprojekte", "cost": 0, "coins": 6000, "goods": {"bretter": 150, "ziegel": 100, "glas": 40}, "xp": 600, "needs": "Rathaus", "after": "grosser_brunnen", "text": "+80 Lagerplatz je Ware."},
	"handelsstrasse": {"label": "Steinerne Handelsstraße", "branch": "Großprojekte", "cost": 0, "coins": 10000, "goods": {"stein": 200, "ziegel": 150, "werkzeug": 40}, "xp": 1000, "needs": "Rathaus", "after": "markthalle", "text": "Nachbardörfer zahlen 10 % mehr."},
	"uhrturm": {"label": "Uhrturm", "branch": "Großprojekte", "cost": 0, "coins": 15000, "goods": {"ziegel": 200, "barren": 80, "glas": 60}, "xp": 1500, "needs": "Rathaus", "after": "handelsstrasse", "text": "Alle Werkstätten arbeiten 10 % schneller."},
	"denkmal": {"label": "Denkmal der Waldlinge", "branch": "Großprojekte", "cost": 0, "coins": 10000, "goods": {"stein": 200, "schmuck": 20}, "xp": 1000, "needs": "Rathaus", "after": "uhrturm", "repeat": true, "text": "Je Stufe arbeiten Werkstätten und wachsen Beete 1 % schneller."},
}

## Loans of the Waldsparkasse: interest per village day on the rest.
const LOANS := [
	{"label": "Kleiner Kredit", "amount": 200, "rate": 0.03, "days": 8},
	{"label": "Mittlerer Kredit", "amount": 500, "rate": 0.04, "days": 10},
	{"label": "Großer Kredit", "amount": 1200, "rate": 0.05, "days": 12},
]

## Growing wishes of a growing village: from a certain size the woodlings
## like to have these goods every village day (amount: one per twelve
## woodlings). Fulfilled wishes raise taxes and give experience; nothing
## bad happens without them.
const NEEDS := [
	{"pop": 16, "good": "stoff", "label": "Kleidung"},
	{"pop": 24, "good": "marmelade", "label": "Süßes"},
	{"pop": 32, "good": "glas", "label": "Fensterglas"},
	{"pop": 40, "good": "schmuck", "label": "Festschmuck"},
]

## Invented neighbour villages: what they pay well for (factor on the
## base price, everything else 0.7), what they sell, travel time there
## and back in seconds.
const NEIGHBORS := [
	{"key": "schilfhafen", "name": "Schilfhafen", "kind": "Fischerdorf am See", "wants": {"brot": 1.5, "bretter": 1.4, "werkzeug": 1.3, "stoff": 1.3, "marmelade": 1.2}, "offers": "fisch", "time": 120.0, "winter_food": true},
	{"key": "steinklamm", "name": "Steinklamm", "kind": "Bergdorf", "wants": {"brot": 1.4, "kaese": 1.5, "raeucherfisch": 1.4, "stoff": 1.2, "honig": 1.2, "saft": 1.4}, "offers": "erz", "time": 200.0, "winter_food": true},
	{"key": "rebenau", "name": "Rebenau", "kind": "Obstdorf in der Sonne", "wants": {"glas": 1.5, "ziegel": 1.3, "werkzeug": 1.4, "kaese": 1.2}, "offers": "beeren", "time": 160.0},
	{"key": "eichenfurt", "name": "Markt Eichenfurt", "kind": "Marktstadt", "wants": {"schmuck": 1.4, "stoff": 1.3, "glas": 1.2, "werkzeug": 1.2, "marmelade": 1.3, "brot": 1.1, "kaese": 1.2, "raeucherfisch": 1.2, "barren": 1.1, "honig": 1.1, "gold": 1.3, "edelstein": 1.4}, "offers": "ziegel", "time": 260.0},
	{"key": "nebelmoor", "name": "Nebelmoor", "kind": "Dorf im Moor", "wants": {"holz": 1.5, "bretter": 1.5, "kohle": 1.4, "mehl": 1.3, "eier": 1.3}, "offers": "lehm", "time": 140.0, "winter_food": true},
	{"key": "hochalm", "name": "Hochalm", "kind": "Almdorf", "wants": {"getreide": 1.4, "mehl": 1.4, "kohle": 1.3, "barren": 1.3, "kuerbis": 1.3, "saft": 1.5}, "offers": "wolle", "time": 220.0},
]

## What the visitor sees in a neighbour village (sim/neighbors.gd): where its
## middle lies, which land it owns, the water (0 the lake, -1 none), the place on
## the painted map (share of its size), the house of the elder and what stands
## there. The first BASE entries always stand, two more come with every level
## of friendship.
const NEIGHBOR_VILLAGES := {
	"schilfhafen": {"centre": "MitteHafen", "at": Vector2i(20, 13), "land": 2, "water": 0, "map": Vector2(0.24, 0.28), "elder": "HausAngler", "elder_name": "Wellmut", "crop": "kohl",
		"houses": ["HausAngler", "Angler", "Haus", "Raeucherei", "Haus", "Angler", "Haus", "Lager", "Gasthaus", "Haus", "Weberei", "Angler", "Haus", "Huehnerhof", "Brunnen", "Haus", "Handelstor", "Haus"],
		"talk": ["Heute beißen sie gut, hörst du das Plätschern?", "Bei uns riecht es immer ein bisschen nach Rauch und Schilf.", "Brot aus Mooswinkel! Das gibt es hier nur an Festtagen.", "Wer am Wasser wohnt, braucht keine Uhr. Der Nebel sagt, wie spät es ist."]},
	"steinklamm": {"centre": "MitteBerg", "at": Vector2i(45, 19), "land": 3, "water": -1, "map": Vector2(0.64, 0.25), "elder": "HausBerg", "elder_name": "Grantel", "crop": "kartoffeln",
		"houses": ["HausBerg", "Bergwerk", "Haus", "Schmelze", "Haus", "Steinbruch", "Haus", "Schmiede", "Lager", "Haus", "Bergwerk", "Gasthaus", "Haus", "Koehlerei", "Kristall", "Haus", "Uhrturm", "Haus"],
		"talk": ["Horch! Der Berg singt, wenn man still ist.", "Ein Stück Käse im Stollen ist mehr wert als Gold.", "Pass auf deine Füße auf, hier ist alles Stein.", "Mein Großvater hat den ersten Stollen gegraben. Mit einem Löffel, sagt er."]},
	"rebenau": {"centre": "MitteObst", "at": Vector2i(15, 17), "land": 2, "water": -1, "map": Vector2(0.36, 0.76), "elder": "HausGarten", "elder_name": "Mirabella", "crop": "sonnenblumen",
		"houses": ["HausGarten", "Kirschbaum", "Haus", "Mosterei", "Apfelbaum", "Haus", "Pflaumenbaum", "Kochhaus", "Haus", "Imkerei", "Kirschbaum", "Haus", "Apfelbaum", "Gasthaus", "Haus", "Pflaumenbaum", "Dorfbrunnen", "Haus"],
		"talk": ["Nimm dir ruhig eine Kirsche, wir zählen nicht nach.", "Unter dem Apfelbaum schläft es sich am besten.", "Die Bienen kennen hier jeden beim Namen.", "Glas aus Mooswinkel ist so klar wie unser Saft."]},
	"eichenfurt": {"centre": "MitteMarkt", "at": Vector2i(17, 15), "land": 2, "water": 0, "map": Vector2(0.80, 0.80), "elder": "HausHandel", "elder_name": "Talerine", "crop": "korn",
		"houses": ["HausHandel", "Kontor", "Haus", "Markthalle", "Haus", "Rathaus", "Haus", "Goldschmiede", "Haus", "Gasthaus", "Haus", "Schule", "Haus", "Brunnen", "Uhrturm", "Haus", "Bibliothek", "Haus"],
		"talk": ["Alles hat seinen Preis, nur ein Lächeln nicht.", "Am Markttag hörst du dein eigenes Wort nicht.", "Schmuck aus Mooswinkel? Davon träumt die halbe Stadt.", "Ich wollte nur kurz einkaufen. Das war vorgestern."]},
	"nebelmoor": {"centre": "MitteMoor", "at": Vector2i(15, 34), "land": 4, "water": -1, "map": Vector2(0.15, 0.60), "elder": "HausKraeuter", "elder_name": "Nebula", "crop": "kraeuter",
		"houses": ["HausKraeuter", "Koehlerei", "Haus", "Forsthaus", "Haus", "Lehmgrube", "Leuchtpilze", "Toepferei", "Haus", "Laternenpilz", "Haus", "Muehle", "Leuchtpilze", "Haus", "Gasthaus", "Laternenpilz", "Denkmal", "Haus"],
		"talk": ["Bleib auf dem Weg, dann bleiben die Schuhe trocken.", "Nachts leuchten die Pilze. Wir brauchen kaum Laternen.", "Das Moor vergisst nichts. Meinen Hut hat es auch noch.", "Holz ist bei uns immer nass. Gut, dass es euch gibt."]},
	"hochalm": {"centre": "MitteAlm", "at": Vector2i(45, 20), "land": 3, "water": -1, "map": Vector2(0.82, 0.43), "elder": "HausHirte", "elder_name": "Almfried", "crop": "flachs",
		"houses": ["HausHirte", "Ziegenstall", "Haus", "Schafweide", "Haus", "Kaeserei", "Haus", "Weberei", "Haus", "Eselstall", "Lager", "Haus", "Huehnerhof", "Haus", "Gasthaus", "Brunnen", "Haus", "Dorfbrunnen"],
		"talk": ["Hier oben ist der Himmel näher.", "Die Ziege dort? Die hat gestern meinen Hut gefressen.", "Im Winter reden wir mehr mit den Schafen als miteinander.", "Ein Laib Käse braucht Geduld. Ich auch."]},
}

## Why a neighbour village orders a lot at once.
const ORDER_REASONS := ["für ein großes Fest", "für eine Hochzeit im Dorf", "für den Wintervorrat", "nach einem schweren Sturm", "für den Jahrmarkt", "für viele Gäste"]

## Standing of the village. Not only experience counts: woodlings, knowledge,
## friends and landmarks. A rank once reached stays.
const RANKS := [
	{"name": "Weiler"},
	{"name": "Dorf", "needs": {"volk": 12, "stufe": 5}, "coins": 200},
	{"name": "Marktflecken", "needs": {"volk": 24, "forschung": 3, "freunde": 2}, "coins": 1000},
	{"name": "Waldstadt", "needs": {"volk": 40, "forschung": 10, "freunde": 8, "bauwerke": 1}, "coins": 4000},
]
const RANK_NEEDS := {"volk": "Waldlinge", "stufe": "Dorfstufe", "forschung": "Forschungen", "freunde": "Freundschaft mit allen Nachbarn zusammen", "bauwerke": "Großprojekte"}

## The feasts of the four seasons (sim/feasts.gd). "wish": [goods to choose from,
## amount, number of different goods]; "colors" of the garlands on the houses.
const FEASTS := [
	{"label": "das Frühlingsfest", "short": "Frühlingsfest", "file": "fest_maibaum", "tall": 150.0, "flowers": 6, "wish": [], "gift": "Bluetenbogen", "effect": "Alles wächst 25 % schneller.", "colors": [Color("f29ac0"), Color("fff3f6"), Color("f7d45c"), Color("8fc24a")]},
	{"label": "die Sommernacht", "short": "Sommernacht", "file": "fest_feuer", "tall": 78.0, "wish": [[["saft", "beeren", "erdbeeren", "holz"], 20], [["fisch", "raeucherfisch", "brot", "nahrung"], 10]], "gift": "Lampionbaum", "effect": "Niemand wird heute müde.", "lights": true, "colors": [Color("ff8a3c"), Color("f25b6b"), Color("ffd24a"), Color("5fc7c0")]},
	{"label": "das Erntedankfest", "short": "Erntedank", "file": "fest_erntekrone", "tall": 118.0, "wish": [[["getreide", "karotten", "kartoffeln", "kohl", "zwiebeln", "kuerbis", "tomaten", "erdbeeren", "sonnenblumen", "kraeuter", "flachs", "beeren"], 15, 3]], "gift": "Erntewagen", "effect": "Deine Ernten bringen 25 % mehr.", "colors": [Color("e07a2a"), Color("e7c169"), Color("b9532a"), Color("8a9a3a")]},
	{"label": "das Lichterfest", "short": "Lichterfest", "file": "fest_lichterbaum", "tall": 160.0, "wish": [[["kohle", "holz"], 10], [["honig", "marmelade", "brot", "nahrung"], 10]], "gift": "Schneelaterne", "effect": "Alle brauchen nur halb so viel Nahrung.", "lights": true, "colors": [Color("ffd98a"), Color("fff3cf"), Color("ffc24a"), Color("ffe9b0")]},
]

## Village events, one every second day. "season" limits an event.
const EVENTS := [
	{"key": "markttag", "label": "Markttag", "text": "Händler von überall: Der Direktverkauf und die Nachbarn zahlen einen Tag lang 20 % mehr."},
	{"key": "wanderhaendler", "label": "Wanderhändler", "text": "Ein Wanderhändler bietet heute eine seltene Ware an (Dorfbuch, Reiter Handel)."},
	{"key": "sternschnuppen", "label": "Sternschnuppennacht", "text": "Alle schauen in den Himmel und wünschen sich etwas: Erfahrung für das ganze Dorf."},
	{"key": "dorffest", "label": "Dorffest", "text": "Das Dorf feiert: Einen Tag lang wächst alles 25 % schneller und die Werkstätten arbeiten 10 % schneller.", "manual": true},
]

## Chronicle: things the village is remembered for.
const ACHIEVEMENTS := [
	{"key": "brot50", "key_of": "brot", "label": "Duft von frischem Brot", "text": "50 Brote gebacken", "type": "produced", "goal": 50, "coins": 60},
	{"key": "holz500", "key_of": "holz", "label": "Ein Wald voller Arbeit", "text": "500 Holz geschlagen", "type": "produced", "goal": 500, "coins": 60},
	{"key": "sorten", "label": "Bunter Garten", "text": "8 verschiedene Feldsorten geerntet", "type": "crops", "goal": 8, "coins": 120},
	{"key": "fisch100", "key_of": "fisch", "label": "Petri Heil", "text": "100 Fische gefangen", "type": "produced", "goal": 100, "coins": 80},
	{"key": "kaese30", "key_of": "kaese", "label": "Käseglocke", "text": "30 Käse gereift", "type": "produced", "goal": 30, "coins": 100},
	{"key": "werkzeug20", "key_of": "werkzeug", "label": "Heißes Eisen", "text": "20 Werkzeuge geschmiedet", "type": "produced", "goal": 20, "coins": 150},
	{"key": "glas20", "key_of": "glas", "label": "Klare Sache", "text": "20 Glas geblasen", "type": "produced", "goal": 20, "coins": 150},
	{"key": "schmuck5", "key_of": "schmuck", "label": "Funkelndes Mooswinkel", "text": "5 Schmuckstücke gefertigt", "type": "produced", "goal": 5, "coins": 250},
	{"key": "kind1", "label": "Erstes Kind", "text": "Ein Kind wurde in Mooswinkel geboren", "type": "births", "goal": 1, "coins": 80},
	{"key": "kinder10", "label": "Kinderlachen", "text": "10 Kinder wurden in Mooswinkel geboren", "type": "births", "goal": 10, "coins": 250},
	{"key": "drei", "label": "Drei Generationen", "text": "Wer hier aufwuchs, hat selbst ein Kind", "type": "generations", "goal": 1, "coins": 300},
	{"key": "volk20", "label": "Ein richtiges Dorf", "text": "20 Waldlinge wohnen hier", "type": "population", "goal": 20, "coins": 100},
	{"key": "volk40", "label": "Fast ein Städtchen", "text": "40 Waldlinge wohnen hier", "type": "population", "goal": 40, "coins": 250},
	{"key": "stufe10", "label": "Weit herumgesprochen", "text": "Dorfstufe 10 erreicht", "type": "level", "goal": 10, "coins": 150},
	{"key": "stufe20", "label": "Berühmt im ganzen Wald", "text": "Dorfstufe 20 erreicht", "type": "level", "goal": 20, "coins": 400},
	{"key": "forschung5", "label": "Kluge Köpfe", "text": "5 Forschungen abgeschlossen", "type": "research", "goal": 5, "coins": 150},
	{"key": "forschung13", "label": "Gelehrtes Dorf", "text": "13 Forschungen oder Großprojekte abgeschlossen", "type": "research", "goal": 13, "coins": 500},
	{"key": "handel10", "label": "Gute Geschäfte", "text": "10 Karawanen zurückgekehrt", "type": "trade", "goal": 10, "coins": 120},
	{"key": "freunde3", "label": "Gute Nachbarschaft", "text": "Freundschaft 3 mit drei Nachbardörfern", "type": "friends", "goal": 3, "coins": 300},
	{"key": "wuensche10", "label": "Wunscherfüller", "text": "10 Dorfwünsche erfüllt", "type": "wishes", "goal": 10, "coins": 150},
	{"key": "rathaus", "key_of": "Rathaus", "label": "Ordnung muss sein", "text": "Ein Rathaus steht im Dorf", "type": "count", "goal": 1, "coins": 80},
	{"key": "jahr", "label": "Ein ganzes Jahr", "text": "Vier Jahreszeiten erlebt (12 Dorftage)", "type": "days", "goal": 12, "coins": 100},
	{"key": "akademie", "key_of": "Akademie", "label": "Hohe Schule", "text": "Die Akademie der Meister ist gebaut", "type": "count", "goal": 1, "coins": 600},
]

## Unit prices of the travelling merchant.
const PRICES := {"schmuck": 45, "werkzeug": 16, "glas": 14, "barren": 11, "stoff": 10, "ziegel": 6, "kohle": 3, "erz": 3, "sand": 2, "lehm": 2, "kaese": 9, "wolle": 4, "eier": 3, "milch": 3, "marmelade": 10, "raeucherfisch": 7, "honig": 6, "kuerbis": 5, "brot": 8, "bretter": 4, "mehl": 4, "kohl": 3, "flachs": 3, "sonnenblumen": 3, "fisch": 3, "beeren": 3, "karotten": 2, "kartoffeln": 2, "zwiebeln": 2, "getreide": 2, "holz": 1, "stein": 1, "hecht": 14, "forelle": 6, "erdbeeren": 4, "tomaten": 3, "kraeuter": 4, "edelstein": 18, "gold": 10, "aepfel": 3, "kirschen": 5, "pflaumen": 4, "pilze": 5, "saft": 9}

const WISH_BUILD := ["Huehnerhof", "Haus", "Feld", "Beeren", "Laterne", "Blumenbeet", "Bank", "Brunnen", "Strauch", "Wildbaum", "Lager"]

## Mini-games: buildings they are started from, who works faster after three
## stars (crew) and a pause in game seconds before the next round.
const MINIGAMES := {
	"angeln": {"label": "Angeln", "buildings": ["Angler"], "crew": "Die Anglerhütten"},
	"schuerfen": {"label": "Schürfen", "buildings": ["Bergwerk"], "crew": "Die Bergwerke"},
	"backen": {"label": "Backen", "buildings": ["Baeckerei"], "crew": "Die Ofenstuben"},
	"schmieden": {"label": "Schmieden", "buildings": ["Schmiede"], "crew": "Die Schmieden"},
	"hueten": {"label": "Hüten", "buildings": ["Schafweide", "Ziegenstall", "Huehnerhof"], "crew": "Diese Gehege"},
	"dorffest": {"label": "Dorffest planen", "buildings": ["Rathaus"], "pause": 480.0},
}

## Pages of the collection book in the village book; a full page gives a
## decoration that cannot be bought ("book" in DEFS).
const BOOK_PAGES := {
	"fische": {"label": "Fische", "text": "Jede Fischart einmal fangen", "gift": "Karpfenbrunnen"},
	"schaetze": {"label": "Schätze", "text": "Jeden Schatz beim Schürfen einmal finden", "gift": "Kristallfelsen"},
	"rezepte": {"label": "Rezepte", "text": "Alle Rezepte der Backstube lernen", "gift": "Backhaeuschen"},
	"sterne": {"label": "Sterne", "text": "In jedem Minispiel einmal drei Sterne", "gift": "Festbaum"},
	"feste": {"label": "Festjahr", "text": "Jedes der vier Jahresfeste einmal groß feiern", "gift": "Festfeuer"},
}

## Difficulty of the mini-games and its share of the reward; what else it
## changes stands in the rules of each game.
const MINI_LEVELS := {
	"leicht": {"label": "Leicht", "reward": 0.7},
	"normal": {"label": "Normal", "reward": 1.0},
	"schwer": {"label": "Schwer", "reward": 1.35},
}

## Fish of the fishing game. cm: smallest and largest, seasons: 0 spring to
## 3 winter, time: "" always, "tag" or "nacht", power: how hard it fights,
## slim: width of its shadow, amount: goods for a medium fish at level 1.
const FISH := {
	"rotauge": {"label": "Rotauge", "cm": [15, 38], "seasons": [0, 1, 2, 3], "time": "", "power": 0.6, "slim": 0.26, "good": "fisch", "amount": 3, "weight": 5.0},
	"barsch": {"label": "Barsch", "cm": [18, 50], "seasons": [0, 1, 2, 3], "time": "", "power": 0.75, "slim": 0.28, "good": "fisch", "amount": 4, "weight": 4.0},
	"karpfen": {"label": "Karpfen", "cm": [35, 95], "seasons": [0, 1, 2], "time": "", "power": 1.1, "slim": 0.34, "good": "fisch", "amount": 7, "weight": 2.0},
	"schleie": {"label": "Schleie", "cm": [25, 60], "seasons": [1, 2], "time": "", "power": 0.9, "slim": 0.3, "good": "fisch", "amount": 5, "weight": 2.5},
	"forelle": {"label": "Bachforelle", "cm": [25, 75], "seasons": [0, 2, 3], "time": "tag", "power": 1.0, "slim": 0.22, "good": "forelle", "amount": 2, "weight": 2.5},
	"hecht": {"label": "Hecht", "cm": [50, 125], "seasons": [0, 2, 3], "time": "", "power": 1.25, "slim": 0.15, "good": "hecht", "amount": 2, "weight": 1.0},
	"aal": {"label": "Aal", "cm": [40, 110], "seasons": [0, 1, 2], "time": "nacht", "power": 1.0, "slim": 0.08, "good": "fisch", "amount": 6, "weight": 3.0},
	"wels": {"label": "Wels", "cm": [80, 220], "seasons": [1, 2], "time": "nacht", "power": 1.4, "slim": 0.2, "good": "fisch", "amount": 14, "weight": 1.2},
}

## Bait of a round of three casts; the fish that like it come four times as often.
const BAITS := {
	"wurm": {"label": "Regenwurm", "cost": {}, "likes": ["rotauge", "barsch", "aal"]},
	"brot": {"label": "Brotkrumen", "cost": {"brot": 1}, "likes": ["karpfen", "schleie"]},
	"fisch": {"label": "Köderfisch", "cost": {"fisch": 2}, "likes": ["hecht", "forelle", "wels"]},
}
