extends SceneTree
## Headless checks of local initiative (scripts/reactions.gd): one staged situation per rule,
## in the empty south-east corner of the map. Prints what happened; ends with FAILURES: n.
##   godot --headless --path . --script res://tests/reactions_checks.gd

var game = null
var frame := 0
var failures := 0


func _initialize() -> void:
	game = load("res://main.tscn").instantiate()
	root.add_child(game)


func _unit(name: String, side: String):
	for c in game.counters:
		if c.info["name"] == name and c.info["side"] == side:
			return c
	push_error("no unit %s" % name)
	return null


func _check(ok: bool, what: String) -> void:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		failures += 1


func _pulse(times: int = 1) -> Array:
	var out: Array = []
	for i in times:
		for step in 9:                                  # march and check contacts every 20 s, as the game does
			for c in game.counters:
				if c.active:
					c.advance(20.0)
			game._check_contacts()
		game.combat.resolve(game.counters)
		for e in game.combat.events:
			if not out.has(e["text"]):
				out.append(e["text"])
		game.combat.events.clear()
	return out


func _show(lines: Array) -> void:
	for l in lines:
		print("      ", l)


func _said(lines: Array, words: String) -> bool:
	for l in lines:
		if str(l).contains(words):
			return true
	return false


func _fresh(u) -> void:
	u.men = u.men_start
	u.morale_state = 0
	u.disordered = false
	u.blocked = false
	u.in_melee = false
	u.lost_pulse = 0
	u.fatigue = 0.0
	u.rounds = u.rounds_full
	u.stance = "advance"
	u.halt()
	game.combat.reactions.note_order([u], "advance", 5)


## `d` halted at the spot facing west; `a` in front of it at the given distance, facing it.
func _stage(a, d, metres: float, spot: Vector2) -> void:
	_fresh(a)
	_fresh(d)
	d.center = spot
	d.bearing = 270.0
	a.center = spot + d.forward() * (metres / 100.0 + (minf(a.frontage, a.depth) + minf(d.frontage, d.depth)) * 0.5)
	a.bearing = 90.0


func _park(u, where: Vector2) -> void:
	_fresh(u)
	u.center = where


