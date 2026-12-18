extends SceneTree
## Staged fights from the record of Chlum and Rosberitz: a gun line, a flank attack that is seen
## coming, and a village entered from one side and from two (see
## research/chlum-and-prisoners-1866.md and docs/design/combat-rules.md). Each is run 20 times.
##   godot --headless --path . --script res://tests/chlum_episodes.gd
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
	u.withdrawing = false; u.via = null; u.gun_damage = 0.0; u.intermixed = false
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


## Where a named village or wood lies on the map, in world units.
func _place(place_name: String) -> Vector2:
	for p in game.scenario["places"] + game.scenario["woods"]:
		if p["name"] == place_name:
			return Vector2(float(p["at"][0]) * 10.0, game.terrain.size.y - float(p["at"][1]) * 10.0)
	push_error("no place called " + place_name)
	return Vector2.ZERO



func _process(_d: float) -> bool:
	frame += 1
	if frame < 3:
		return false
	cb = game.combat
	cb.reactions = null
	var open := Vector2(250.0, 215.0)
	var pa = _unit("5th Brigade", "prussia")
	var pb = _unit("6th Brigade", "prussia")
	var au = _unit("Brigade Fragnern", "austria")
	var guns = _unit("Artillery Reserve", "saxony")

	# 1. A brigade ordered to attack a line of guns with no infantry by it. Record: the 1st
	#    Guard Division took 55 guns between Chlum and Nedelist, one battalion 15 at Nedelist.
	var went := 0; var took := 0; var lost1 := 0.0
	var had: int = guns.guns
	for i in RUNS:
		_fresh(pa, open, 90.0); _fresh(guns, open + Vector2(12.0, 0.0), 270.0)
		guns.guns = had
		cb.seed_value = 800 + i
		pa.stance = "attack"; pa.order_march(guns.center)
		_run([pa, guns], 12, false)
		if pa.close_mind.is_empty() or bool(pa.close_mind.get("go", true)):
			went += 1
		if guns.morale_state >= 2 or guns.guns < had:
			took += 1
		lost1 += _pct(pa)
	guns.guns = had
	print("1. Brigade ordered to attack a gun line with no infantry by it (record: the guns were taken): went in %d of %d, guns driven off or taken %d, brigade lost %.1f%%" % [went, RUNS, took, lost1 / RUNS])

	# 2. A close-order brigade attacks an open-order brigade from its flank over 400 m of open
	#    ground. Record: Fleischhacker's brigade came on the rear of the Guard and was charged
	#    in flank itself; Prussian battalions wheeled to meet each threat.
	for pair in [[au, pa, "Austrian brigade on the flank of a Prussian (open order) brigade that sees it"], [pa, au, "Prussian brigade on the flank of an Austrian (close order) brigade"]]:
		var a = pair[0]
		var d = pair[1]
		var won := 0; var la := 0.0; var ld := 0.0
		for i in RUNS:
			_fresh(d, open, 0.0)                        # facing north
			_fresh(a, open + Vector2(4.0 + (a.depth + d.frontage) * 0.5, 0.0), 270.0)
			cb.seed_value = 900 + i
			a.stance = "attack"; a.order_march(d.center)
			for p in 10:
				d.bearing = 0.0                         # held to its front: it is the rule that turns it or not
				_run([a, d], 1, false)
				if d.morale_state >= 2 or a.morale_state >= 2:
					break
			if d.morale_state >= 2 and a.morale_state < 2:
				won += 1
			la += _pct(a); ld += _pct(d)
		print("2. %s: attack succeeds %d of %d, attacker lost %.1f%%, defender %.1f%%" % [pair[2], won, RUNS, la / RUNS, ld / RUNS])

	# 3. A village held by a brigade, attacked by two brigades from one side, then from two.
	#    Record: Rosberitz entered "on all sides, whereupon the greater part of its defenders
	#    laid down their arms", about 3,000; Problus, stormed from one side, 300.
	var village := _place("Problus")
	for two in [false, true]:
		var taken := 0; var pris := 0.0
		for i in RUNS:
			_fresh(au, village, 270.0)
			_fresh(pa, village + Vector2(-5.0 - (pa.depth + au.depth) * 0.5, -1.5), 90.0)
			if two:
				_fresh(pb, village + Vector2(5.0 + (pb.depth + au.depth) * 0.5, 1.5), 270.0)
			else:
				_fresh(pb, village + Vector2(-5.0 - (pb.depth + au.depth) * 0.5, 1.5), 90.0)
			cb.seed_value = 1000 + i
			for x in [pa, pb]:
				x.stance = "attack"; x.order_march(village)
			_run([pa, pb, au], 20)
			if au.morale_state >= 2:
				taken += 1
			pris += 100.0 * float(au.prisoners) / float(au.men_start)
		print("3. Village held by a brigade, two brigades attack from %s (record: %s): taken %d of %d, %.0f%% of the garrison made prisoner" % [
			"two sides" if two else "one side", "\"the greater part\" laid down their arms" if two else "few prisoners", taken, RUNS, pris / RUNS])
	# 4. A brigade goes on against a battalion in a village, fresh, and mixed up by a fight it
	#    has just won. Record: the battalions that took the guns at Chlum carried the village
	#    "at the very first onset".
	var whole: int = au.men_start
	for mixed in [false, true]:
		var taken4 := 0; var lost4 := 0.0
		for i in RUNS:
			_fresh(pb, Vector2(40.0, 40.0), 0.0)
			_fresh(au, village, 270.0)
			au.men = 1000; au.men_start = 1000
			_fresh(pa, village + Vector2(-5.0 - (pa.depth + au.depth) * 0.5, 0.0), 90.0)
			pa.disordered = mixed; pa.intermixed = mixed
			cb.seed_value = 1100 + i
			pa.stance = "attack"; pa.order_march(village)
			_run([pa, au], 20)
			if au.morale_state >= 2 and pa.morale_state < 2:
				taken4 += 1
			lost4 += _pct(pa)
			au.men_start = whole
		print("4. Brigade against one battalion in a village, %s (record: carried at the first onset): taken %d of %d, brigade lost %.1f%%" % [
			"mixed up by a fight it has just won" if mixed else "fresh", taken4, RUNS, lost4 / RUNS])
	_fresh(au, village, 270.0)
	quit()
	return true
