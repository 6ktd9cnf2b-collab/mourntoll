extends RefCounted

const Loot = preload("res://game/loot.gd")
const Spells = preload("res://game/spells.gd")

# Herkunft und Randnotizen aus docs/erzaehlspuren.md
const ORIGINS := {
	"bronze": "In der Parierstange steckt der halbe Rand einer Hafenmünze.",
	"dirk": "Dem Mädchen aus der Fischhütte wuchs das Haar bis zur Hochzeit wieder nach.",
	"hatchet": "Am Abend hängt man die Beile hoch. Die Kinder im Gießerhaus klettern gut.",
	"greataxe": "Die Zimmerleute hielten eine Seite scharf für Holz, die andere war für Nägel.",
	"cleaver": "Sölvas Leute schnitten ihr Hauszeichen damit in die Tischkante.",
	"mallet": "Die kleinen Leute bitten um Ruhe, indem sie einmal gegen die Wand klopfen.",
	"maul": "Wo die Eisenwacht stand, blieb der Türpfosten selten ganz.",
	"greatsword": "In der Hütte am Damm schliefen immer zwei mit der Hand am selben Griff.",
	"mace": "Jeder Zacken passt in ein Loch am alten Wehr.",
	"pike": "Bei Ebbe sieht man, wie die zweite Reihe über die erste hinwegstößt.",
	"fork": "Vom Boot aus ließ sich damit ein Versunkener am Gürtel fassen.",
	"halberd": "Im Haken hängt der feine Staub vom Flügel eines Nachtpfaues.",
	"jerkin": "Die Lederschlaufen sitzen innen. So blieb am Förderkorb nichts hängen.",
	"plate": "In der Beule über dem Herzen sammelt sich bei Regen Wasser.",
	"mail": "Ein heller Ring für jede Woche, die der Meister den Lohn schuldig blieb.",
	"cap": "Im Rand stehen die Tiefen, bei denen man das Seil wechseln muss.",
	"helm": "Links hat sich einer ein zweites Hörloch gebohrt.",
	"mask": "Für die Nase ließ der Former Platz. An die Grübchen hat er gedacht.",
	"buckler": "Am Riemen haftet Kreide von der Tür, vor der die Pilger lasen.",
	"kite": "Die Spitze steckt voller blauer Muschelsplitter vom Damm.",
	"tower": "Die Kinder der Salzhauer übten darauf mit Kreide das Schreiben.",
	"shawl": "Drei rote Kreuze. So fand die Wirtin ihre Wäsche unter hundert anderen Tüchern.",
	"cape": "Wer aus dem Ofengang kam, musste ihn vor der Schankstube ausschütteln.",
	"shroud": "Die Naht an der Schulter lässt sich mit einem Ruck lösen.",
	"tonic": "Enna hat am Topf zwei Kerben für die Flaschen vom Brunnen.",
	"elixir": "Im Erlenbruch gräbt man die Wurzeln erst aus, wenn die Fähre am Ufer liegt.",
	"nectar": "Hält man die Flasche ins Licht, sieht man den Stern am Boden.",
	"salve": "Der Fährmann streicht die Reste abends in die Risse seiner Handflächen.",
	"balm": "Es riecht nach dem Tuch, das Arnt im Februar um die Finger trug.",
	"resin": "Odo löst es mit warmem Öl vom Glas der Laternen.",
	"mana": "Beim Verkorken wartet Enna, bis der letzte Wirbel in der Flasche stillsteht.",
	"blacksword": "Die Esse war kalt. Auf dem Amboss lag eine Klinge, schwarz bis unter den Silberdraht.",
	"diamondaxe": "Im Salz fanden sie zwei klare Schneiden. Raban schliff sie an derselben Scheibe wie die Fenster der Kapelle.",
	"firewhip": "Die Gießer flechten den ersten Funken der Frühschicht in die Schnur. Vor Feierabend lässt er sich nicht löschen.",
	"hrunting": "Unferth lieh dem Fremden sein Schwert. Als der aus dem See zurückkam, dankte er ihm und schwieg über die Schneide.",
	"greenaxe": "Noch ein Jahr und ein Tag, stand im grünen Holz. Heute früh fehlte der letzte Strich.",
	"carnwennan": "Arthur behielt nur wenige Dinge für sich. Das kleine Messer mit dem weißen Heft gehörte dazu.",
	"ruyi": "Der Affenkönig trug das Eisen hinter dem Ohr. Am Kai brauchten sie sechs Mann, um es vom Kahn zu heben.",
	"balmung": "Im Knauf saß ein Stein, rot wie der Wein beim letzten Gastmahl der Burgunden.",
	"harpe": "Die Sichelklinge kam blank zurück. Der Mann, der sie führte, hatte nur in seinen Schild gesehen.",
	"mjolnir": "Eine Fliege stach den Zwerg am Blasebalg ins Lid. Daher, sagt Raban, geriet der Stiel so kurz.",
	"gaebolg": "Am Grund der Furt stecken Widerhaken. An beiden Ufern nennen sie beim Bergen denselben Freund.",
	"parashu": "Wo die Axt ins Meer fiel, zog sich das Wasser zurück. Salz blieb in den Rillen des Schafts.",
	"kusanagi": "Eine Klinge aus dem Schwanz der Schlange. Am Grat klebt noch Gras vom brennenden Feld.",
	"rostam": "Unter den Hörnern trägt der Stier ein goldenes Mal. Der Schmied setzte es dorthin, wo man ein Kalb krault.",
	"trident": "Drei Löcher im Fels der Burg. Aus dem mittleren steigt bei Wind der Geruch des Meeres.",
	"durendal": "Der Fels am Pass gab nach. Roland sah an der Schneide hinab und fand keine Kerbe.",
	"gram": "Regin fügte die Stücke wieder zusammen. Zur Probe trieb ein Büschel Wolle auf die Schneide zu.",
	"pelias": "Die Esche wuchs am Pelion. Als Patroklos die Rüstung seines Freundes nahm, blieb der Speer im Zelt.",
	"trishula": "Drei Zinken für die drei Zeiten, sagt der Fährmann. Er fasst die mittlere Spitze nur mit einem Tuch an.",
	"heracles": "Der Ölbaum trieb noch einmal aus. Zwischen zwei Astlöchern klemmt ein Haar aus der Mähne des Löwen.",
	"gungnir": "Der Einäugige warf den Speer über die Heere. Seither suchen die Raben nach dem ersten Schatten.",
	"vajra": "Als der Donnerkeil den Drachen traf, brachen die Wasser los. In den Bügeln rauscht es bis heute.",
	"excalibur": "Beim dritten Wurf stieg die Hand aus dem See. Drei Mal schwang sie das Schwert über dem Wasser.",
}

