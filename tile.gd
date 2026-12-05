extends Button

const Battle = preload("res://battle.gd")
const PORTRAITS = {
	"spear": "res://art/spear.png",
	"archer": "res://art/archer.png",
	"bandit": "res://art/bandit.png",
	"ranger": "res://art/ranger.png",
	"mistling": "res://art/mistling.png",
	"warden": "res://art/warden.png",
}
const SPRITE_SIZE := 144
const POSE_FRAMES := 4
enum Pose { IDLE, WALK, ATTACK, HIT, DEFEAT }
static var textures: Dictionary = {}
static var atlases: Dictionary = {}
const MOTION = {
	# Idle rise, step cadence, attack reach and hit recoil.
	"spear": [1.1, 12.0, 16.0, 3.0],
	"archer": [.8, 15.0, 8.0, 5.0],
	"bandit": [1.6, 17.0, 19.0, 4.0],
	"ranger": [1.0, 19.0, 10.0, 5.0],
	"mistling": [3.0, 8.0, 13.0, 2.0],
	"warden": [.55, 8.0, 11.0, 2.0],
}

static func atlas(kind: String) -> Texture2D:
	if not PORTRAITS.has(kind):
		return null
	if not atlases.has(kind):
		var path := "res://art/characters/%s_atlas.png" % kind
		atlases[kind] = load(path) if ResourceLoader.exists(path) else null
	return atlases[kind]

static func frame_rect(pose: Pose, frame: int) -> Rect2:
	return Rect2(frame * SPRITE_SIZE, pose * SPRITE_SIZE, SPRITE_SIZE, SPRITE_SIZE)

static func portrait(kind: String) -> Texture2D:
	if not PORTRAITS.has(kind):
		return null
	if not textures.has(kind):
		var sheet := atlas(kind)
		if sheet:
			var icon := AtlasTexture.new()
			icon.atlas = sheet
			icon.region = frame_rect(Pose.IDLE, 0).grow(-6)
			icon.filter_clip = true
			textures[kind] = icon
		else:
			var path: String = PORTRAITS[kind]
			textures[kind] = load(path) if ResourceLoader.exists(path) else null
	return textures[kind]

var role = ""
var team = 0
var amount = 0
var hp_ratio = 1.0
var focus_unit = false
var selected_cell = false
var reachable = false
var obstacle = false
var wall = false
var alternate = false
var deployment = false
var target_action := ""
var route_step := 0
var guarding := false
var poisoned := false
var motion_time := 0.0
var moving := false
var attacking := false
var pose_time := 0.0
var speed := 1.0

func _ready() -> void:
	set_process(not role.is_empty() and DisplayServer.get_name() != "headless")

func _process(delta: float) -> void:
	motion_time += delta * speed
	pose_time += delta * speed
	queue_redraw()

func show_stack(stack: Dictionary, active: bool) -> void:
	role = stack.type
	team = int(stack.team)
	amount = Battle.count(stack)
	var max_health: int = Battle.DEFINITIONS.data[stack.type].hp
	hp_ratio = clampf(float(stack.hp) / (int(stack.initial_count) * max_health), 0, 1)
	focus_unit = active
	guarding = stack.get("guard", false)
	poisoned = int(stack.get("poison", 0)) > 0

