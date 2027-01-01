extends RefCounted

const Board = preload("res://art/shaft_board.gd")
const Paths = preload("res://game/village_paths.gd")


func run(check: Callable) -> void:
	for cleared in 11:
		var board := Board.new()
		board.rotation.y = PI / 4
		board.position = Vector3(-0.41, 0, -4.91)
		board.build(cleared)
		_result(board, "SeedGrain", cleared >= 2, check)
		_result(board, "BirdTooth", cleared >= 3, check)
		_result(board, "ListeningBowl", cleared >= 4, check)
		_result(board, "NestedBowls", cleared >= 5, check)
		_result(board, "QuayTablet", cleared >= 6, check)
		_result(board, "CustomsLedger", cleared >= 7, check)
		_result(board, "RestingOars", cleared >= 8, check)
		_result(board, "Orchard", cleared >= 9, check)
		if cleared >= 9:
			check.call(board.get_node("Orchard").has_node("Weißer Klarapfel")
				and board.get_node("Orchard").has_node("Roter Herbstkalvill")
				and board.get_node("Orchard").has_node("Graue Renette"), "Drei Reiser auf dem trockenen Hang")
			var tree := board.get_node("Orchard") as Node3D
			var foot := board.transform * tree.position
			check.call(Vector2(foot.x, foot.z).dot(Paths.EAST) + 1.0 < -20.25,
				"Der Hang lässt bis zum Rand des Mühlenstegs Platz")
		_result(board, "Shift", cleared >= 10, check)
		_result(board, "Drive", cleared == 10, check)
		if cleared == 10:
			check.call(board.get_node("Shift/Roster").text.contains("Sonntag frei")
				and board.get_node("Shift/Roster").text.contains("Jara, Odo")
				and board.has_node("Shift/Relief"), "Freier Sonntag und lebende Ablösung")
		board.free()


func _result(board: Board, label: String, earned: bool, check: Callable) -> void:
	check.call(board.has_node(label) == earned, label + " erst nach der Heimkehr")
	if earned and board.has_node(label):
		var result: Node3D = board.get_node(label)
		var origin := board.transform * result.position
		check.call(result.get_child_count() > 0, label + " sichtbar")
		check.call(Paths.zone(Vector2(origin.x, origin.z)) == Paths.OUTSIDE, label + " abseits der Wege")
