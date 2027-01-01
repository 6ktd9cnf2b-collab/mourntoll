extends "res://art/dialog.gd"

signal depart(kind: String, risk: bool)
signal collect
signal shaft_requested

const Contract := preload("res://game/contract.gd")
const FRAME := Vector2(940, 640)
const ROWS := {
	Contract.RECOVER: ["Bergung für Rabans Antrieb", "Hol die offene Form aus der Grabkammer der Gießerei.",
		"Nimm den Umweg an den Wachen vorbei und bring sie heim."],
	Contract.DEFEND: ["Schutz für die Zimmerleute am zweiten Schacht", "Halte den Ofengang am Glockentor gegen drei Gruppen.",
		"Mit Risiko heilen pro Pause nur 50 % des fehlenden Lebens."],
}
var _pending := ""


func _ready() -> void:
	super()
	_action("Shaft", "Zweiter Schacht", Vector2(280, 54), shaft_requested.emit)
	_action("Free", "Frei absteigen", Vector2(206, 54), _choose.bind("", false))
	_action("Recover", "Form bergen", Vector2(218, 52), _choose.bind(Contract.RECOVER, false))
	_action("Defend", "Tor halten", Vector2(218, 52), _choose.bind(Contract.DEFEND, false))
	_action("Risk", "Mit Risiko · %d %%" % Contract.RISK_CHANCE, Vector2(218, 52), _choose.bind(Contract.DEFEND, true))
	_action("Claim", "Fund abholen", Vector2(218, 52), collect.emit)
	_action("Back", "Zurück   [Esc]", Vector2(176, 48), close)
	for button: Button in [$Recover, $Defend, $Risk]:
		var kind := Contract.RECOVER if button == $Recover else Contract.DEFEND
		var chance := Contract.RISK_CHANCE if button == $Risk else Contract.BASE_CHANCE
		button.accessibility_description = "%s Bei Heimkehr %d Gold und zu %d %% %s." % [
			" · ".join(ROWS[kind]), Contract.GOLD, chance, Contract.reward(kind).title]
	resized.connect(_layout)
	_layout()


func _layout() -> void:
	var start := _panel_origin(FRAME)
	$Back.position = start + Vector2(718, 34)
	$Recover.position = start + Vector2(664, 196)
	$Defend.position = start + Vector2(664, 350)
	$Risk.position = start + Vector2(664, 414)
	$Claim.position = start + Vector2(450, 546)
	$Shaft.position = start + Vector2(58, 546)
	$Free.position = start + Vector2(680, 546)
	queue_redraw()


func open(pending: String, chapter := "") -> void:
	$Shaft.visible = not chapter.is_empty()
	$Shaft.accessibility_description = chapter
	$Shaft.tooltip_text = chapter
	_pending = pending
	$Claim.accessibility_description = Contract.reward(pending).title if pending else ""
	$Claim.visible = not pending.is_empty()
	for button in [$Recover, $Defend, $Risk]:
		button.disabled = $Claim.visible
	_present()
	if $Claim.visible:
		$Claim.grab_focus()
	else:
		$Free.grab_focus()
	queue_redraw()


func close() -> void:
	_dismiss()


func _choose(kind: String, risk: bool) -> void:
	if visible:
		depart.emit(kind, risk)


func _draw() -> void:
	_draw_dialog(Rect2(_panel_origin(FRAME), FRAME), "Aufträge aus dem Dorf")
	_line(138, "Bei Heimkehr nach erfülltem Auftrag erhältst du %d Gold und mit etwas Glück eine Waffe." % Contract.GOLD, 18, PAPER)
	for kind: String in ROWS:
		var y := 164 if kind == Contract.RECOVER else 334
		var lines: Array = ROWS[kind]
		var item := Contract.reward(kind)
		inset(self, Rect2(44, y, 850, 150))
		draw_string(_heading, Vector2(66, y + 34), lines[0], HORIZONTAL_ALIGNMENT_LEFT, 570, 25, GOLD)
		_line(y + 65, lines[1], 19, PAPER)
		_line(y + 93, lines[2], 18, PAPER)
		var chance := "%d %% " % Contract.BASE_CHANCE
		_line(y + 128, chance, 17, MINT)
		var x := 66 + BODY.get_string_size(chance, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
		_item_line(Vector2(x, y + 128), item, " · " + item.effect(), 17, MINT)
	_line(531, "Wer vorher heimkehrt, gibt den Auftrag auf. Das Zaubertor erlaubt eine Pause.", 18, MUTED)
	if $Shaft.visible:
		_line(506, $Shaft.tooltip_text, 18, GOLD)
	elif _pending:
		_item_line(Vector2(66, 579), Contract.reward(_pending), " liegt bereit. Schaffe Platz.", 17, GOLD)
	else:
		_line(579, "Beim freien Abstieg bleibt die Glocke still.", 19, GOLD)


func _line(y: int, text: String, height: int, ink: Color) -> void:
	draw_string(BODY, Vector2(66, y), text, HORIZONTAL_ALIGNMENT_LEFT, 820, height, ink)