func _draw():
	var rect = Rect2(Vector2.ONE,size-Vector2(2,2))
	var bg = Color("#273f42") if alternate else Color("#30494a")
	if reachable or deployment: bg = Color("#386458") if alternate else Color("#406e60")
	if obstacle or wall: bg = Color("#29373b")
	if route_step > 0: bg = Color("#4f664f")
	draw_style_box(_style(bg),rect)
	var center = Vector2(size.x*0.43,size.y*0.46)
	var r := minf(size.x*0.31,size.y*0.33)
	if obstacle or wall:
		var ink = Color("#78847a") if obstacle else Color("#a98459")
		draw_colored_polygon(PackedVector2Array([center+Vector2(-r,r*.65),center+Vector2(-r*.52,-r*.6),center+Vector2(r*.34,-r*.84),center+Vector2(r,r*.65)]),ink)
		draw_line(center+Vector2(-r*.45,-r*.4),center+Vector2(r*.2,-r*.6),ink.lightened(.35),2,true)
	elif role!="":
		center += motion_offset
		var movement: Array = MOTION.get(role, MOTION.spear)
		var rise := sin(motion_time * (movement[1] if moving else 3.0) + float(team))
		var sprite_center: Vector2 = center + Vector2(-float(team * 2 - 1) * impact * float(movement[3]) if effect_damage > 0 else 0.0,
			-absf(rise) * float(movement[0]) * (2.0 if moving else 1.0))
		var fill = Color("#97e2c5") if team==0 else Color("#f6a280")
		draw_circle(center,r,Color("#10292d"),true,-1,true)
		var pose := Pose.IDLE
		var frame := int(motion_time * 3.0) % POSE_FRAMES
		if attacking:
			pose = Pose.ATTACK
			frame = mini(POSE_FRAMES - 1, int(pose_time / 0.24 * POSE_FRAMES))
		elif moving:
			pose = Pose.WALK
			frame = mini(POSE_FRAMES - 1, int(pose_time / 0.22 * POSE_FRAMES))
		elif effect_damage > 0 and impact > 0.0:
			pose = Pose.HIT
			frame = effect_frame()
		var diameter := r * 3.58
		var sprite := Rect2(sprite_center - Vector2.ONE * diameter / 2, Vector2.ONE * diameter)
		var tint := Color.WHITE.lerp(effect_color, impact * .33) if effect_damage > 0 else Color.WHITE
		if not draw_pose(role, pose, frame, sprite, tint):
			draw_missing_role(center, r, fill)
		draw_string(ThemeDB.fallback_font,Vector2(size.x*.65,size.y*.7),str(amount),HORIZONTAL_ALIGNMENT_LEFT,-1,16,Color.WHITE)
		draw_rect(Rect2(5,size.y-6,(size.x-10)*hp_ratio,3),fill)
	elif route_step > 0:
		draw_circle(size * 0.5, 10, Color("#172b26"), true, -1, true)
		draw_string(ThemeDB.fallback_font, size * 0.5 + Vector2(-10, 5), str(route_step), HORIZONTAL_ALIGNMENT_CENTER, 20, 14, Color("#f7dfac"))
	elif reachable:
		draw_circle(size/2,2.6,Color("#91b3a1"),true,-1,true)
	var target_point := Vector2(size.x - 10, 12)
	match target_action:
		"deploy_swap":
			var tint := Color("#b4ead3")
			draw_line(target_point - Vector2(6,2),target_point + Vector2(6,2),tint,2,true)
			draw_line(target_point - Vector2(6,2),target_point - Vector2(2,6),tint,2,true)
			draw_line(target_point + Vector2(6,2),target_point + Vector2(2,6),tint,2,true)
		"attack":
			var tint := Color("#ffc38d")
			draw_circle(target_point, 5, tint, false, 2, true)
			draw_line(target_point - Vector2(7, 0), target_point + Vector2(7, 0), tint, 2, true)
			draw_line(target_point - Vector2(0, 7), target_point + Vector2(0, 7), tint, 2, true)
		"break":
			draw_line(target_point - Vector2(5, 5), target_point + Vector2(5, 5), Color("#ffc38d"), 2, true)
			draw_line(target_point - Vector2(5, -5), target_point + Vector2(5, -5), Color("#ffc38d"), 2, true)
		"siege":
			draw_rect(Rect2(target_point - Vector2(5, 5), Vector2(10, 10)), Color("#ffc38d"), false, 2)
		"spell":
			draw_colored_polygon(PackedVector2Array([target_point + Vector2(0, -6), target_point + Vector2(6, 0), target_point + Vector2(0, 6), target_point + Vector2(-6, 0)]), Color("#e2b5fd"))
	if guarding:
		stack_badge("M", Vector2(10, 14), Color("#9cdef3"))
	if poisoned:
		stack_badge("Z", Vector2(10, 31) if guarding else Vector2(10, 14), Color("#e4b1fd"))
	if focus_unit: draw_line(Vector2(5,4),Vector2(size.x-5,4),Color("#e9bd72"),3)
	if selected_cell: draw_rect(rect.grow(-2),Color("#ffe6a9"),false,3)

	if impact > 0.0:
		draw_rect(rect.grow(-2), Color(effect_color, impact), false, 3)
		if effect_damage > 0 or effect_defeat:
			var marker = ("−%d" % effect_damage) if effect_damage > 0 else "×"
			if effect_defeat and effect_damage > 0:
				marker += " ×"
			draw_string(ThemeDB.fallback_font, Vector2(4, 11 + impact * 10), marker,
				HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(effect_color, impact))

	if effect_defeat and impact > 0.0:
		var extent := Vector2.ONE * r * 3.58
		var defeat_rect := Rect2(center + Vector2(0, 4 * (1.0 - impact)) - extent / 2, extent)
		if not draw_pose(faded_role, Pose.DEFEAT, effect_frame(), defeat_rect, Color(1, 1, 1, impact * 0.8)):
			draw_circle(center, r * impact, Color(effect_color, impact * 0.65), false, 2, true)
	if shot_progress >= 0.0:
		var shot_origin = size * 0.5
		var direction = shot_end.normalized()
		var tip = shot_origin + shot_end * shot_progress
		draw_line(tip - direction * 14, tip, Color("#ffe1a0"), 2, true)
		draw_circle(tip, 2.5, Color("#fff0c4"), true, -1, true)

