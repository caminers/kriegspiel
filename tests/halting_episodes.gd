extends SceneTree
## Staged approaches, to see where troops halt in front of an enemy (see
## research/halting-distances-1866-1870.md and docs/design/combat-rules.md). Each is run 20 times.
##   godot --headless --path . --script res://tests/halting_episodes.gd
var game = null
var frame := 0
var cb = null
const RUNS := 20


func _initialize() -> void:
	game = load("res://main.tscn").instantiate()
	root.add_child(game)


func _unit(name: String, side: String):
	for c in game.counters:
		if c.info["name"] == name and c.info["side"] == side:
			return c
	push_error("no unit %s" % name)
	return null


func _fresh(u, at: Vector2, bearing: float) -> void:
	u.men = u.men_start; u.morale_state = 0; u.disordered = false; u.blocked = false; u.in_melee = false
	u.lost_pulse = 0; u.fatigue = 0.0; u.rounds = u.rounds_full; u.shells = u.shells_full
	u.reserve_rounds = 0.0; u.reserve_shells = 0.0
	u.prisoners = 0; u.missing = 0; u.strays = 0; u.routs = 0; u.quiet = 0; u.close_mind = {}
	u.withdrawing = false; u.via = null; u.gun_damage = 0.0
	if "fire_run" in u:
		u.fire_run = 0
	u.stance = "advance"; u.center = at; u.bearing = bearing; u.halt()


func _run(units: Array, pulses: int, stop_on_break: bool = true) -> int:
	for p in pulses:
		for s in 9:
			for u in units:
				u.advance(20.0)
			game._check_contacts()
		cb.resolve(units)
		cb.events.clear()
		if stop_on_break:
			for u in units:
				if u.morale_state >= 2:
					return p + 1
	return pulses


func _pct(u) -> float:
	return 100.0 * float(u.men_start - u.men) / float(u.men_start)


func _process(_d: float) -> bool:
	frame += 1
	if frame < 3:
		return false
	cb = game.combat
	cb.reactions = null
	var open := Vector2(250.0, 215.0)
	var pa = _unit("5th Brigade", "prussia")
	var au = _unit("Brigade Fragnern", "austria")

	# 1. Ordered to advance on an enemy in the open, not to storm him: where does it stop?
	var stop_p := 0.0
	var stop_a := 0.0
	for i in RUNS:
		_fresh(pa, open, 90.0); _fresh(au, open + Vector2(12.0, 0.0), 270.0)
		cb.seed_value = 500 + i
		pa.order_march(au.center)
		_run([pa, au], 6, false)
		stop_p += cb.gap(pa, au) * 100.0
		_fresh(pa, open, 90.0); _fresh(au, open + Vector2(12.0, 0.0), 270.0)
		au.order_march(pa.center)
		_run([pa, au], 6, false)
		stop_a += cb.gap(pa, au) * 100.0
	print("1. Advancing on an enemy in the open without orders to storm (record: halted at 150 to 375 m): Prussian brigade stops at %d m, Austrian at %d m" % [roundi(stop_p / RUNS), roundi(stop_a / RUNS)])

	# 2. Ordered to attack an enemy stronger than itself: storm, or stand off and fire? After
	# half an hour, how far off are those that did not go in, and is anyone inside 75 m?
	for pair in [[au, pa, "Austrian brigade against a stronger Prussian one"], [pa, au, "Prussian brigade against a weaker Austrian one"]]:
		var a = pair[0]
		var d = pair[1]
		var stood := 0
		var stood_gap := 0.0
		var inside := 0
		var lost_a := 0.0
		var lost_d := 0.0
		for i in RUNS:
			_fresh(a, open, 90.0); _fresh(d, open + Vector2(12.0, 0.0), 270.0)
			cb.seed_value = 600 + i
			a.stance = "attack"
			a.order_march(d.center)
			var near := false
			for p in 10:
				_run([a, d], 1, false)
				if a.morale_state < 2 and d.morale_state < 2 and not a.in_melee and not cb._moving(a) and not cb._moving(d) and cb.gap(a, d) < cb.CLOSE_QUARTERS:
					near = true
			if near:
				inside += 1
			if a.morale_state < 2 and d.morale_state < 2:
				stood += 1
				stood_gap += cb.gap(a, d) * 100.0
			lost_a += _pct(a); lost_d += _pct(d)
		print("2. %s, 30 min: both still facing each other in %d of %d, then %d m apart; halted inside 75 m at the end of a pulse in %d runs; attacker lost %.1f%%, defender %.1f%%" % [
			pair[2], stood, RUNS, roundi(stood_gap / maxi(1, stood)), inside, lost_a / RUNS, lost_d / RUNS])

	# 3. Two halted brigades find themselves 50 m apart in the open (mist, a crest): one pulse.
	var apart := 0.0
	var gave := {}
	for i in RUNS:
		_fresh(pa, open, 90.0)
		_fresh(au, open + Vector2(0.5 + (pa.depth + au.depth) * 0.5, 0.0), 270.0)
		cb.seed_value = 700 + i
		_run([pa, au], 4, false)
		apart += cb.gap(pa, au) * 100.0
	print("3. Two halted brigades 50 m apart in the open, twelve minutes later (record: nobody stays inside 100 paces): %d m apart" % roundi(apart / RUNS))
	quit()
	return true
