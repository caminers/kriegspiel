extends SceneTree
## Staged fights from the record of how guns were defended and taken in 1866: a battery that
## sees infantry coming, one whose way out is cut, one with an escort, one with troops near but
## not with it (see research/guns-defended-and-taken-1866.md and docs/design/combat-rules.md).
## Each is run 20 times.
##   godot --headless --path . --script res://tests/gun_episodes.gd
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
	u.guns = int(u.info["guns"]); u.guns_left = 0; u.guns_taken = 0; u.limbered = false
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
	var pb = _unit("6th Brigade", "prussia")
	var au = _unit("Brigade Fragnern", "austria")
	var ab = _unit("8-pounder Battery 10", "austria")
	var pg = _unit("Corps reserve artillery", "prussia")

	# name, attacker, battery, second attacker behind the guns, friend of the guns and how far off
	var bn := 900                                       # a Prussian battalion's worth of the brigade
	var cases := [
		["0. Battery of 8 sees one battalion coming over open ground (record: it goes, leaving none to two guns)", pa, ab, null, null, 0.0],
		["1. Battery of 8 sees a brigade coming over open ground (record: it goes, leaving none to two guns)", pa, ab, null, null, 0.0],
		["2. The same with a second brigade across its way out (record: seven or eight of eight)", pa, ab, pb, null, 0.0],
		["3. The same with a brigade of its own standing 100 m beside it (record: guns were safe with their infantry)", pa, ab, null, au, 1.0],
		["4. The same with a brigade of its own halted 300 m behind (record: no gun line was saved by troops near it)", pa, ab, null, au, 3.0],
		["5. A Prussian battery of %d and an Austrian brigade (the same rule for both sides)" % int(pg.info["guns"]), au, pg, null, null, 0.0],
	]
	for c in cases:
		var a = c[1]
		var g = c[2]
		var gone := 0; var kept := 0.0; var lost_all := 0; var la := 0.0
		var total: int = int(g.info["guns"])
		for i in RUNS:
			var units: Array = [a, g]
			for spare in [pa, pb, au, ab, pg]:          # out of the way: the march stop looks at every counter
				if spare != a and spare != g:
					_fresh(spare, Vector2(40.0, 40.0), 0.0)
			_fresh(g, open + Vector2(12.0, 0.0), 270.0)
			_fresh(a, open, 90.0)
			var whole: int = a.men_start
			if c[0].begins_with("0."):
				a.men = bn
				a.men_start = bn
			if c[3] != null:
				_fresh(c[3], g.center + Vector2(3.0 + c[3].depth * 0.5, 0.0), 270.0)
				units.append(c[3])
			if c[4] != null:
				var f = c[4]
				if float(c[5]) <= 1.5:
					_fresh(f, g.center + Vector2(0.0, float(c[5]) + (f.frontage + g.frontage) * 0.5), 270.0)
				else:
					_fresh(f, g.center + Vector2(float(c[5]) + f.depth * 0.5, 0.0), 270.0)
				units.append(f)
			cb.seed_value = 1200 + i
			a.stance = "attack"; a.order_march(g.center)
			_run(units, 14, false)
			if g.guns >= total - 2 and g.guns > 0:
				gone += 1
			if g.guns <= 1:
				lost_all += 1
			kept += g.guns
			la += _pct(a)
			a.men_start = whole
		print("%s: kept all but two or fewer %d of %d, lost all or all but one %d, guns kept %.1f of %d, attacker lost %.1f%%" % [
			c[0], gone, RUNS, lost_all, kept / RUNS, total, la / RUNS])
	for u in [pa, pb, au, ab, pg]:
		_fresh(u, u.center, u.bearing)
	quit()
	return true