const SAGAS := {
	"hrunting": "Beowulf", "greenaxe": "Sir Gawain und der Grüne Ritter",
	"carnwennan": "Culhwch und Olwen", "ruyi": "Die Reise nach Westen",
	"balmung": "Nibelungenlied", "harpe": "Perseus und Medusa",
	"mjolnir": "Snorris Edda · Thors Hammer", "gaebolg": "Táin Bó Cúailnge",
	"parashu": "Parashurama und die Küste", "kusanagi": "Kojiki · Das Grasschwert",
	"rostam": "Schāhnāme", "trident": "Poseidon und Athene",
	"durendal": "Rolandslied", "gram": "Völsunga saga",
	"pelias": "Ilias", "trishula": "Shiva und der Dreizack",
	"heracles": "Herakles und der Nemeische Löwe", "gungnir": "Edda · Odins Speer",
	"vajra": "Rigveda · Indra und Vritra", "excalibur": "Le Morte Darthur",
}

const UNIQUE := {
	"echo": "Zwei Schützen waren getroffen. Im Gang lag nur ein Messer.",
	"bloodcast": "Unter der Schneide pochte ein Tropfen im Takt von Arnts Herzschlag.",
}
const PATHS := {
	"fork": {"Im Erlenbruch": """„Den dritten Zinken hat mein Bruder umgebogen. Mit dem erwischst du den Gürtel, auch wenn der Mann schon halb im Moor steckt.“

Jara stellt die Gabel ins Heck.

„Ihn selber hat der Hirsch rausgeholt. Hat ihn eine Rippe gekostet.“"""},
	"shroud": {"Im Frostchor": """Ivo legt den Flor um deinen Arm. Ein Zug am Faden, und der ganze Ärmel liegt in seiner Hand.

„So ein Stück hatte Arnts Mutter. Den abgerissenen Rockärmel ihres Jungen hat sie darin eingenäht. Odo hat ihn gleich erkannt. An den roten Kreuzen. Die hat sie ihm auch in seine Hemden gestickt.“"""},
	"halberd": {"Im Nachtwald": """Odo bläst gegen den Haken. Im Laternenlicht gehen zwei kleine Augen auf.

„Hinterm Pilzring saß mal einer auf meinem Glas. Als ich den Docht ausdrehte, sah ich von hier bis zum Anleger.“"""},
}
const TALES := {
	"echo": {"Im Salzstollen": """Erst schlug einer mit dem Heft an den Fels. Von weiter hinten klopfte es zurück.

Das Messer flog dem vorderen Schützen in die Schulter. Der hinter ihm schrie zuerst."""},
	"bloodcast": {"Bei Raban": """„Unter dem Beil auf der Werkbank stand morgens noch eine schwarze Pfütze. Hinrik legte zwei Finger an Arnts Hals und sah zu, wie sich das Blut auf der Bank kräuselte.

Als der Kleine ihn fragte, was er da zähle, kam Hinrik aus dem Takt.“"""},
}

