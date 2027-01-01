extends RefCounted

const Board = preload("res://art/shaft_board.gd")
const Paths = preload("res://game/village_paths.gd")


func run(check: Callable) -> void:
	for cleared in 9:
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
		board.free()


func _result(board: Board, label: String, earned: bool, check: Callable) -> void:
	check.call(board.has_node(label) == earned, label + " erst nach der Heimkehr")
	if earned and board.has_node(label):
		var result: Node3D = board.get_node(label)
		var origin := board.transform * result.position
		check.call(result.get_child_count() > 0, label + " sichtbar")
		check.call(Paths.zone(Vector2(origin.x, origin.z)) == Paths.OUTSIDE, label + " abseits der Wege")
