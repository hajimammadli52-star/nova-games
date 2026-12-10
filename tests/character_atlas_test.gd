extends SceneTree

const Units = preload("res://data/units.json")
const Tile = preload("res://tile.gd")

func _initialize() -> void:
	call_deferred("verify")

func verify() -> void:
	var checked := 0
	for kind in Units.data:
		var sheet := Tile.atlas(kind)
		if sheet == null or Tile.portrait(kind) is not AtlasTexture:
			fail("Missing model or portrait for " + kind)
			return
		var image := sheet.get_image()
		if image.get_size() != Vector2i(Tile.SPRITE_SIZE * Tile.POSE_FRAMES, Tile.SPRITE_SIZE * Tile.Pose.size()):
			fail("Unexpected atlas dimensions for " + kind)
			return
		for pose in Tile.Pose.values():
			var frames := {}
			for frame in Tile.POSE_FRAMES:
				var sprite := image.get_region(Rect2i(Tile.frame_rect(pose, frame)))
				var bounds := sprite.get_used_rect()
				if bounds.size.x < 12 or bounds.size.y < 20 						or not Rect2i(2, 2, 140, 140).encloses(bounds):
					fail("Empty frame or animation crossing the atlas cell for %s at %s/%s" % [kind, pose, frame])
					return
				frames[hash(sprite.get_data())] = true
				checked += 1
			if frames.size() != Tile.POSE_FRAMES:
				fail("Animation frames repeat for %s at pose %s" % [kind, pose])
				return
	print("PASS ", checked, " character frames, all playable unit portraits and transparent padding")
	quit()

func fail(reason: String) -> void:
	printerr(reason)
	quit(1)
