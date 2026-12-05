extends Control

const Battle = preload("res://battle.gd")
const ALLY := Color("#9ae0bc")
const RIVAL := Color("#efac85")
const STONE := Color("#8f9c9a")
const WALL := Color("#e1c084")
var layout: Dictionary

func _ready() -> void:
	resized.connect(queue_redraw)

func _draw() -> void:
	if layout.is_empty():
		return
	var tile_size := floorf(minf(size.x / Battle.COLS, size.y / Battle.ROWS))
	if tile_size < 4:
		return
	var origin := (size - Vector2(Battle.COLS, Battle.ROWS) * tile_size) * 0.5
	for cell in Battle.COLS * Battle.ROWS:
		var left := cell % Battle.COLS
		var top := floori(float(cell) / Battle.COLS)
		var tile := Rect2(origin + Vector2(left,top) * tile_size, Vector2.ONE * tile_size).grow(-1)
		var background := Color("#30484b") if (left + top) % 2 == 0 else Color("#283d43")
		if left < 2:
			background = Color("#355e54")
		draw_rect(tile, background)
		var point := tile.get_center()
		var radius := tile.size.x * 0.27
		if Battle.is_obstacle(layout,cell):
			draw_line(point + Vector2(-radius,-radius),point + Vector2(radius,radius),STONE,2,true)
			draw_line(point + Vector2(radius,-radius),point + Vector2(-radius,radius),STONE,2,true)
		elif layout.walls.has(str(cell)):
			draw_rect(Rect2(point - Vector2.ONE * radius,Vector2.ONE * radius * 2),WALL,false,2)
	for unit in layout.units:
		var cell := int(unit.cell)
		var point := origin + Vector2(cell % Battle.COLS + 0.5, floorf(float(cell) / Battle.COLS) + 0.5) * tile_size
		var radius := tile_size * 0.27
		if unit.team == 0:
			draw_circle(point,radius,ALLY,true,-1,true)
		else:
			draw_colored_polygon(PackedVector2Array([point + Vector2(0,-radius),point + Vector2(radius,0),
				point + Vector2(0,radius),point + Vector2(-radius,0)]),RIVAL)
