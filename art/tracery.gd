extends RefCounted

# Beschläge und Bleiglas teilen sich die Farben des Glockenbrunnens.
const GOLD := Color("efca88")
const BRASS := Color("b18a53")
const EDGE := Color("735639")
const BASE := Color("121216")
const IRON := Color("242125")
const WINE := Color("511d26")
const GLASS := Color("8cddcd")


static func gem(canvas: CanvasItem, at: Vector2, radius: float, ink: Color) -> void:
	var x := Vector2.RIGHT * radius
	var y := Vector2.DOWN * radius
	canvas.draw_polygon(PackedVector2Array([at - y, at + x, at + y, at - x]),
		PackedColorArray([ink.lightened(0.25), ink, ink.darkened(0.32), ink]))


static func bevel(canvas: CanvasItem, box: Rect2, cut: float, top: Color, bottom: Color,
		rim: Color, width := 1.0) -> void:
	var a := box.position
	var b := box.end
	var points := PackedVector2Array([a + Vector2(cut, 0), Vector2(b.x - cut, a.y),
		Vector2(b.x, a.y + cut), b - Vector2(0, cut), b - Vector2(cut, 0),
		Vector2(a.x + cut, b.y), Vector2(a.x, b.y - cut), a + Vector2(0, cut)])
	if top.a or bottom.a:
		canvas.draw_polygon(points, PackedColorArray([top, top, top, bottom, bottom, bottom, bottom, top]))
	if rim.a:
		points.append(points[0])
		canvas.draw_polyline(points, rim, width, true)


static func divider(canvas: CanvasItem, center: Vector2, half_width: float) -> void:
	for side: int in [-1, 1]:
		var axis := Vector2.RIGHT * side
		canvas.draw_line(center + axis * 10, center + axis * half_width, EDGE)
		canvas.draw_line(center + axis * 10, center + axis * 35, BRASS)
		gem(canvas, center + axis * (half_width - 3), 3, BRASS)
	gem(canvas, center, 6, BRASS)
	gem(canvas, center, 3, GOLD)


static func bell(canvas: CanvasItem, center: Vector2, radius: float) -> void:
	canvas.draw_circle(center, radius, BASE, true, -1, true)
	canvas.draw_circle(center, radius, BRASS, false, 1.5, true)
	canvas.draw_circle(center, radius - 3, WINE, true, -1, true)
	canvas.draw_circle(center, radius - 4, EDGE, false, 1, true)
	var scale := radius / 20
	var bell_shape := PackedVector2Array([Vector2(-11, 7), Vector2(-7, 2), Vector2(-6, -6),
		Vector2(0, -10), Vector2(6, -6), Vector2(7, 2), Vector2(11, 7)])
	var crack := PackedVector2Array([Vector2(3, 8), Vector2(-2, 0), Vector2(2, -1), Vector2(-2, -7)])
	var transform := Transform2D(0, Vector2.ONE * scale, 0, center)
	canvas.draw_colored_polygon(transform * bell_shape, GOLD)
	canvas.draw_polyline(transform * crack, BASE, 1.6 * scale, true)
	canvas.draw_circle(center + Vector2.UP * 11 * scale, 2.2 * scale, GOLD, false, scale, true)
	canvas.draw_circle(center + Vector2.DOWN * 10 * scale, 2.2 * scale, GOLD, true, -1, true)


static func crest(canvas: CanvasItem, center: Vector2) -> void:
	for side: int in [-1, 1]:
		var axis := Vector2.RIGHT * side
		var point := center + axis * 119
		var wing := PackedVector2Array([center, center + axis * 26 + Vector2.UP * 12,
			center + axis * 53, point, center + axis * 46 + Vector2.DOWN * 5,
			center + axis * 24 + Vector2.DOWN * 12, center])
		canvas.draw_colored_polygon(wing.slice(0, -1), BASE)
		canvas.draw_polyline(wing, BRASS, 1.2, true)
		canvas.draw_line(center, point, GOLD)
		for offset: int in [40, 66, 94]:
			gem(canvas, center + axis * offset, 4 if offset == 40 else 2.5, GOLD)
	gem(canvas, center, 32, BRASS)
	gem(canvas, center, 29, BASE)
	bell(canvas, center, 19)