func _process(_delta: float) -> bool:
	frame += 1
	if frame < 3:
		return false
	var cb = game.combat
	var rx = cb.reactions
	var size: Vector2 = game.terrain.size
	var spot := Vector2(250.0, 215.0)
	var far := Vector2(20.0, 20.0)                      # the opposite corner, out of everyone's way
	var p = _unit("13th Brigade", "prussia")
	var p2 = _unit("14th Brigade", "prussia")
	var a = _unit("Brigade Württemberg", "austria")
	var a2 = _unit("Brigade Thom", "austria")

	print("A brigade behind a crest sees down the slope from its forward edge")
	var home: Vector2 = a.center
	var down: Vector2 = home + (p.center - home).normalized() * 9.0
	var keep: Vector2 = p.center
	p.center = down
	cb._los_cache.clear()
	_check(not cb.line_of_sight(a.center, p.center) and cb.sees(a, p),
		"centre to centre the slope hides the attackers; from the brigade's edge they are in view")
	p.center = keep
	cb._los_cache.clear()

	print("Alarm: a brigade marching at the line is reported")
	_stage(p, a, 900.0, spot)
	p.stance = "advance"
	p.order_march(a.center)
	var said := _pulse(2)
	_show(said)
	_check(_said(said, "standing to arms"), "the brigadier reported the enemy coming on")

	print("Numbers count: a battalion charging a steady brigade does not stampede it")
	_park(p2, far)
	game._select(p2)
	game._break_down(p2)
	var bn = p2.sub_counters[0]
	var gave := 0
	for i in 60:
		_stage(bn, a, 100.0, spot)
		cb.pulse += 1
		cb.events.clear()
		cb._assault(bn, a)
		if a.morale_state >= cb.RETREATING:
			gave += 1
	cb.events.clear()
	print("      the brigade gave way in %d of 60 assaults by one battalion" % gave)
	_check(gave <= 6, "a brigade gives way to a single battalion no more than one time in ten")
	_park(bn, far)

	print("Counter-charge: the enemy halts 100 m off to shoot it out")
	_stage(p, a, 100.0, spot)
	p.stance = "advance"
	p.blocked = true
	p.has_order = true
	p.order_target = a.center
	said = _pulse(8)
	_show(said.filter(func(l): return str(l).contains("initiative") or str(l).contains("against")).slice(0, 4))
	_check(_said(said, "with the bayonet"), "the Austrian brigadier went in with the bayonet unasked")
	_park(p, far)
	said = _pulse(8)
	_check(rx.reacting(a) == "" and a.center.distance_to(spot) < 1.0 and not a.has_order,
		"afterwards the brigade went back to its ground (%d m from it)" % int(a.center.distance_to(spot) * 100.0))

	print("Hold at freedom level 1: stay exactly where you are")
	_stage(p, a, 100.0, spot)
	rx.note_order([a], "hold", 1)
	p.stance = "advance"
	p.blocked = true
	p.has_order = true
	p.order_target = a.center
	said = _pulse(8)
	_check(not _said(said, "with the bayonet") and a.center.distance_to(spot) < 0.1,
		"under a strict order to hold, the same brigade stood and fired")

	print("Support: a neighbour 800 m along the line")
	_stage(p, a, 100.0, spot)
	rx.note_order([a], "hold", 1)                       # keeps the pressed brigade in place for the test
	_park(a2, spot + Vector2(0.0, 8.0 + a.frontage))
	a2.bearing = 270.0
	p.stance = "advance"
	p.blocked = true
	p.has_order = true
	p.order_target = a.center
	said = _pulse(12)
	_show(said.filter(func(l): return str(l).contains("support") or str(l).contains("asks for orders")))
	_check(_said(said, "asks for orders") or _said(said, "up to support"),
		"the neighbouring brigadier either moved up or reported and asked for orders")
	var tries := 0
	while not _said(said, "up to support") and tries < 6:     # he thinks again every 15 minutes
		tries += 1
		said.append_array(_pulse(5))
	print("      he moved up after about %d minutes" % ((12 + 5 * tries) * 3))
	_check(_said(said, "up to support"), "sooner or later he moved up")
	_park(p, far)
	_pulse(30)
	print("      afterwards: %s, %d m from its old place" % [
		game.combat.STATE_NAMES[a2.morale_state], int(a2.center.distance_to(spot + Vector2(0.0, 8.0 + a.frontage)) * 100.0)])
	_check(rx.reacting(a2) == "" and a2.center.distance_to(spot + Vector2(0.0, 8.0 + a.frontage)) < 1.0,
		"with the enemy gone he took his brigade back to its place")

	print("Prussian habit: the neighbour marches to the fight sooner")
	var s1 = _unit("5th Brigade", "prussia")
	var s2 = _unit("6th Brigade", "prussia")
	var foe = _unit("Brigade Saffran", "austria")
	_park(a, far + Vector2(20.0, 0.0))
	_park(a2, far + Vector2(40.0, 0.0))
	_stage(foe, s1, 100.0, spot)
	rx.note_order([s1], "hold", 1)
	_park(s2, spot + Vector2(0.0, 8.0 + s1.frontage))
	s2.bearing = 270.0
	foe.stance = "advance"
	foe.blocked = true
	foe.has_order = true
	foe.order_target = s1.center
	said = _pulse(4)
	_show(said.filter(func(l): return str(l).contains("support") or str(l).contains("asks for orders")))
	_check(_said(said, "up to support"), "within 12 minutes the Prussian neighbour moved up")

	print("Another corps: an Austrian brigade 700 m behind reports and asks; a Prussian one marches")
	var guard = _unit("1st Guard Brigade", "prussia")
	_park(s2, far + Vector2(60.0, 0.0))
	_park(guard, spot - s1.forward() * 7.0)
	guard.bearing = 270.0
	var went := false
	said = []
	for i in 6:
		_stage(foe, s1, 100.0, spot)                    # the same fight, kept going
		rx.note_order([s1], "hold", 1)
		foe.stance = "advance"
		foe.blocked = true
		foe.has_order = true
		foe.order_target = s1.center
		said.append_array(_pulse(5))
		went = went or _said(said, "bringing 1st Guard Brigade")
	_show(said.filter(func(l): return str(l).contains("support") or str(l).contains("asks for orders")))
	_check(went, "a Prussian brigade of another corps moved up within 90 minutes")
	_park(s1, far + Vector2(80.0, 0.0))
	_park(guard, far + Vector2(100.0, 0.0))
	_park(foe, far + Vector2(120.0, 0.0))
	var other = _unit("Brigade Knebel", "austria")
	_park(other, far + Vector2(140.0, 0.0))
	went = false
	said = []
	var rear := Vector2.ZERO
	for i in 6:
		_stage(p, a, 100.0, spot)
		rx.note_order([a], "hold", 1)
		if i == 0:
			rear = spot - a.forward() * 7.0
			_park(other, rear)
			other.bearing = 270.0
		p.stance = "advance"
		p.blocked = true
		p.has_order = true
		p.order_target = a.center
		said.append_array(_pulse(5))
		went = went or _said(said, "bringing Brigade Knebel")
	_show(said.filter(func(l): return str(l).contains("Knebel")))
	_check(not went and other.center.distance_to(rear) < 0.1,
		"an Austrian brigade of another corps did not march in 90 minutes")
	_check(_said(said, "asks for orders"), "its commander reported and asked for orders")

	print("A support whose neighbour is out of the fight, in front of the enemy he followed")
	for u in [p, a, other, foe, s1, s2, guard]:
		_park(u, far + Vector2(20.0 * [p, a, other, foe, s1, s2, guard].find(u), 0.0))
	var lone = _unit("31st Brigade", "prussia")             # cut down to a battalion
	var gone_friend = _unit("29th Brigade", "prussia")
	var beside = _unit("28th Brigade", "prussia")
	var lone_men := 950
	_park(beside, far + Vector2(0.0, 30.0))
	_park(gone_friend, far + Vector2(0.0, 60.0))
	for case in ["alone, five to one", "alone, even", "neighbour still there", "a brigade beside it"]:
		_stage(lone, foe, 240.0, spot)
		lone.men = foe.men if case == "alone, even" else lone_men
		var from_here: Vector2 = lone.center - lone.forward() * 10.0
		rx.note_order([foe], "hold", 1)
		_park(gone_friend, lone.center - lone.forward() * 1.0 if case == "neighbour still there" else far + Vector2(0.0, 60.0))
		_park(beside, lone.center - lone.forward() * 3.0 if case == "a brigade beside it" else far + Vector2(0.0, 30.0))
		lone.order_march(foe.center)
		rx._start(lone, "support", foe, gone_friend)
		rx.state[lone]["home"] = from_here
		said = _pulse(1)
		var left_him: bool = _said(said, "alone in front of a much stronger enemy")
		print("      %s: %s" % [case, "goes back" if left_him else "stays with him"])
		_check(left_him == (case == "alone, five to one"), case + (": he goes back" if case == "alone, five to one" else ": he does not go back"))
		if left_him:
			_check(lone.withdrawing and lone.has_order, "it is ordered back, and has to break off like anyone else")
			for i in 40:
				lone.morale_state = 0
				lone.men = maxi(lone.men, lone_men / 2)
				_pulse(1)
				if not rx.state.has(lone):
					break
			_check(lone.center.distance_to(from_here) < 0.6 and not lone.withdrawing and not lone.has_order, "and ends on the ground it came from")
		rx.state.erase(lone)
		lone.withdrawing = false
		lone.men = lone_men

	print("FAILURES: %d" % failures)
	return true
