extends SceneTree
## Headless smoke test: loads the battle, sends every Prussian formation at the nearest
## enemy in umpire mode and runs two hours of game time, so script errors show up.
##   godot --headless --path . --script res://tests/smoke.gd

var game = null
var frame := 0


func _initialize() -> void:
	game = load("res://main.tscn").instantiate()
	root.add_child(game)


## Where a named village or wood lies on the map, in world units.
func _place(place_name: String) -> Vector2:
	for p in game.scenario["places"] + game.scenario["woods"]:
		if p["name"] == place_name:
			return Vector2(float(p["at"][0]) * 10.0, game.terrain.size.y - float(p["at"][1]) * 10.0)
	push_error("no place called " + place_name)
	return Vector2.ZERO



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
	# Exercise the screens and buttons that only run when a player touches them.
	game.umpire_mode = false
	for c in game.counters:
		if c.kind == "infantry" and c.info["side"] == "prussia" and c.morale_state == 0:
			game._select(c)
			break
	game._update_hud()
	game._open_order_panel("Attack Chlum so that the enemy centre is broken.")
	print(game.order_readback.text)
	game._staff_estimate()
	print(game.order_estimate.text)
	game._insert_from_map(_place("Sadowa"))
	game._right_click(Vector2(400, 300), false)
	game._send_order()
	# Several real orders by courier, so that delivery, the dice and execution all run.
	var sent := 0
	for c in game.counters:
		if c.kind == "infantry" and c.info["side"] == "prussia" and c.morale_state == 0 and sent < 8:
			game._select(c)
			game._open_order_panel(["Attack Chlum by way of Lipa. Keep one battalion in reserve. Do not go beyond Rosberitz.",
				"Support Fransecky.", "Hold your present position.", "Attack the enemy to your front as you see fit."][sent % 4])
			game._send_order()
			sent += 1
	game._recall_courier()
	for i in 200:
		game._process(0.1)
	print("Orders being carried out: ", game.missions.size(), "   questions waiting: ", game.queries.size())
	var brigade = game.selected
	game._toggle_breakdown()
	game._update_hud()
	for i in 20:
		game._process(0.1)
	game._select(brigade.sub_counters[0])
	game._toggle_breakdown()
	game._update_hud()
	for c in game.counters:
		game._select(c)
		game._update_hud()
	print(game.hud.text.split("\n").slice(2, 12))
	var lost := {}
	for c in game.counters:
		if c.kind != "hq":
			var side: String = c.info["side"]
			lost[side] = int(lost.get(side, 0)) + c.men_start - c.men
	print("Losses after two hours: ", lost)
	print("Reports logged: ", game.messages.size())
	return true
