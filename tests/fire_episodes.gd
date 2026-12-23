extends SceneTree
## Staged fights from the 1866 record, to see what the fire rules do over time (see
## research/fire-and-villages-1866.md and docs/design/combat-rules.md). Each is run 20 times.
##   godot --headless --path . --script res://tests/fire_episodes.gd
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

	# 1. Nechanitz: guns against guns at 4,000 paces (3 km) for two hours, "little harm on either side".
	var pg = _unit("14th Division troops", "prussia")
	var sg = _unit("Artillery Reserve", "saxony")
	var lp := 0.0; var ls := 0.0
	for i in RUNS:
		_fresh(pg, open, 90.0); _fresh(sg, open + Vector2(30.0, 0.0), 270.0)
		cb.seed_value = 100 + i
		_run([pg, sg], 40, false)
		lp += _pct(pg); ls += _pct(sg)
	print("1. Gun duel at 3 km for 2 h (record: little harm on either side): Prussian battery men lost %.1f%%, Saxon %.1f%%" % [lp / RUNS, ls / RUNS])

	# 2. Rosberitz: a point-blank fight for 45 minutes empties a 60-round pouch.
	var pa = _unit("5th Brigade", "prussia")
	var au = _unit("Brigade Fragnern", "austria")
	var used := 0.0
	for i in RUNS:
		_fresh(pa, open, 90.0); _fresh(au, open + Vector2(0.8 + (pa.depth + au.depth) * 0.5, 0.0), 270.0)
		au.men = au.men_start * 3; pa.rating = pa.rating.duplicate(); cb.seed_value = 200 + i
		var before: float = pa.rounds
		for p in 15:
			pa.morale_state = 0; au.morale_state = 0; pa.disordered = false; au.disordered = false
			au.center = open + Vector2(0.8 + (pa.depth + au.depth) * 0.5, 0.0)
			au.order_march(pa.center)                  # the enemy keeps coming on: the fire does not slacken
			cb.resolve([pa, au]); cb.events.clear()
			au.halt(); pa.center = open
		used += (before - pa.rounds) / (float(cb.formation(pa)["fire"]) * cb._front_share(pa))
	au.men = au.men_start
	print("2. Point-blank fight for 45 min against an enemy who keeps coming (record: a 60-round pouch emptied): %.0f rounds a firing man" % (used / RUNS))

	# 3. A standing fire fight: a brigade in a wood, two brigades halted 150 m off in the open, six hours.
	#    Record: 7th Division lost 15% in six hours in the Swiepwald, assaults and gun fire included.
	var wood := _place("Swiepwald")
	var swiep: Dictionary = {}
	for w in cb.woods:
		if (w["at"] as Vector2).distance_to(wood) < 0.5:
			swiep = w
	var a2 = _unit("Brigade Roth", "austria")
	var lw := 0.0; var la := 0.0; var held := 0; var dur := 0.0; var shots := 0.0
	for i in RUNS:
		# The defenders stand just inside the wood's east edge, the attackers 150 m outside it.
		var edge: float = (swiep["bounds"] as Rect2).end.x - wood.x
		_fresh(pa, wood + Vector2(edge - 0.2 - pa.depth * 0.5, 0.0), 90.0)
		var off: float = edge - 0.2 + 1.5 + au.depth * 0.5
		_fresh(au, wood + Vector2(off, -3.0), 270.0); _fresh(a2, wood + Vector2(off, 3.0), 270.0)
		pa.reserve_rounds = 40.0
		cb.seed_value = 300 + i
		var n := 0
		for p in 120:
			cb.resolve([pa, au, a2]); cb.events.clear()
			n += 1
			if pa.morale_state >= 2:
				break
			for x in [au, a2]:
				if x.morale_state >= 2:
					x.morale_state = 0; x.disordered = false; x.halt()
					x.center = wood + Vector2(off, -3.0 if x == au else 3.0); x.bearing = 270.0
		if pa.morale_state < 2:
			held += 1
		dur += n * 3.0 / 60.0
		lw += _pct(pa); la += (_pct(au) + _pct(a2)) * 0.5
		shots += (pa.rounds_full + 40.0 - pa.rounds - pa.reserve_rounds)
	print("3. Standing fire fight, brigade in a wood against two brigades at 150 m, up to 6 h (record: 15%% in 6 h with assaults and guns): lost %.1f%% in %.1f h, held %d of %d; attackers lost %.1f%% each; %.0f cartridges a man" % [
		lw / RUNS, dur / RUNS, held, RUNS, la / RUNS, shots / RUNS])

	# 4. Problus: a brigade crosses 1,200 m of open ground under two batteries and storms a village
	#    held by a weaker brigade. Record: taken in one attack, 388 of about 4,500 lost (9%), 300 prisoners.
	var village := _place("Problus")
	var sx = _unit("3rd Brigade", "saxony")
	var sb = _unit("1st Division troops", "saxony")
	var lost4 := 0.0; var won4 := 0; var lost4d := 0.0
	for i in RUNS:
		_fresh(sx, village, 270.0)
		sx.men = 3750                               # 3 3/4 battalions against 5 1/2
		_fresh(sb, village + Vector2(1.0, -4.0), 270.0)
		_fresh(pa, village + Vector2(-12.0 - (pa.depth + sx.depth) * 0.5, 0.0), 90.0)
		pa.men = 5500
		pa.stance = "attack"; pa.order_march(village)
		cb.seed_value = 400 + i
		_run([pa, sx, sb], 30)
		if sx.morale_state >= 2 and pa.morale_state < 2:
			won4 += 1
		lost4 += 100.0 * (5500 - pa.men) / 5500.0; lost4d += 100.0 * (3750 - sx.men) / 3750.0
	print("4. Brigade crosses 1,200 m under a battery and storms a village (record: taken, attackers lost 9%%): attackers lost %.1f%%, defenders %.1f%%, village taken %d of %d" % [
		lost4 / RUNS, lost4d / RUNS, won4, RUNS])

	# 5. Sendrasitz: a brigade halted in a village under two batteries at 1,500 m for an hour.
	var lost5 := 0.0
	for i in RUNS:
		_fresh(pa, village, 90.0)
		_fresh(sb, village + Vector2(15.0 + pa.depth * 0.5, -2.0), 270.0)
		_fresh(sg, village + Vector2(15.0 + pa.depth * 0.5, 2.0), 270.0)
		cb.seed_value = 500 + i
		_run([pa, sb, sg], 20, false)
		lost5 += _pct(pa)
	print("5. Brigade sheltering in a village under %d guns at 1,500 m for an hour (record: sheltered, no loss given): lost %.1f%%" % [sb.guns + sg.guns, lost5 / RUNS])
	return true
