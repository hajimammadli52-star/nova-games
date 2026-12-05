extends SceneTree
const Room = preload("res://net/room.gd")

func _initialize():
	var room = Room.new("deadline",["captain","ranger"],123,0)
	if room.timeout(59999) or not room.timeout(60000):
		quit(1)
		return
	if room.state.revision != 1 or room.state.events.back().action != "defend" or room.timeout(60001):
		quit(1)
		return
	print("PASS: timed-out turn applies exactly one defence")
	quit()