# Das Rosettenfenster besteht aus acht spitz zulaufenden Glasfeldern.
static func rose(canvas: CanvasItem, center: Vector2, radius: float, tint: Color) -> void:
	canvas.draw_circle(center, radius, BASE, true, -1, true)
	canvas.draw_circle(center, radius, EDGE, false, 1.5, true)
	var petal := PackedVector2Array([Vector2(0, -0.16), Vector2(-0.2, -0.48),
		Vector2(-0.17, -0.67), Vector2(0, -0.92), Vector2(0.17, -0.67), Vector2(0.2, -0.48)])
	for i in 8:
		var transform := Transform2D(i * TAU / 8, Vector2.ONE * radius, 0, center)
		var points := transform * petal
		var light := tint if i % 2 == 0 else tint.darkened(0.45)
		canvas.draw_polygon(points, PackedColorArray([light, light.darkened(0.35), light,
			light.lightened(0.12), light, light.darkened(0.35)]))
		points.append(points[0])
		canvas.draw_polyline(points, EDGE, 1, true)
	gem(canvas, center, radius * 0.21, BRASS)


static func _arch(box: Rect2) -> PackedVector2Array:
	var points := PackedVector2Array()
	var apex := Vector2(box.get_center().x, box.position.y)
	var rise := minf(box.size.x * 0.66, box.size.y * 0.55)
	for side: int in [-1, 1]:
		var spring := apex + Vector2(side * box.size.x * 0.5, rise)
		points.append(Vector2(spring.x, box.end.y))
		for i in 17:
			var t := i / 16.0
			points.append(spring.bezier_interpolate(spring + Vector2.UP * rise * 0.5,
				apex.lerp(spring, 0.55) + Vector2.UP * rise * 0.3, apex, t))
		if side < 0:
			points.reverse()
	return points


static func window(canvas: CanvasItem, box: Rect2, tint: Color) -> void:
	var arch := _arch(box)
	# Die Spitze schließt den Bogen, die gerade Schwelle verbindet seine Füße.
	canvas.draw_colored_polygon(arch.slice(0, -1), BASE)
	canvas.draw_polyline(arch, BRASS, 2, true)
	var inner := box.grow(-6)
	var glass := _arch(inner)
	canvas.draw_colored_polygon(glass.slice(0, -1), tint.darkened(0.73))
	canvas.draw_polyline(glass, EDGE, 1.5, true)
	var radius := inner.size.x * 0.18
	var y := inner.position.y + radius * 2.55
	var lancet := Rect2(inner.position.x + 5, y, inner.size.x * 0.5 - 8, inner.end.y - y)
	for side in 2:
		var pane := _arch(lancet)
		canvas.draw_colored_polygon(pane.slice(0, -1), tint.darkened(0.68))
		canvas.draw_polyline(pane, EDGE, 1.5, true)
		var step := lancet.size.x * 0.55
		var at := Vector2(lancet.get_center().x, lancet.position.y + lancet.size.x * 0.8)
		while at.y + step < lancet.end.y:
			var x := Vector2.RIGHT * lancet.size.x * 0.5
			var h := Vector2.DOWN * step
			var diamond := PackedVector2Array([at - x, at + h, at + x, at - h])
			var light := tint.darkened(0.46)
			canvas.draw_polygon(diamond, PackedColorArray([light, tint.darkened(0.78), light, tint.darkened(0.63)]))
			diamond.append(diamond[0])
			canvas.draw_polyline(diamond, BASE, 2, true)
			at.y += step * 2
		lancet.position.x += lancet.size.x + 6
	rose(canvas, Vector2(inner.get_center().x, y - radius * 0.75), radius, tint.darkened(0.3))
	for x: float in [box.position.x, box.end.x]:
		for height in [box.position.y + minf(box.size.x * 0.66, box.size.y * 0.55), box.end.y]:
			gem(canvas, Vector2(x, height), 5, GOLD)