const AFFIX_NAMES := {"sharp": "Scharf", "lined": "Gefüttert"}
const ADDITIONS := {
	"sharp": "Der Schleifer nimmt als Probe ein Haar aus dem eigenen Zopf.",
	"lined": "In der Naht steckt die weiche Winterwolle von den Inseln.",
	"resolve": "Beim Wachwechsel stützte die Ablösung zuerst den Arm mit dem Schild.",
	"spring": "Die Pilger banden selbst dem Henkersknecht die Hand, als er sich schnitt.",
	"rune": "Im Schlagloch eines alten Hammers fand Raban die Kerbe ein zweites Mal.",
	"verdict": "Vor Sölvas Tür musste jeder seinen eigenen Spruch anhören.",
}

const NOTES := {
	"fireball": "„Bei nassem Holz zuerst das Gesicht am Schornstein anwärmen.“\n\n" +
		"Unter der Zeile ist ein Ofen gezeichnet. Der Schornstein hat eine Zahnlücke.",
	"ring": "„Pass auf den Saum auf. Der Kreis kommt mit.“\n\n" +
		"Neben dem Kreis steht noch der Eimer. Wo der Lehrling ihn hielt, ist das Blatt rau.",
	"wall": "„Stell dich quer zur Rinne. Jemand muss den Lehrling noch sehen können.“\n\n" +
		"Vom Lehrling hat das Messer nur die Füße übrig gelassen. Die Zehen zeigen zur Rinne.",
	"frost": "„Unter der Ofentür bleibt das Erz länger flüssig. Schick das Eis am Boden entlang.“\n\n" +
		"An der Ofentür ist der Lehrling weggeschabt. Mit frischer Tinte hat einer einen kleinen Mann " +
		"ins Feuer gezeichnet.",
	"lure": "„Der Hirsch ist weit weg. Was du hier hörst, ist seine Schelle im Wasser.“\n\nJara am Mühlensteg",
	"anchor": "„Ich brauch bloß die Spur von einem Absatz. Dann find ich dich wieder.“\n\nIvo am Schlehdorn",
	"heal": "„Die Knoten an den Handgelenken zuerst. Dann kann er selber helfen.“",
	"portal": "„Denk an das kalte Wasser. Den Eimer kannst du dir sparen.“",
}


static func origin(item: Loot) -> Dictionary:
	if item.affix in UNIQUE:
		return {"Herkunft": UNIQUE[item.affix]}.merged(TALES[item.affix])
	var pages := {"Herkunft": ORIGINS[item.id]}
	if item.id in SAGAS:
		pages.Herkunft = SAGAS[item.id] + "\n\n" + pages.Herkunft
	if item.id in PATHS:
		pages.merge(PATHS[item.id])
	if item.affix in ADDITIONS:
		var label: String = AFFIX_NAMES[item.affix] if item.affix in AFFIX_NAMES else Loot.TRAITS[item.affix].name
		pages[label] = ADDITIONS[item.affix]
	return pages


static func notes(known: Array[String], selected: String) -> Dictionary:
	var order := NOTES.keys()
	if selected in known:
		order.erase(selected)
		order.push_front(selected)
	var pages := {}
	for id: String in order:
		if id in known:
			pages[Spells.NAMES[id]] = NOTES[id]
	return pages