func draw_missing_role(center: Vector2, r: float, fill: Color) -> void:
	if role == "warden":
		var shield = PackedVector2Array([
			center + Vector2(-r * .62, -r * .58), center + Vector2(r * .62, -r * .58),
			center + Vector2(r * .50, r * .28), center + Vector2(0, r * .83),
			center + Vector2(-r * .50, r * .28),
		])
		draw_colored_polygon(shield, fill)
		draw_line(center + Vector2(0, -r * .4), center + Vector2(0, r * .48), Color("#263136"), 2, true)
	else:
		draw_colored_polygon(PackedVector2Array([center+Vector2(-r*.65,r*.21),center+Vector2(0,-r*.8),center+Vector2(r*.65,r*.21),center+Vector2(0,r*.72)]),fill)
		draw_line(center+Vector2(-r*.38,0),center+Vector2(r*.35,0),Color("#263136"),3,true)

func effect_frame() -> int:
	return mini(POSE_FRAMES - 1, int((1.0 - impact) * POSE_FRAMES))

func draw_pose(kind: String, pose: Pose, frame: int, rect: Rect2, tint: Color) -> bool:
	var sheet := atlas(kind)
	if sheet:
		var sprite_team := faded_team if pose == Pose.DEFEAT else int(team)
		var flip := -1.0 if sprite_team == 0 else 1.0
		draw_set_transform(rect.get_center(), 0.0, Vector2(flip, 1.0))
		draw_texture_rect_region(sheet, Rect2(-rect.size / 2, rect.size), frame_rect(pose, frame), tint)
		draw_set_transform(Vector2.ZERO)
		return true
	var fallback := portrait(kind)
	if fallback:
		draw_texture_rect(fallback, rect, false, tint)
	return fallback != null

func _style(bg):
	var s=StyleBoxFlat.new()
	s.bg_color=bg
	s.set_corner_radius_all(4)
	return s

func stack_badge(glyph: String, center: Vector2, tone: Color) -> void:
	draw_circle(center, 7, Color("#14252c"), true, -1, true)
	draw_string(ThemeDB.fallback_font, center + Vector2(-7, 4), glyph, HORIZONTAL_ALIGNMENT_CENTER, 14, 11, tone)

var impact: float = 0.0
var effect_color := Color.WHITE
var effect_damage := 0
var effect_defeat := false
var motion_offset := Vector2.ZERO
var shot_end := Vector2.ZERO
var shot_progress := -1.0
var faded_role := ""
var faded_team := 0
var strike_motion: Tween

func animate_move_from(origin: Control) -> void:
	motion_offset = origin.global_position - global_position
	moving = true
	pose_time = 0.0
	var tween = create_tween().set_speed_scale(speed).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_method(_set_motion, motion_offset, Vector2.ZERO, 0.22)
	tween.tween_callback(func(): moving = false)

func _set_motion(value: Vector2) -> void:
	motion_offset = value
	queue_redraw()

func pulse(tone: Color, damage: int = 0, defeated: bool = false, defeated_role: String = "", defeated_team: int = 0) -> void:
	effect_color = tone
	effect_damage = damage
	effect_defeat = defeated
	faded_role = defeated_role
	faded_team = defeated_team
	var tween = create_tween().set_speed_scale(speed)
	tween.tween_method(_set_pulse, 1.0, 0.0, 0.42)

func _set_pulse(value: float) -> void:
	impact = value
	queue_redraw()


func animate_attack(target: Control, ranged: bool) -> void:
	var vector = target.global_position - global_position
	var reach: float = MOTION.get(role, MOTION.spear)[2]
	if ranged:
		shot_end = vector
		var flight = create_tween().set_speed_scale(speed)
		flight.tween_method(_set_shot, 0.0, 1.0, 0.22)
		flight.tween_callback(_set_shot.bind(-1.0))
	if strike_motion and strike_motion.is_running():
		strike_motion.kill()
	var offset := vector.normalized() * (reach if not ranged else -reach * .45)
	attacking = true
	pose_time = 0.0
	strike_motion = create_tween().set_speed_scale(speed)
	strike_motion.tween_method(_set_motion, Vector2.ZERO, offset, 0.10)
	strike_motion.tween_method(_set_motion, offset, Vector2.ZERO, 0.14)
	strike_motion.tween_callback(func(): attacking = false)

func _set_shot(value: float) -> void:
	shot_progress = value
	queue_redraw()

static func present_event(tiles: Dictionary, entry: Dictionary) -> void:
	var target_cell := int(entry.get("target_cell", -1))
	match entry.get("action", ""):
		"move":
			if tiles.has(int(entry.from)) and tiles.has(int(entry.to)):
				tiles[int(entry.to)].animate_move_from(tiles[int(entry.from)])
		"attack", "counter", "poison", "spell", "break", "siege":
			var actor_cell := int(entry.get("actor_cell", -1))
			if tiles.has(actor_cell):
				tiles[actor_cell].pulse(Color("#f4c779"))
				if entry.action in ["attack", "counter", "siege"] and tiles.has(target_cell):
					tiles[actor_cell].animate_attack(tiles[target_cell], Battle.distance(actor_cell, target_cell) > 1)
			if tiles.has(target_cell):
				tiles[target_cell].pulse(Color("#f6a280"), int(entry.get("damage", 0)),
					entry.get("hp", 1) == 0, str(entry.get("target_type", "")), int(entry.get("target_team", 0)))
