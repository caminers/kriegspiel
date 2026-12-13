extends SceneTree
## Staged 1866 episodes: one brigade assaults another standing brigade, 200 times with different
## dice, to compare loss ratio and success rate with the record (see docs/design/combat-rules.md).
##   godot --headless --path . --script res://tests/assault_episodes.gd
var game = null
var frame := 0
func _initialize() -> void:
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
func _unit(name: String, side: String):
	for c in game.counters:
		if c.info["name"] == name and c.info["side"] == side:
			return c
	return null
func _fresh(u) -> void:
	u.men = u.men_start; u.morale_state = 0; u.disordered = false; u.blocked = false; u.in_melee = false
	u.lost_pulse = 0; u.fatigue = 0.0; u.rounds = u.rounds_full; u.prisoners = 0; u.missing = 0; u.strays = 0; u.routs = 0
	u.stance = "advance"; u.halt()
func _process(_d: float) -> bool:
	frame += 1
	if frame < 3: return false
	var cb = game.combat
	cb.reactions = null
	var spot := Vector2(250.0, 215.0)
	for pair in [["Brigade Fragnern", "austria", "5th Brigade", "prussia"], ["5th Brigade", "prussia", "Brigade Fragnern", "austria"]]:
		var a = _unit(pair[0], pair[1]); var d = _unit(pair[2], pair[3])
		if a == null: a = _unit("Brigade Thom", "austria")
		if d == null: d = _unit("Brigade Thom", "austria")
		var la := 0; var ld := 0; var won := 0; var n := 200
		for i in n:
			_fresh(a); _fresh(d)
			d.center = spot; d.bearing = 270.0
			a.center = spot + d.forward() * (5.0 + (minf(a.frontage, a.depth) + minf(d.frontage, d.depth)) * 0.5)
			a.bearing = 90.0
			a.stance = "attack"; a.order_march(d.center)
			cb.seed_value = 1000 + i
			for p in 12:
				for s in 9:
					a.advance(20.0); d.advance(20.0)
					game._check_contacts()
				cb.resolve([a, d])
				cb.events.clear()
				if a.morale_state >= 2 or d.morale_state >= 2: break
			if d.morale_state >= 2 and a.morale_state < 2: won += 1
			la += a.men_start - a.men; ld += d.men_start - d.men
		print("%s (%d) assaults %s (%d): attacker loses %d, defender %d, ratio %.1f, attack succeeds %d%%" % [a.info["name"], a.men_start, d.info["name"], d.men_start, la / n, ld / n, float(la) / maxf(1.0, ld), won * 100 / n])
	return true
