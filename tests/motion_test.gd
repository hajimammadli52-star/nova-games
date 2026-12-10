extends SceneTree

const Battle = preload("res://battle.gd")
const BoardTile = preload("res://tile.gd")
var game
var captures := OS.get_environment("NOVA_MOTION_CAPTURE")
var frame_number := 0

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	change_scene_to_file("res://main.tscn")
	await scene_changed
	game = current_scene
	game.store.create_profile("Araz")
	game.store.confirm_army()
	var ranged: Dictionary = stage(
		[{"type":"archer","count":4,"cell":20},{"type":"spear","count":8,"cell":50}],
		[{"type":"bandit","count":5,"cell":55}])
	await process_frame
	await record(.30)
	command_at(55)
	var attacker = game.tile_nodes[20]
	var defender = game.tile_nodes[55]
	var saved: Dictionary = game.store.state.battle.duplicate(true)
	if not check(saved.units[0].shots == ranged.units[0].shots - 1,"The shot saves before its effect"):
		return
	var flying := false
	var visible_over_tiles := false
	var early_reaction := false
	var finish := Time.get_ticks_msec() + 640
	while Time.get_ticks_msec() < finish:
		await rendered_frame()
		if attacker.shot_progress >= 0.0:
			flying = true
			visible_over_tiles = attacker.z_index > defender.z_index
			early_reaction = early_reaction or (defender.impact > 0.0 and attacker.shot_progress < .90)
	if not check(flying and visible_over_tiles and not early_reaction and defender.effect_damage > 0
			and game.store.state.battle == saved,"The projectile reaches its target before the hit appears"):
		return

	stage([{"type":"spear","count":4,"cell":24},{"type":"spear","count":2,"cell":50}],
		[{"type":"bandit","count":6,"cell":25}])
	await process_frame
	await record(.28)
	command_at(25)
	attacker = game.tile_nodes[24]
	defender = game.tile_nodes[25]
	var events: Array = game.store.state.battle.events
	if not check(events[-2].action == "attack" and events[-1].action == "counter","Melee retains both events"):
		return
	finish = Time.get_ticks_msec() + 490
	var first_seen := false
	var second_seen := false
	while Time.get_ticks_msec() < finish:
		await rendered_frame()
		if defender.effect_damage > 0:
			first_seen = true
		if attacker.effect_damage > 0:
			second_seen = first_seen
			break
	if not check(first_seen and second_seen,"The retaliation effect follows the attack impact"):
		return
	await record(.22)

	stage([{"type":"spear","count":6,"cell":20},{"type":"spear","count":2,"cell":50}],
		[{"type":"bandit","count":4,"cell":29}],{"blocks":[21]})
	await process_frame
	await record(.25)
	command_at(22)
	var walker = game.tile_nodes[22]
	var movement: Dictionary = game.store.state.battle.events.back()
	if not check(movement.route == [10,11,12,22],"The saved move contains the route around the obstacle"):
		return
	finish = Time.get_ticks_msec() + 390
	var detoured := false
	while Time.get_ticks_msec() < finish:
		await rendered_frame()
		detoured = detoured or walker.motion_offset.y < -15
	if not check(detoured and walker.motion_offset.is_zero_approx(),"The walker visibly follows the detour and reaches its destination"):
		return
	BoardTile.present_event(game.tile_nodes,{"action":"move","from":20,"to":22})
	if not check(walker.moving and walker.motion_offset.x < -20,"Old movement records still animate without waypoints"):
		return
	stage([{"type":"spear","count":4,"cell":20},{"type":"spear","count":2,"cell":50}],
		[{"type":"bandit","count":6,"cell":23}],{"blocks":[21]})
	await process_frame
	game.tile_nodes[23].pressed.emit()
	if not check(game.tile_nodes[13].target_action == "approach" and game.tile_nodes[10].route_step == 1
			and "get və vur" in game.notice and game.store.state.battle.activations == 0,
			"First touch shows a numbered approach without committing the turn"):
		return
	if not captures.is_empty():
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(captures.path_join("approach-preview.png"))
	await record(.28)
	game.tile_nodes[23].pressed.emit()
	var approacher = game.tile_nodes[13]
	var rival = game.tile_nodes[23]
	if not check(game.store.state.battle.activations == 1 and game.store.state.battle.units[0].cell == 13,
			"Second touch approaches and attacks in the same turn"):
		return
	finish = Time.get_ticks_msec() + 780
	var approach_seen := false
	var hit_after_walk := false
	while Time.get_ticks_msec() < finish:
		await rendered_frame()
		approach_seen = approach_seen or approacher.moving
		if rival.effect_damage > 0:
			hit_after_walk = approach_seen and not approacher.moving
			break
	if not check(hit_after_walk,"The approach animation finishes before the first strike lands"):
		return
	await record(.30)
	await create_timer(.42).timeout
	print("PASS projectile, retaliation, detour and one-turn melee approach")
	quit()

func stage(allies: Array, rivals: Array, options: Dictionary = {}) -> Dictionary:
	var battle := Battle.create(allies,rivals,42,options)
	battle.node_id = "hunt"
	battle.phase = "active"
	Battle.start_replay(battle)
	game.store.persist_battle(battle)
	game.page = "battle"
	game.render()
	return battle

func command_at(cell: int) -> void:
	game.tile_nodes[cell].pressed.emit()
	game.tile_nodes[cell].pressed.emit()

func record(seconds: float) -> void:
	if captures.is_empty():
		return
	var finish := Time.get_ticks_msec() + int(seconds * 1000)
	while Time.get_ticks_msec() < finish:
		await rendered_frame()

func rendered_frame() -> void:
	if captures.is_empty():
		await process_frame
	else:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(captures.path_join("%04d.png" % frame_number))
		frame_number += 1

func check(ok: bool, description: String) -> bool:
	if not ok:
		printerr(description)
		quit(1)
	return ok
