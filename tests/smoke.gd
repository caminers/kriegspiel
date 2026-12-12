extends SceneTree
## Headless smoke test: loads the battle, sends every Prussian formation at the nearest
## enemy in umpire mode and runs two hours of game time, so script errors show up.
##   godot --headless --path . --script res://tests/smoke.gd

var game = null
var frame := 0


func _initialize() -> void:
	game = load("res://main.tscn").instantiate()
	root.add_child(game)


func _process(_delta: float) -> bool:
	frame += 1
	if frame < 3:
		return false
	game.umpire_mode = true
	for c in game.counters:
		if c.kind == "hq" or c.info["side"] != "prussia":
			continue
		var e = game.combat.nearest_enemy(c, game.counters)
		if e != null:
			c.stance = "attack"
			c.order_march(e.center)
	game.paused = false
	game.rate_index = 3
	for i in 240:
		game._process(0.1)
	var lost := {}
	for c in game.counters:
		if c.kind != "hq":
			var side: String = c.info["side"]
			lost[side] = int(lost.get(side, 0)) + c.men_start - c.men
	print("Losses after two hours: ", lost)
	print("Reports logged: ", game.messages.size())
	return true
