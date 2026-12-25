extends SceneTree
## Headless checks of the combat rules, one staged situation per rule. Prints what happened
## so the numbers can be read; exits with an error line if a rule plainly did not work.
##   godot --headless --path . --script res://tests/combat_checks.gd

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
		game.combat.resolve(game.counters)
		for c in game.counters:
			if c.active:
				c.advance(game.combat.PULSE_MIN * 60.0)
		for e in game.combat.events:
			out.append(e["text"])
		game.combat.events.clear()
	return out


func _show(lines: Array) -> void:
	for l in lines:
		print("      ", l)


## Put `a` at a distance in front of `d`, facing it, away from everyone else.
func _stage(a, d, metres: float, spot: Vector2, flank: bool = false) -> void:
	d.center = spot
	d.bearing = 270.0
	d.halt()
	var dir: Vector2 = d.right() if flank else d.forward()
	a.center = spot + dir * (metres / 100.0 + (minf(a.frontage, a.depth) + minf(d.frontage, d.depth)) * 0.5)
	a.bearing = 180.0 if flank else 90.0
	a.stance = "attack"
	a.blocked = true
	a.has_order = true
	a.order_target = d.center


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
	var cb = game.combat
	# The staged fights below stand on the flat ground east of Königgrätz, beyond the armies'
	# lines of retreat: they are fought without one, and the rule has its own checks further on.
	var lines_of_retreat: Dictionary = cb.retreat.duplicate()
	cb.retreat.clear()
	# Five spots in the empty south-east corner of the map, 2.5 km or more apart.
	var spots := [Vector2(265.0, 228.0), Vector2(235.0, 228.0), Vector2(205.0, 228.0), Vector2(265.0, 203.0), Vector2(235.0, 203.0)]

	print("Line of sight")
	var w := _place("Chlum") + Vector2(-10.0, 0.0)
	var e := _place("Chlum") + Vector2(10.0, 0.0)
	_check(not cb.line_of_sight(w, e), "Chlum hill hides troops 1 km east of it from troops 1 km west")
	_check(cb.line_of_sight(spots[0], spots[0] - Vector2(6.0, 0.0)), "open ground at 600 m is in view")
	var wood := _place("Holawald")
	print("      across the Holawald, 800 m either side: in view = %s (depends on the slope)" % cb.line_of_sight(
		wood + Vector2(-8.0, 0.0), wood + Vector2(8.0, 0.0)))
	_check(cb.line_of_sight(wood, wood + Vector2(2.0, 0.0)), "inside a wood men see each other at 200 m")
	cb.visibility_m = 400.0
	_check(not cb.line_of_sight(spots[0], spots[0] - Vector2(6.0, 0.0)), "in mist with 400 m visibility the same open ground is hidden")
	cb.visibility_m = 5000.0

	print("Cavalry against steady needle-gun infantry, from the front")
	var cav = _unit("Brigade Solms", "austria")
	var inf = _unit("5th Brigade", "prussia")
	_stage(cav, inf, 250.0, spots[0])
	var before: int = cav.men
	_show(_pulse())
	_check(cav.men < before, "the cavalry lost men to the volley (%d)" % (before - cav.men))
	_check(cav.blown > 0 and cav.disordered, "the cavalry is blown and disordered afterwards")
	_check(inf.morale_state == cb.STEADY, "the infantry stood")

	print("Cavalry against a battery in flank")
	var cav2 = _unit("Brigade Boxberg", "austria")
	var guns = _unit("Corps reserve artillery", "prussia")
	_stage(cav2, guns, 250.0, spots[1], true)
	_show(_pulse())
	_check(cav2.guns_taken > 0 or guns.morale_state >= cb.RETREATING or cav2.blown > 0, "the charge went in (guns taken: %d)" % cav2.guns_taken)

	print("Cavalry against cavalry")
	var cav3 = _unit("Brigade Mengen", "austria")
	var pcav = _unit("1st Cavalry Division: 2nd Heavy Brigade", "prussia")
	_stage(cav3, pcav, 250.0, spots[2])
	_show(_pulse())
	_check(cav3.blown > 0 and pcav.blown > 0, "both sides are blown: the defender countercharged")

	print("Staff estimate: a brigade against Chlum")
	var att = _unit("1st Guard Brigade", "prussia")
	var chlum := _place("Chlum")
	att.center = chlum + Vector2(-2.0, -5.0)
	att.bearing = 180.0
	for staff in [10, 3]:
		var est: Dictionary = cb.estimate([att], chlum, game.counters, staff, "The staff")
		print("      ", est["text"])
		if staff == 10:
			print("      ", est["truth"])
			_check(str(est["text"]).contains("expect to lose"), "an estimate was given")

	print("Ammunition and fatigue: a long fire fight")
	var p = _unit("6th Brigade", "prussia")
	var a = _unit("Brigade Poschacher", "austria")
	p.center = spots[3]
	p.bearing = 90.0
	p.halt()
	a.center = p.center + Vector2(2.0 + (minf(p.frontage, p.depth) + minf(a.frontage, a.depth)) * 0.5, 0.0)
	a.bearing = 270.0
	a.halt()
	var start: float = p.rounds
	var said := _pulse(5)
	var after_15_min: float = p.rounds
	said.append_array(_pulse(25))
	print("      after 90 minutes: Prussians %d of %d men, %.0f rounds a man (from %.0f), %s; Austrians %d of %d men, %s, %s" % [
		p.men, p.men_start, p.rounds, start, cb.FATIGUE_NAMES[cb.fatigue_state(p)], a.men, a.men_start,
		cb.STATE_NAMES[a.morale_state], cb.FATIGUE_NAMES[cb.fatigue_state(a)]])
	_show(said.slice(0, 12))
	_check(after_15_min < start, "cartridges were spent (%.1f a man in the first 15 minutes)" % (start - after_15_min))
	_check(p.fatigue > 0.0 or a.fatigue > 0.0, "the firing lines tired")

	print("Brigade break: half the battalions of a split brigade run")
	var b = _unit("7th Brigade", "prussia")
	b.center = spots[4]
	game._select(b)
	game._break_down(b)
	for i in b.sub_counters.size():
		if i < 3:
			cb._fall_back(b.sub_counters[i], b.center + Vector2(10.0, 0.0), true)
	cb.events.clear()
	_show(_pulse())
	_check(b.break_tested, "the brigadier tested")
	var tries := 0
	while not b.broken and tries < 40:              # other pulses, other dice, until he fails
		tries += 1
		b.break_tested = false
		cb.pulse += 1
		cb._brigade_break(b.sub_counters)
	_show(cb.events.map(func(ev): return ev["text"]).slice(-1))
	cb.events.clear()
	var back := 0
	for sub in b.sub_counters:
		if sub.morale_state >= cb.RETREATING:
			back += 1
	_check(b.broken and back == b.sub_counters.size(), "on a failed test the whole brigade goes back (%d of %d)" % [back, b.sub_counters.size()])

	# The battalions of a broken brigade do not stand in the enemy's reach; a battalion that
	# has laid down its arms does not keep the rest from re-forming.
	var chaser = _unit("Brigade Appiano", "austria")
	for sub in b.sub_counters:
		sub.halt()
		sub.morale_state = cb.SHAKEN
	var standing_sub = b.sub_counters[0]
	var chaser_home: Vector2 = chaser.center
	var chaser_bearing: float = chaser.bearing
	chaser.center = standing_sub.center + Vector2(3.0, 0.0)
	chaser.bearing = 270.0
	b.break_tested = true
	_pulse()
	cb.pulse -= 1                                   # the later staged fights keep their dice
	_check(cb._moving(standing_sub) and standing_sub.morale_state == cb.RETREATING,
		"a battalion of a broken brigade does not halt 300 m in front of formed enemy infantry")
	chaser.center = chaser_home
	chaser.bearing = chaser_bearing
	for sub in b.sub_counters:
		sub.halt()
		sub.morale_state = cb.SHAKEN
	var wreck = b.sub_counters[1]
	wreck.men = 1
	wreck.morale_state = cb.ROUTED
	cb._brigade_break(b.sub_counters)
	_check(not b.broken, "the brigade re-forms though one battalion has laid down its arms")
	wreck.men = wreck.men_start
	wreck.morale_state = cb.STEADY

	print("Village garrisons: fire from the edge, one defender")
	var village_at: Vector2 = cb.villages[0]["at"]
	var keep_centers: Array = b.sub_counters.map(func(x): return x.center)
	var keep_fighters: Array = cb._fighters
	var g1 = b.sub_counters[0]
	var g2 = b.sub_counters[1]
	for sub in b.sub_counters:
		sub.halt()
		sub.morale_state = cb.STEADY
		sub.disordered = false
	cb._village_men.clear()
	var open_share: float = cb.fire_fraction(g1)
	g1.center = village_at
	g2.center = village_at + Vector2(0.5, 0.0)
	var edge_share: float = cb.fire_fraction(g1)
	_check(is_equal_approx(edge_share, cb.GARRISON_FIRE) and edge_share > open_share * 2.0,
		"a battalion halted in a village fires with %.2f of its men, %.2f in the open" % [edge_share, open_share])
	cb._fighters = [g1, g2]
	var together: float = cb._defence_weight(g1, [])
	g2.center = village_at + Vector2(float(cb.villages[0]["r"]) + 1.0, 0.0)
	var apart: float = cb._defence_weight(g1, [])
	_check(together > apart * 1.2, "two battalions in one village defend it as one body (weight %.0f, %.0f with one outside)" % [together, apart])
	g2.center = village_at + Vector2(0.5, 0.0)
	cb._garrison_leaves(g1, village_at + Vector2(-5.0, 0.0))
	_check(g2.morale_state == cb.RETREATING and cb._moving(g2), "when one is driven out the rest of the garrison goes back with it, formed")
	cb._fighters = keep_fighters
	for i in b.sub_counters.size():
		b.sub_counters[i].halt()
		b.sub_counters[i].morale_state = cb.STEADY
		b.sub_counters[i].disordered = false
		b.sub_counters[i].center = keep_centers[i]

	print("Commanders under fire: 400 pulses of a brigade being shot at")
	var hits := 0
	for i in 400:
		cb.pulse += 1
		p.lost_pulse = maxi(5, int(p.men * 0.02))
		cb._commanders_under_fire([p])
		for ev in cb.events:
			hits += 1
			if hits <= 4:
				print("      ", ev["text"])
		cb.events.clear()
	_check(hits >= 1 and hits <= 20, "about 1 in 100 pulses of real loss hits the brigadier (%d events in 400)" % hits)
	var light := 0
	for i in 400:
		cb.pulse += 1
		p.lost_pulse = 5
		cb._commanders_under_fire([p])
		light += cb.events.size()
		cb.events.clear()
	_check(light == 0, "a few stray casualties do not endanger him (%d events in 400)" % light)

	print("Attacks in company, the decision to close, and beaten company columns")
	var here := Vector2(220.0, 215.0)
	var holder = _unit("Brigade Waldstätten", "austria")
	var first = _unit("11th Brigade", "prussia")
	var second = _unit("12th Brigade", "prussia")
	_stage(first, holder, 100.0, here)
	_stage(second, holder, 100.0, here, true)
	cb._fighters = [holder, first]
	var alone: float = cb._attack_weight(first, holder, [])
	cb._fighters = [holder, first, second]
	var partners: Array = cb._attack_partners(first, holder)
	_check(partners == [second], "a second brigade in contact with the same defender joins the attack")
	_check(cb._attack_weight(first, holder, partners) > 1.9 * alone, "together they weigh at least twice one brigade")
	var friend = _unit("Brigade Rosenzweig", "austria")
	friend.center = here + Vector2(0.0, 4.0)
	friend.bearing = 270.0
	friend.halt()
	var bare: float = cb._defence_weight(holder, [first, second])
	cb._fighters = [holder, first, second, friend]
	_check(cb._defence_weight(holder, [first, second]) > 1.3 * bare, "a formed brigade 400 m away weighs in the defence at half")
	friend.center = here + Vector2(0.0, 40.0)
	var prussians := 0
	var austrians := 0
	for i in 200:
		cb.seed_value = 5000 + i
		first.close_mind = {}
		holder.close_mind = {}
		if cb._will_close(first, holder, 0.5):
			prussians += 1
		if cb._will_close(holder, first, 0.5):
			austrians += 1
	cb.events.clear()
	cb.seed_value = 1866
	print("      at 1 to 2: Prussian brigadier storms %d times in 200, Austrian %d" % [prussians, austrians])
	_check(austrians > 2 * prussians and prussians > 0, "at poor odds an Austrian brigadier storms far more often than a Prussian")
	_check(cb._will_close(first, holder, 1.0), "at even weight an ordered attack goes in")
	cb._melee(first, holder, 1.0, 1000.0, "", "", "against", [second])
	var thrown := false
	for i in 40:
		if first.morale_state == cb.RETREATING:
			thrown = true
			break
		first.morale_state = cb.STEADY
		second.morale_state = cb.STEADY
		cb.seed_value = 6000 + i
		cb._melee(first, holder, 1.0, 1000.0, "", "", "against", [second])
	_check(thrown and second.morale_state == cb.RETREATING and first.routs == 0,
		"beaten company columns fall back with their partner and are not broken up")
	holder.morale_state = cb.STEADY
	first.morale_state = cb.STEADY
	var broke := false
	for i in 40:
		cb.seed_value = 7000 + i
		holder.morale_state = cb.STEADY
		cb._melee(holder, first, 1.0, 1000.0, "", "", "against")
		if holder.morale_state == cb.ROUTED:
			broke = true
			break
	_check(broke, "a beaten Austrian mass can be routed")
	cb.events.clear()
	cb.seed_value = 1866

	print("Field works: sited, facing one way, holding so many")
	var work: Dictionary = cb.works[2]                      # Battery 3: 16 guns, two company works
	var north: Vector2 = work["at"] + work["forward"] * 8.0
	var south: Vector2 = work["at"] - work["forward"] * 8.0
	var big = _unit("Brigade Archduke Joseph", "austria")
	big.center = work["at"]
	var whole: Dictionary = cb.cover_for(big, north)
	print("      a brigade of %d at Battery 3: small arms factor %.2f, weight in a melee %.2f" % [
		big.men, float(whole["c"]), float(whole["melee"])])
	_check(float(whole["melee"]) < 1.1 and float(whole["c"]) > 0.9 and not whole["works"],
		"a battery's escort trenches do next to nothing for a whole brigade")
	var men_before: int = big.men
	big.men = 340
	var held: Dictionary = cb.cover_for(big, north)
	_check(held["works"] and is_equal_approx(float(held["melee"]), cb.WORK_MELEE) and is_equal_approx(float(held["c"]), cb.WORK_FIRE),
		"the two companies the works were built for are fully covered against the front")
	var turned: Dictionary = cb.cover_for(big, south)
	_check(not turned["works"] and is_equal_approx(float(turned["melee"]), 1.0), "taken from behind the work gives nothing")
	big.men = men_before
	var emplaced = _unit("Corps artillery reserve", "austria")
	emplaced.center = work["at"]
	_check(is_equal_approx(cb.work_share(emplaced, work), 16.0 / float(emplaced.guns)),
		"the emplacements shelter the 16 guns they were dug for, of the %d put there" % emplaced.guns)
	big.center = work["at"] + Vector2(20.0, 0.0)
	_check(not cb.cover_for(big, north)["works"] and cb.work_of(big) == null, "two kilometres along the line there is no work")

	print("Fatigue: the two fights the staff history times")
	var march_6h: float = cb.FATIGUE_MARCH * 360.0
	var guard_end: float = march_6h + cb.FATIGUE_FIGHT * 150.0
	var wood_end: float = cb.FATIGUE_MARCH * 60.0 + cb.FATIGUE_FIGHT * 360.0
	print("      Guard after its march %.0f, after Chlum and Rosberitz %.0f; 7th Division after the wood %.0f (tired at %.0f, exhausted at %.0f)" % [
		march_6h, guard_end, wood_end, cb.TIRED_AT, cb.EXHAUSTED_AT])
	_check(march_6h >= cb.TIRED_AT and march_6h < cb.EXHAUSTED_AT, "six hours on the road leaves the Guard tired, not exhausted")
	_check(guard_end >= cb.EXHAUSTED_AT - 10.0 and wood_end >= cb.TIRED_AT and wood_end < cb.EXHAUSTED_AT + 10.0,
		"both long fights end with the troops worn but not long past their limit")
	first.morale_state = cb.STEADY
	first.disordered = false
	holder.morale_state = cb.STEADY
	holder.disordered = false
	first.fatigue = 0.0
	var fresh_weight: float = cb._melee_value(first)
	first.fatigue = cb.TIRED_AT + 5.0
	_check(is_equal_approx(cb._melee_value(first), fresh_weight), "tired troops weigh as much in a melee as fresh ones")
	first.fatigue = cb.EXHAUSTED_AT + 5.0
	_stage(first, holder, 100.0, here)
	cb._fighters = [holder, first]
	cb.events.clear()
	first.charge_note = false
	var holder_men: int = holder.men
	first.in_melee = false
	cb._assault(first, holder)
	var spent := false
	for spoken in cb.events:
		if str(spoken["text"]).contains("the men are spent"):
			spent = true
	_check(spent and holder.men == holder_men and not first.in_melee, "exhausted infantry is not taken into a new assault")
	first.fatigue = 0.0
	first.charge_note = false
	cb.events.clear()

	print("Breaking off: an Austrian brigade ordered away while a Prussian brigade holds it in contact")
	var leaver = holder
	var pin = first
	_stage(pin, leaver, 100.0, here)
	pin.stance = "advance"
	var rear: Vector2 = leaver.center - leaver.forward() * 30.0
	var rearguard = friend
	var battery = _unit("Corps artillery reserve", "austria")
	var got_away := {"bare": 0, "covered": 0, "covered, taken in flank": 0, "covered, an enemy behind": 0}
	var hem = _unit("21st Brigade", "prussia")
	var hem_keep: Vector2 = hem.center
	var cover_names := PackedStringArray()
	var stepped_clear := true
	var front: float = leaver.bearing
	for label in ["bare", "covered", "covered, taken in flank", "covered, an enemy behind"]:
		leaver.bearing = front + (90.0 if label.ends_with("flank") else 0.0)
		if label != "bare":
			rearguard.center = leaver.center - Vector2(sin(deg_to_rad(front)), -cos(deg_to_rad(front))) * 4.5
			rearguard.bearing = front
			rearguard.morale_state = cb.STEADY
			rearguard.halt()
			battery.center = rearguard.center + Vector2(cos(deg_to_rad(front)), sin(deg_to_rad(front))) * 4.0
			battery.bearing = front
			battery.halt()
		else:
			rearguard.center = here + Vector2(0.0, 60.0)
			battery.center = here + Vector2(0.0, 70.0)
		cb._fighters = [leaver, pin, rearguard, battery]
		if label.ends_with("behind"):
			# A second formed enemy square across the way back, between it and its rearguard.
			hem.center = leaver.center - Vector2(sin(deg_to_rad(front)), -cos(deg_to_rad(front))) * 2.5
			hem.bearing = front
			hem.morale_state = cb.STEADY
			hem.halt()
			cb._fighters.append(hem)
		cb._los_cache.clear()
		for i in 200:
			cb.seed_value = 8000 + i
			leaver.morale_state = cb.STEADY
			leaver.disordered = false
			leaver.blocked = true
			leaver.withdrawing = true
			leaver.stance = "advance"
			leaver.charge_note = false
			leaver.order_march(rear)
			var was: float = leaver.center.distance_to(pin.center)
			cb._break_off(leaver, pin)
			if not leaver.blocked:
				got_away[label] += 1
				if leaver.via == null or Vector2(leaver.via).distance_to(pin.center) <= was:
					stepped_clear = false
		if label == "covered":
			cover_names = cb.break_off_cover(leaver, pin)
	cb.events.clear()
	cb.seed_value = 1866
	print("      got away %d times in 200 with nothing behind it, %d with %s" % [
		got_away["bare"], got_away["covered"], ", ".join(cover_names)])
	_check(cover_names.has("a formed line") and cover_names.has("guns"), "a formed brigade and a battery behind count as cover")
	print("      taken in flank with the same cover it got away %d times in 200" % got_away["covered, taken in flank"])
	_check(got_away["covered"] == 200, "covered, with the enemy in front only, it always gets away")
	print("      with a second enemy across its way back it got away %d times in 200" % got_away["covered, an enemy behind"])
	_check(got_away["covered, an enemy behind"] < 200 and got_away["covered, an enemy behind"] < got_away["covered, taken in flank"] + 40,
		"with the enemy on two sides nothing covers it: breaking off is a test again")
	hem.center = hem_keep
	_check(got_away["bare"] > 0 and got_away["bare"] < 160, "with nothing behind it breaking off is a test that can fail, and can pass")
	_check(got_away["covered, taken in flank"] < 200 and got_away["covered, taken in flank"] > got_away["bare"], "taken in flank it tests even with cover, and cover still helps")
	leaver.bearing = front
	_check(stepped_clear, "a formation that breaks off steps away from the enemy")
	leaver.withdrawing = false
	leaver.via = null
	leaver.halt()

	print("Corn and smoke: guns in their own smoke and skirmishers coming on through standing corn")
	var corn_was: bool = cb.standing_corn
	cb.standing_corn = true
	first.morale_state = cb.STEADY
	first.in_melee = false
	first.smoke = false
	_stage(first, holder, 600.0, here)
	battery.center = holder.center
	battery.bearing = holder.bearing
	battery.halt()
	battery.morale_state = cb.STEADY
	battery.smoke = true
	cb._fighters = [first, battery]
	cb._los_cache.clear()
	var far_gap: float = cb.gap(battery, first) * 100.0
	_check(cb.sees(battery, first) and cb.hidden_in_corn(battery, first) and cb._target_for(battery, [first, battery]) == null,
		"a battery in its own smoke does not see open-order infantry in the corn at %d m" % roundi(far_gap))
	battery.smoke = false
	_check(not cb.hidden_in_corn(battery, first) and cb._target_for(battery, [first, battery]) == first, "with its smoke cleared it does")
	battery.smoke = true
	first.smoke = true
	_check(not cb.hidden_in_corn(battery, first), "infantry that fires shows itself by its own smoke")
	first.smoke = false
	cb.standing_corn = false
	_check(not cb.hidden_in_corn(battery, first), "with the corn cut it is seen")
	cb.standing_corn = true
	holder.smoke = false
	_check(not cb.hidden_in_corn(battery, holder) and not cb.hidden_in_corn(first, holder), "columns stand above the corn, and infantry is not blinded by this rule")
	first.center = battery.center + (first.center - battery.center).normalized() * (2.0 + (minf(first.frontage, first.depth) + minf(battery.frontage, battery.depth)) * 0.5)
	_check(cb.gap(battery, first) * 100.0 <= cb.CORN_SIGHT_M and not cb.hidden_in_corn(battery, first), "inside 300 paces the skirmishers are seen")
	cb.standing_corn = corn_was
	battery.smoke = false
	battery.center = here + Vector2(0.0, 70.0)

	print("Gun against gun: shell fire hits men and horses but takes off no gun")
	var pguns = _unit("Corps reserve artillery", "prussia")
	pguns.center = here + Vector2(-8.0, 0.0)
	pguns.bearing = 90.0
	pguns.halt()
	pguns.morale_state = cb.STEADY
	pguns.guns = int(pguns.info["guns"])
	pguns.guns_left = 0
	pguns.gun_damage = 0.0
	pguns.shells = pguns.shells_full
	battery.gun_damage = 0.0
	battery.center = here
	battery.bearing = 270.0
	battery.halt()
	battery.morale_state = cb.STEADY
	var guns_a: int = battery.guns
	var guns_p: int = pguns.guns
	var men_a: int = battery.men
	var men_p: int = pguns.men
	cb._los_cache.clear()
	for i in 20:
		cb.resolve([battery, pguns])
	print("      after an hour at %d m: the Austrian guns %d men down and %d guns, the Prussian %d men and %d guns" % [
		roundi(cb.gap(battery, pguns) * 100.0), men_a - battery.men, guns_a - battery.guns, men_p - pguns.men, guns_p - pguns.guns])
	_check(cb.sees(battery, pguns) and battery.men + pguns.men < men_a + men_p and men_a - battery.men < men_a / 20 and men_p - pguns.men < men_p / 20,
		"an hour's duel costs men, but under one in twenty on either side")
	_check(battery.guns == guns_a and pguns.guns == guns_p, "and neither loses a gun to shell fire")
	battery.center = here + Vector2(0.0, 70.0)
	pguns.center = here + Vector2(0.0, 90.0)
	battery.morale_state = cb.STEADY
	cb.events.clear()

	print("Fire inside effective range, slackening, supports in sight, and what a village holds")
	first.morale_state = cb.STEADY
	holder.morale_state = cb.STEADY
	first.fatigue = 0.0
	first.fire_run = 0
	first.in_melee = false
	holder.in_melee = false
	_stage(first, holder, 400.0, here)
	first.halt()
	first.blocked = false
	_check(is_zero_approx(cb.fire_per_minute(first, holder)), "infantry does not open fire at 400 m")
	_stage(first, holder, 200.0, here)
	first.halt()
	first.blocked = false
	var hot: float = cb.fire_per_minute(first, holder)
	first.fire_run = cb.SLACK_AFTER
	var slack: float = cb.fire_per_minute(first, holder)
	_check(hot > 0.0 and is_equal_approx(slack, hot * cb.SLACK), "a standing fire fight slackens to %d%% of the hot rate" % roundi(cb.SLACK * 100.0))
	holder.blocked = false
	holder.order_march(first.center)
	_check(cb.fire_per_minute(first, holder) >= hot * 0.99, "and is hot again the moment the enemy comes on")
	holder.halt()
	first.fire_run = 0
	_stage(first, holder, 100.0, here)
	cb._fighters = [holder, first, friend]
	friend.morale_state = cb.STEADY
	friend.center = here + Vector2(0.0, 4.0)
	friend.halt()
	cb._los_cache.clear()
	var seen: float = cb._defence_weight(holder, [first])
	var key: int = mini(friend.uid, first.uid) * 100000 + maxi(friend.uid, first.uid)
	cb._los_cache[key] = false                      # as if a crest lay between them
	_check(cb._defence_weight(holder, [first]) < seen, "a support that cannot see the attacker adds nothing to the defence")
	cb._los_cache.clear()
	var vi: int = cb.village_at(cb._world([14.6, 7.8]))
	var room: float = cb.village_holds(vi)
	big.center = cb.villages[vi]["at"]
	cb._village_men.clear()
	var keep: int = big.men
	big.men = 3000
	var snug: Dictionary = cb.cover_for(big)
	big.men = int(room) * 2
	var crowded: Dictionary = cb.cover_for(big)
	big.men = keep
	print("      a 250 m village holds %d men; twice that many get a small arms factor of %.2f and weigh %.2f in a melee" % [
		int(room), float(crowded["c"]), float(crowded["melee"])])
	_check(is_equal_approx(float(snug["melee"]), 1.5) and is_equal_approx(float(crowded["melee"]), 1.25),
		"a village covers the men it can hold and no more")

	print("Where troops halt in front of an enemy")
	_check(is_equal_approx(cb.storm_reach(first), float(first.rating["effective_m"]) / 100.0) and cb.storm_reach(first) >= cb.CONTACT,
		"infantry decides whether to storm at its own rifle range (%d m)" % roundi(cb.storm_reach(first) * 100.0))
	first.morale_state = cb.STEADY; holder.morale_state = cb.STEADY
	first.in_melee = false; holder.in_melee = false
	_stage(first, holder, 600.0, here)
	first.blocked = false
	first.stance = "advance"
	cb._los_cache.clear()
	for step in 40:
		first.advance(20.0)
		game._check_contacts()
	var stopped: float = cb.gap(first, holder) * 100.0
	_check(first.blocked and stopped > 200.0 and stopped <= cb.storm_reach(first) * 100.0 + 1.0,
		"a brigade marching on an enemy it can see halts at rifle range, not at 100 m (%d m)" % roundi(stopped))
	_stage(first, holder, 50.0, here)
	first.stance = "advance"
	holder.has_order = false; holder.blocked = false
	cb._fighters = [first, holder]
	cb._clear_close_quarters([first, holder])
	_check(not first.blocked and first.via != null and holder.via == null and not holder.has_order,
		"halted 50 m from a formed enemy in the open, the side that came up draws back")
	first.via = null
	first.halt(); first.blocked = false
	_stage(first, holder, 200.0, here)
	cb._clear_close_quarters([first, holder])
	_check(first.blocked and first.via == null, "at 200 m nobody has to move")
	first.halt(); first.blocked = false

	print("Gun lines, open-order flanks and cut-off troops")
	var po = _unit("5th Brigade", "prussia")
	var p2 = _unit("6th Brigade", "prussia")
	var af = _unit("Brigade Fragnern", "austria")
	var lone_guns = null
	for c in game.counters:
		if c.kind == "artillery" and c.info["side"] == "austria" and c.guns > 0:
			lone_guns = c
			break
	for x in [po, p2, af]:
		x.morale_state = cb.STEADY; x.in_melee = false; x.disordered = false; x.blocked = false; x.halt()
	lone_guns.center = here + Vector2(60.0, 0.0)
	cb._fighters = [lone_guns, po]
	_check(is_zero_approx(cb._defence_weight(lone_guns, [po])), "a battery standing alone weighs nothing hand to hand: infantry will go in at it")
	_stage(af, po, 200.0, here, true)
	cb._fighters = [af, po]
	cb._los_cache.clear()
	_check(cb._aspect(af, po) > 0 and cb.taken_in(af, po) == 0, "open-order infantry that sees an attack coming on its flank turns to meet it")
	po.in_melee = true
	_check(cb.taken_in(af, po) > 0, "but not while it is fighting hand to hand on another side")
	po.in_melee = false
	_stage(po, af, 200.0, here, true)
	cb._los_cache.clear()
	_check(cb.taken_in(po, af) > 0, "infantry in close order is still taken in flank")
	_check(not cb.cut_off(af), "one enemy in front does not cut a brigade off")
	p2.center = af.center * 2.0 - po.center
	cb._fighters = [af, po, p2]
	_check(cb.cut_off(af), "an enemy in front and one behind do")
	p2.center = af.center + (af.center - po.center).orthogonal()
	_check(not cb.cut_off(af, po), "an enemy in front and one on the flank leave the way back open")
	for x in [po, p2, af]:
		x.blocked = false; x.halt()

	print("Batteries under rifle fire and their escorts")
	for x in [po, p2, af]:
		x.center = Vector2(40.0, 40.0); x.bearing = 0.0
	var b8 = _unit("8-pounder Battery 10", "austria")
	_check(int(b8.info["guns"]) == 8, "IV Corps' guns on the Chlum line are batteries of eight")
	var spot := Vector2(250.0, 215.0)
	var put := func(gap_m: float) -> void:
		for x in [b8, po, p2, af]:
			x.morale_state = cb.STEADY; x.in_melee = false; x.disordered = false; x.blocked = false; x.halt()
			x.men = x.men_start; x.fatigue = 0.0; x.quiet = 0
		p2.center = Vector2(40.0, 40.0); af.center = Vector2(40.0, 60.0)
		b8.guns = 8; b8.guns_left = 0; b8.gun_damage = 0.0; b8.limbered = false; b8.speed_mult = 1.0
		b8.center = spot; b8.bearing = 270.0
		po.center = spot - Vector2(gap_m / 100.0 + (po.depth + b8.depth) * 0.5, 0.0); po.bearing = 90.0
		po.rounds = po.rounds_full
		cb._los_cache.clear()
	put.call(200.0)
	cb.resolve([b8, po])
	cb.events.clear()
	_check(b8.limbered and b8.has_order and b8.order_target.x > spot.x, "a battery with enemy rifles on it inside their range limbers up and goes")
	_check(cb._formed_enemy_near(po, 10.0, false) == null, "and is no longer a front for the infantry to halt before or storm")
	put.call(500.0)
	cb.resolve([b8, po])
	cb.events.clear()
	_check(not b8.limbered and not b8.has_order, "outside rifle range it stays in action")
	put.call(200.0)
	p2.center = spot + Vector2(2.0 + (p2.depth + b8.depth) * 0.5, 0.0); p2.bearing = 270.0
	cb.resolve([b8, po, p2])
	cb.events.clear()
	_check(not b8.limbered, "a battery whose way out is cut cannot go")
	_check(b8.guns == 0, "and loses its guns where it stands (%d left of 8)" % b8.guns)
	put.call(200.0)
	b8.guns_left = 3; b8.guns = 5
	var had_taken: int = po.guns_taken
	cb.resolve([b8, po])
	cb.events.clear()
	_check(b8.limbered and b8.guns_left == 0 and po.guns_taken >= had_taken + 3, "guns whose teams are down stay behind and are the infantry's")
	put.call(200.0)
	po.blocked = true
	af.center = spot + Vector2(0.0, 3.0 + (af.frontage + b8.frontage) * 0.5); af.bearing = 270.0
	cb._fighters = [b8, po, af]
	cb._los_cache.clear()
	_check(cb.escort_of(b8).is_empty() and is_zero_approx(cb._defence_weight(b8, [po])), "a brigade halted 300 m from the guns is not their escort and weighs nothing for them")
	af.center = spot + Vector2(0.0, 0.4 + (af.frontage + b8.frontage) * 0.5)
	_check(cb.escort_of(b8).has(af) and cb._defence_weight(b8, [po]) >= cb._melee_value(af), "one standing within 150 m of them is, at its full weight (gap %.0f m)" % (cb.gap(b8, af) * 100.0))
	af.order_march(af.center + Vector2(20.0, 0.0))
	_check(cb.escort_of(b8).is_empty(), "troops on the march past the guns are not an escort")
	af.halt()
	b8.limbered = false; b8.guns = 8; b8.guns_left = 0; b8.speed_mult = 1.0; b8.halt()
	for x in [po, p2, af, b8]:
		x.blocked = false; x.halt(); x.morale_state = cb.STEADY; x.men = x.men_start

	print("Disorder after a fight, and troops that have routed")
	for x in [po, af]:
		x.morale_state = cb.STEADY; x.disordered = false; x.intermixed = false; x.blown = 0; x.fatigue = 0.0
	var full_po: float = cb._melee_value(po)
	var full_af: float = cb._melee_value(af)
	po.disordered = true; po.intermixed = true
	af.disordered = true; af.intermixed = true
	_check(is_equal_approx(cb._melee_value(po), full_po), "open-order infantry mixed up by a fight it won or drew keeps its full weight")
	_check(is_equal_approx(cb._melee_value(af), full_af * 0.5), "close-order infantry in the same state weighs half, as before")
	cb._fall_back(po, po.center + Vector2(1.0, 0.0), false)
	_check(po.disordered and not po.intermixed and cb._melee_value(po) < full_po * 0.6, "thrown back, open-order infantry is halved like anyone")
	cb._late.clear()
	for x in [po, af]:
		x.halt(); x.blocked = false; x.disordered = false; x.intermixed = false; x.speed_mult = 1.0
		x.morale_state = cb.SHAKEN; x.quiet = 0; x.center = Vector2(40.0 + 200.0 * [po, af].find(x), 40.0)
	po.routs = 0; af.routs = 1
	for i in 6:
		cb.resolve([po, af])
		cb.events.clear()
	_check(po.morale_state == cb.STEADY, "shaken troops that have not routed are steady again after a quiet quarter of an hour")
	_check(af.morale_state == cb.SHAKEN, "troops that have routed today stay shaken")
	af.routs = 0; af.morale_state = cb.STEADY; po.morale_state = cb.STEADY

	print("March rate of infantry in columns")
	var flat := Vector2(250.0, 215.0)
	for x in [po, af]:
		x.halt(); x.blocked = false; x.fatigue = 0.0; x.speed_mult = 1.0; x.morale_state = cb.STEADY
		x.center = Vector2(40.0 + 200.0 * [po, af].find(x), 40.0)
	po.center = flat; po.bearing = 90.0
	var ahead: Vector2 = flat + po.forward()
	var slope_here: float = po.slope_factor(po.terrain.metres_at(ahead.x, ahead.y) - po.terrain.metres_at(flat.x, flat.y))
	var kmh_cols: float = po.march_speed() / slope_here * 100.0 * 3600.0 / 1000.0
	print("      brigade %.0f m wide, %.0f m deep: %.1f km/h on the flat" % [po.frontage * 100.0, po.depth * 100.0, kmh_cols])
	_check(po.frontage / po.depth >= 1.0 and po.frontage / po.depth < 4.0 and is_equal_approx(kmh_cols, 4.0), "a brigade in battalion columns marches at the full 4 km/h")
	var keep_f: float = po.frontage
	po.frontage = po.depth * 5.0
	var kmh_line: float = po.march_speed() / slope_here * 100.0 * 3600.0 / 1000.0
	po.frontage = keep_f
	_check(is_equal_approx(kmh_line, 2.0), "a deployed line still marches at half the rate")
	print("Pace on a slope")
	var up5: float = 100.0 * tan(deg_to_rad(5.0))
	var up10: float = 100.0 * tan(deg_to_rad(10.0))
	print("      infantry: up 5 degrees %.2f, up 10 %.2f, down 5 %.2f, down 10 %.2f, up 2 %.2f of the level rate" % [
		po.slope_factor(up5), po.slope_factor(up10), po.slope_factor(-up5), po.slope_factor(-up10), po.slope_factor(100.0 * tan(deg_to_rad(2.0)))])
	_check(is_equal_approx(po.slope_factor(0.0), 1.0) and absf(po.slope_factor(up5) - 74.0 / 77.0) < 0.001 and absf(po.slope_factor(up10) - 72.0 / 77.0) < 0.001, "infantry going up 5 and 10 degrees keeps 74 and 72 parts in 77 of its pace")
	_check(absf(po.slope_factor(-up5) - 70.0 / 77.0) < 0.001 and po.slope_factor(-up10) < po.slope_factor(up10), "going down shortens the pace more than going up")
	_check(po.slope_factor(1000.0) >= 30.0 / 77.0 - 0.001 and po.slope_factor(-1000.0) >= 30.0 / 77.0 - 0.001, "the table stops at 30 degrees")
	var horse = null
	for x in game.counters:
		if x.kind == "cavalry":
			horse = x
			break
	_check(horse != null and is_equal_approx(horse.slope_factor(5.0), 0.8), "cavalry and guns keep the old rough factor")
	po.center = Vector2(40.0, 40.0)
	print("Meeting an attack: fire from any side the defenders can see, and halting to receive it")
	var fresh := func(x):
		x.men = x.men_start; x.morale_state = cb.STEADY; x.disordered = false; x.intermixed = false
		x.in_melee = false; x.fatigue = 0.0; x.rounds = x.rounds_full; x.lost_pulse = 0; x.withdrawing = false
		x.firing = false; x.speed_mult = 1.0; x.close_mind = {}; x.halt(); x.blocked = false
	for x in game.counters:
		if x != po and x != af:
			x.center = Vector2(40.0, 40.0)
	fresh.call(po); fresh.call(af)
	_stage(af, po, 200.0, here, true)
	af.close_mind = {"enemy": po.uid, "pulse": cb.pulse, "go": true}
	cb._fighters = [af, po]; cb._los_cache.clear(); cb.events.clear()
	cb._assault(af, po)
	_check(po.firing and af.men < af.men_start, "open-order infantry fires on an attack it sees coming at its flank")
	fresh.call(po); fresh.call(af)
	_stage(po, af, 200.0, here, true)
	po.close_mind = {"enemy": af.uid, "pulse": cb.pulse, "go": true}
	cb._los_cache.clear(); cb.events.clear()
	cb._assault(po, af)
	_check(not af.firing, "close-order infantry taken in flank still fires no volley")
	fresh.call(po); fresh.call(af)
	_stage(af, po, 200.0, here)
	po.order_march(po.center + Vector2(0.0, 30.0))
	af.close_mind = {"enemy": po.uid, "pulse": cb.pulse, "go": true}
	cb._los_cache.clear(); cb.events.clear()
	_check(cb._moving(po), "(a brigade on the march)")
	cb._assault(af, po)
	var texts: Array = cb.events.map(func(e): return e["text"])
	_check(texts.any(func(t): return str(t).contains("halts to receive")) and po.firing,
		"infantry on the march that sees an attack coming halts and fires on it")
	fresh.call(po); fresh.call(af)
	_stage(af, po, 200.0, here)
	po.order_march(po.center + Vector2(0.0, 30.0))
	po.withdrawing = true
	af.close_mind = {"enemy": po.uid, "pulse": cb.pulse, "go": true}
	cb._los_cache.clear(); cb.events.clear()
	cb._assault(af, po)
	texts = cb.events.map(func(e): return e["text"])
	_check(not texts.any(func(t): return str(t).contains("halts to receive")) and not po.firing,
		"troops ordered away do not halt for it")
	fresh.call(po); fresh.call(af)
	cb._late.clear(); cb.events.clear()

	print("Broken troops keep going until they are out of the enemy's reach")
	var mon = _unit("Brigade Mondel", "austria")
	for x in [po, af, mon]:
		x.halt(); x.blocked = false; x.fatigue = 0.0; x.speed_mult = 1.0; x.morale_state = cb.STEADY
		x.men = x.men_start; x.disordered = false; x.withdrawing = false; x.routs = 0; x.quiet = 0
	po.center = flat; po.bearing = 90.0
	af.center = flat + po.forward() * (4.0 + (minf(af.frontage, af.depth) + minf(po.frontage, po.depth)) * 0.5)
	mon.center = Vector2(40.0, 40.0)
	af.morale_state = cb.ROUTED; af.routs = 1; af.quiet = 5
	cb._fighters = [po, af]
	cb._los_cache.clear()
	_check(cb.sees(po, af) and cb._in_reach_of(af) == po, "(setup) the broken brigade stands 400 m in front of a formed enemy that sees it")
	var stood: Vector2 = af.center
	cb.resolve([po, af])
	cb.events.clear()
	_check(af.morale_state == cb.ROUTED and af.has_order and af.order_target.distance_to(po.center) > stood.distance_to(po.center) + 5.0,
		"it does not halt or rally there: it runs on, away from him")
	af.halt(); af.center = stood; af.morale_state = cb.ROUTED; af.quiet = 5; af.men = af.men_start
	mon.center = (po.center + af.center) * 0.5
	po.center = flat - po.forward() * 3.0             # so that the friends between are not at close quarters
	mon.bearing = fposmod(po.bearing + 180.0, 360.0)
	cb._fighters = [po, af, mon]
	cb._los_cache.clear()
	_check(cb._in_reach_of(af) == null, "with a formed brigade of its own side between, it is covered")
	cb._fighters = [po, af]
	af.center = flat + po.forward() * 80.0
	cb._los_cache.clear()
	_check(cb._in_reach_of(af) == null, "8 km off it is out of reach")
	for x in [po, af, mon]:
		x.halt(); x.morale_state = cb.STEADY; x.routs = 0; x.men = x.men_start; x.speed_mult = 1.0
		x.center = Vector2(40.0 + 200.0 * [po, af, mon].find(x), 40.0)

	print("Troops going back face about at once; broken troops with the enemy on two sides give up")
	for x in [po, af, mon]:
		x.halt(); x.blocked = false; x.fatigue = 0.0; x.speed_mult = 1.0; x.morale_state = cb.STEADY
		x.men = x.men_start; x.disordered = false; x.withdrawing = false; x.routs = 0; x.gave_up = false; x.prisoners = 0
		x.center = Vector2(40.0 + 200.0 * [po, af, mon].find(x), 40.0)
	af.center = flat; af.bearing = 90.0
	var behind: Vector2 = flat - af.forward() * 10.0
	af.order_march(behind)
	af.advance(20.0)
	_check(af.center.distance_to(flat) < 0.01, "a formed brigade ordered to its rear still wheels before it moves")
	af.halt(); af.center = flat; af.bearing = 90.0
	af.morale_state = cb.RETREATING
	af.order_march(behind)
	af.advance(20.0)
	_check(af.center.distance_to(flat) > 0.1 and af.center.distance_to(behind) < 10.0, "a brigade falling back faces about and is moving within 20 seconds")
	af.halt(); af.center = flat; af.bearing = 90.0; af.morale_state = cb.ROUTED; af.routs = 1
	var po2 = _unit("6th Brigade", "prussia")
	po.center = flat + Vector2(5.0, 0.0); po.bearing = 270.0
	po2.halt(); po2.blocked = false; po2.morale_state = cb.STEADY; po2.men = po2.men_start
	po2.center = flat - Vector2(5.0, 0.0); po2.bearing = 90.0
	cb._los_cache.clear()
	var had: int = af.men
	cb.resolve([po, po2, af])
	cb.events.clear()
	_check(af.prisoners >= int(had * 0.3) and af.gave_up, "a broken brigade fired on with enemy infantry on two sides lays down its arms (%d of %d taken)" % [af.prisoners, had])
	var after_first: int = af.prisoners
	af.center = flat; af.halt()
	cb.resolve([po, po2, af])
	cb.events.clear()
	_check(af.prisoners - after_first < int(af.men * 0.4), "it does so once, not every pulse")
	af.halt(); af.center = flat; af.morale_state = cb.RETREATING; af.men = af.men_start; af.prisoners = 0; af.gave_up = false
	af.order_march(flat + Vector2(0.0, 10.0))
	cb._los_cache.clear()
	cb.resolve([po, po2, af])
	cb.events.clear()
	_check(not af.gave_up, "a brigade falling back in hand between two enemies is fired on but does not lay down its arms")
	af.halt(); af.center = flat; af.morale_state = cb.ROUTED; af.men = af.men_start; af.prisoners = 0; af.gave_up = false
	po2.center = Vector2(40.0, 80.0)
	cb._los_cache.clear()
	cb.resolve([po, af])
	cb.events.clear()
	_check(not af.gave_up, "with the enemy on one side only it runs and is shot at, as before")
	for x in [po, po2, af, mon]:
		x.halt(); x.morale_state = cb.STEADY; x.routs = 0; x.men = x.men_start; x.speed_mult = 1.0; x.gave_up = false; x.prisoners = 0
		x.center = Vector2(40.0 + 200.0 * [po, po2, af, mon].find(x), 40.0)

	print("Infantry in the open does not wait for the bayonet")
	for x in [po, af]:
		x.halt(); x.blocked = false; x.fatigue = 0.0; x.speed_mult = 1.0; x.morale_state = cb.STEADY
		x.men = x.men_start; x.disordered = false; x.withdrawing = false; x.routs = 0; x.gave_up = false; x.prisoners = 0
	po.center = flat; af.center = flat + Vector2(6.0, 0.0)
	cb._fighters = [po, af]
	cb._melee(af, po, 1.0, 1000.0, "", "", "against")
	_check(po.men == po.men_start and af.men == af.men_start and af.morale_state >= cb.RETREATING,
		"beaten in the open, the attackers go back and neither side loses men hand to hand")
	for x in [po, af]:
		x.halt(); x.blocked = false; x.morale_state = cb.STEADY; x.men = x.men_start; x.disordered = false; x.in_melee = false
	po.center = flat; af.center = flat + Vector2(6.0, 0.0)
	cb._melee(af, po, 1.0, 1000.0, " in a village", "", "against")
	_check(af.men < af.men_start and po.men < po.men_start, "in a village both still pay")
	for x in [po, af]:
		x.halt(); x.morale_state = cb.STEADY; x.routs = 0; x.men = x.men_start; x.speed_mult = 1.0; x.disordered = false; x.in_melee = false
		x.center = Vector2(40.0 + 200.0 * [po, af].find(x), 40.0)

	print("Bayonets seldom crossed in a wood or village")
	var bills := {}
	for place in [" in a wood", " in field works"]:
		for x in [po, af]:
			x.halt(); x.blocked = false; x.morale_state = cb.STEADY; x.routs = 0; x.men = x.men_start; x.disordered = false; x.in_melee = false
		po.center = flat; af.center = flat + Vector2(6.0, 0.0)
		cb._fighters = [po, af]
		cb.seed_value = 4242
		cb._melee(af, po, 1000.0, 1.0, place, "", "against")
		bills[place] = po.men_start - po.men
	cb.seed_value = 1866
	cb.events.clear()
	_check(int(bills[" in a wood"]) > 0 and absf(float(bills[" in a wood"]) - cb.COVER_STEEL * float(bills[" in field works"])) <= 2.0,
		"a brigade beaten in a wood pays a third of what it pays beaten in field works (%d against %d)" % [int(bills[" in a wood"]), int(bills[" in field works"])])
	for x in [po, af]:
		x.halt(); x.morale_state = cb.STEADY; x.routs = 0; x.men = x.men_start; x.speed_mult = 1.0; x.disordered = false; x.in_melee = false
		x.center = Vector2(40.0 + 200.0 * [po, af].find(x), 40.0)

	print("Hand-to-hand losses are measured on the smaller body")
	for x in [po, af]:
		x.halt(); x.blocked = false; x.morale_state = cb.STEADY; x.men = x.men_start; x.disordered = false; x.in_melee = false
	po.center = flat; af.center = flat + Vector2(6.0, 0.0)
	af.men = 300
	cb._fighters = [po, af]
	cb._melee(po, af, 1000.0, 1.0, " in a village", "", "against")
	var paid: int = po.men_start - po.men
	_check(paid > 0 and paid <= int(ceil(300 * cb._front_share(af) * 0.15)) + 1,
		"a brigade that overruns 300 men in a village pays on their numbers, not its own (lost %d)" % paid)
	for x in [po, af]:
		x.halt(); x.blocked = false; x.morale_state = cb.STEADY; x.men = x.men_start; x.disordered = false; x.in_melee = false
	po.center = flat; af.center = flat + Vector2(6.0, 0.0)
	po.men = 300
	cb._melee(po, af, 1000.0, 1.0, " in a village", "", "against")
	var paid_d: int = af.men_start - af.men
	_check(paid_d > 0 and paid_d <= int(ceil(300 * cb._front_share(po) * 0.15)) + 1,
		"and a brigade beaten by 300 men loses to their steel no more than they could reach (lost %d)" % paid_d)
	for x in [po, af]:
		x.halt(); x.morale_state = cb.STEADY; x.routs = 0; x.men = x.men_start; x.speed_mult = 1.0; x.disordered = false; x.in_melee = false
		x.center = Vector2(40.0 + 200.0 * [po, af].find(x), 40.0)

	print("Cavalry does not stand in rifle fire")
	var sol = _unit("Brigade Solms", "austria")
	for x in [po, sol]:
		x.halt(); x.blocked = false; x.fatigue = 0.0; x.morale_state = cb.STEADY; x.men = x.men_start
		x.disordered = false; x.withdrawing = false; x.in_melee = false; x.stance = "advance"
	sol.blown = 0
	po.center = flat; po.bearing = 90.0
	sol.center = flat + Vector2(4.0, 0.0); sol.bearing = 270.0
	cb._los_cache.clear()
	cb.resolve([po, sol])
	var words := ""
	for ev in cb.events:
		words += str(ev["text"]) + " "
	cb.events.clear()
	_check(sol.has_order and sol.order_target.x > sol.center.x + 3.0 and words.contains("drawn off out of the fire"),
		"cavalry halted 200 m from formed infantry, with no order to attack, draws off out of the fire")
	_check(sol.march_speed() > 2.5 * po.march_speed(), "and it goes at the trot, well over twice the pace of infantry")
	sol.halt(); sol.center = flat + Vector2(4.0, 0.0); sol.bearing = 270.0; sol.blocked = true; sol.stance = "attack"
	sol.blown = 0; sol.disordered = false; sol.morale_state = cb.STEADY; sol.fatigue = 0.0
	po.halt(); po.men = po.men_start; po.morale_state = cb.STEADY; po.disordered = false
	_check(not cb._draws_off(sol, po), "with an order to attack and able to charge it stays to charge")
	sol.blown = 2
	_check(cb._draws_off(sol, po), "with blown horses it draws off even so")
	sol.halt(); sol.blown = 0; sol.stance = "advance"; sol.blocked = false; sol.men = sol.men_start
	po.men = po.men_start; po.stance = "attack"; po.blocked = true
	cb._fighters = [po, sol]
	cb._assault(po, sol)
	cb.events.clear()
	_check(po.men == po.men_start and sol.men == sol.men_start and sol.has_order,
		"infantry sent at it on foot finds it gone: nobody is lost hand to hand")
	sol.halt(); sol.center = flat + Vector2(2.0, 0.0); sol.stance = "attack"; sol.blocked = true; sol.blown = 0; sol.disordered = false
	po.halt(); po.stance = "attack"; po.blocked = true; po.in_melee = false
	cb._assault(po, sol)
	cb.events.clear()
	_check(po.men == po.men_start and sol.men == sol.men_start and not sol.in_melee,
		"against horsemen who mean to charge, the infantry stands and fires instead of going in on foot")
	for x in [po, sol]:
		x.halt(); x.morale_state = cb.STEADY; x.routs = 0; x.men = x.men_start; x.speed_mult = 1.0; x.disordered = false
		x.in_melee = false; x.blocked = false; x.stance = "advance"; x.blown = 0
		x.center = Vector2(40.0 + 200.0 * [po, sol].find(x), 40.0)

	print("Rifle fire by nerves, fatigue and training")
	var gd = _unit("1st Guard Brigade", "prussia")
	var ln = _unit("7th Brigade", "prussia")
	var au = _unit("Brigade Grivicic", "austria")
	var kept := [ln.fatigue, ln.morale_state, ln.under_fire, gd.fatigue, gd.morale_state, au.fatigue, au.morale_state, ln.rounds]
	for x in [gd, ln, au]:
		x.fatigue = 0.0; x.morale_state = cb.STEADY; x.under_fire = false
	_check(is_equal_approx(cb.aim_factor(ln), 1.0) and is_equal_approx(cb.rate_factor(ln), 1.0), "fresh, steady and not under fire: every shot counts in full")
	ln.under_fire = true
	var in_fire: float = cb.aim_factor(ln)
	ln.under_fire = false; ln.morale_state = cb.SHAKEN
	var shaken_aim: float = cb.aim_factor(ln)
	_check(is_equal_approx(in_fire, 0.75) and is_equal_approx(shaken_aim, 0.5) and is_equal_approx(cb.rate_factor(ln), 1.0),
		"nerves: line infantry under effective fire tells at %d%%, shaken at %d%%, and fires no slower" % [roundi(in_fire * 100.0), roundi(shaken_aim * 100.0)])
	ln.morale_state = cb.STEADY
	var steps := []
	for f in [0.0, 25.0, 55.0, 75.0, 100.0]:
		ln.fatigue = f
		steps.append("%d: aim %d%% rate %d%%" % [int(f), roundi(cb.aim_factor(ln) * 100.0), roundi(cb.rate_factor(ln) * 100.0)])
	print("      fatigue ", ", ".join(steps))
	ln.fatigue = 55.0
	_check(absf(cb.aim_factor(ln) - 0.75) < 0.01, "fatigue: after a 20 km march under full load three shots in four tell (%.2f)" % cb.aim_factor(ln))
	ln.fatigue = 100.0
	_check(is_equal_approx(cb.aim_factor(ln), 0.55) and is_equal_approx(cb.rate_factor(ln), 0.75), "spent men: 55% of the shots tell and they fire at three quarters of the rate")
	var before_rounds: float = ln.rounds
	ln.rounds = ln.rounds_full
	cb._spend(ln, 100.0)
	var spent_tired: float = ln.rounds_full - ln.rounds
	ln.fatigue = 0.0; ln.rounds = ln.rounds_full
	cb._spend(ln, 100.0)
	_check(is_equal_approx(spent_tired, 0.75 * (ln.rounds_full - ln.rounds)), "and spend three quarters of the cartridges")
	for x in [gd, ln, au]:
		x.fatigue = 100.0; x.morale_state = cb.SHAKEN
	_check(cb.aim_factor(gd) > cb.aim_factor(ln) and cb.aim_factor(ln) > cb.aim_factor(au),
		"training: spent and shaken, the Guard tells at %d%%, the line at %d%%, an Austrian line brigade at %d%%" % [
			roundi(cb.aim_factor(gd) * 100.0), roundi(cb.aim_factor(ln) * 100.0), roundi(cb.aim_factor(au) * 100.0)])
	ln.fatigue = kept[0]; ln.morale_state = kept[1]; ln.under_fire = kept[2]; gd.fatigue = kept[3]; gd.morale_state = kept[4]
	au.fatigue = kept[5]; au.morale_state = kept[6]; ln.rounds = kept[7]

	print("No rifle fire through own formed troops")
	var mask_a = _unit("5th Brigade", "prussia")
	var mask_b = _unit("6th Brigade", "prussia")
	var mask_e = _unit("Brigade Grivicic", "austria")
	var mask_at := Vector2(60.0, 30.0)
	var mask_keep := [mask_a.center, mask_b.center, mask_e.center, cb._fighters]
	for x in [mask_a, mask_b, mask_e]:
		x.halt(); x.morale_state = cb.STEADY; x.disordered = false; x.fatigue = 0.0; x.under_fire = false
	mask_e.center = mask_at; mask_a.center = mask_at + Vector2(0.0, 6.0); mask_b.center = mask_at + Vector2(0.0, 8.0)
	cb._fighters = [mask_a, mask_b, mask_e]
	_check(cb.masked(mask_b, mask_e) and not cb.masked(mask_a, mask_e), "a brigade straight behind another is masked by it; the one in front is not")
	cb._rifles_silent = cb.masked(mask_b, mask_e)
	var m_fire: float = cb.fire_per_minute(mask_b, mask_e, 200.0)
	var m_rifles: float = cb._rifle_part
	cb._rifles_silent = false
	var m_clear: float = cb.fire_per_minute(mask_b, mask_e, 200.0)
	_check(m_rifles == 0.0 and m_clear > m_fire, "masked, its rifles are silent (%.1f a minute with its guns only, %.1f in the clear)" % [m_fire, m_clear])
	mask_b.center = mask_at + Vector2(12.0, 6.0)
	_check(not cb.masked(mask_b, mask_e), "beside the front brigade it fires past it")
	mask_a.morale_state = cb.ROUTED
	mask_b.center = mask_at + Vector2(0.0, 8.0)
	_check(not cb.masked(mask_b, mask_e), "broken troops running back mask nobody")
	mask_a.morale_state = cb.STEADY
	mask_a.center = mask_keep[0]; mask_b.center = mask_keep[1]; mask_e.center = mask_keep[2]; cb._fighters = mask_keep[3]

	print("Rifled guns and smooth-bores")
	var pg = _unit("Corps reserve artillery", "prussia")
	var parts: Array = cb.gun_parts(pg)
	_check(parts.size() == 2 and is_equal_approx(float(parts[1][0]) / float(pg.guns), 0.375),
		"six Prussian batteries in sixteen are smooth-bore 12-pounders (%.1f of %d guns)" % [float(parts[1][0]), pg.guns])
	_check(cb.gun_range_factor(2000.0, float(parts[0][2]), float(parts[0][3])) > 0.0 and cb.gun_range_factor(2000.0, float(parts[1][2]), float(parts[1][3])) == 0.0,
		"at 2,000 m the rifled guns fire and the smooth-bores cannot reach")
	_check(cb.gun_range_factor(1200.0, float(parts[1][2]), float(parts[1][3])) == 0.3, "at 1,200 m the smooth-bores are at long range")
	var case_smooth: float = cb.gun_ammo(pg, 300.0, false, false, parts[1][4], float(parts[1][5]))[1]
	var case_rifled: float = cb.gun_ammo(pg, 300.0, false, false, parts[0][4], float(parts[0][5]))[1]
	_check(case_smooth > case_rifled, "their case shot tells more than a rifled gun's (%.2f against %.2f)" % [case_smooth, case_rifled])
	_check(str(cb.gun_ammo(pg, 1000.0, false, false, parts[1][4], float(parts[1][5]))[0]) == "shrapnel"
		and str(cb.gun_ammo(pg, 1000.0, false, false, parts[0][4], float(parts[0][5]))[0]) == "shell",
		"Prussian smooth-bores fire shrapnel at 1,000 m, Prussian rifled guns only shell")
	var ar: Dictionary = game.scenario["ratings"]["austria"]["guns"]
	var pr: Dictionary = game.scenario["ratings"]["prussia"]["guns"]
	_check(is_equal_approx(float(ar["fire"]), float(pr["fire"])), "a Prussian rifled battery and an Austrian 4-pounder battery are rated alike, gun for gun (%.0f)" % float(pr["fire"]))

	print("Falling back on the line of retreat, and through a wood")
	cb.retreat = lines_of_retreat
	var fb = _unit("1st Brigade", "saxony")
	var fb_keep: Vector2 = fb.center
	fb.center = _place("Problus")
	var fb_rear: Vector2 = cb.rear_of(fb)
	var fb_west: Vector2 = cb._away(fb, fb.center + Vector2(-1.0, 0.0), 10.0)
	_check(fb_west.is_equal_approx(fb.center + Vector2(10.0, 0.0)), "pushed from the side away from its line of retreat a body goes straight back")
	var fb_foe: Vector2 = fb.center + (fb_rear - fb.center).normalized().rotated(0.5) * 10.0
	var fb_to: Vector2 = cb._away(fb, fb_foe, 10.0)
	_check(fb_to.distance_to(fb_rear) <= fb.center.distance_to(fb_rear) + 1.0 and fb_to.distance_to(fb_foe) > 10.0,
		"pushed from the side of its line of retreat it slides off across the enemy's front instead of going a kilometre further from home (%.1f km from Königgrätz, was %.1f)" % [
			fb_to.distance_to(fb_rear) / 10.0, fb.center.distance_to(fb_rear) / 10.0])
	fb.center = _place("Swiepwald")
	_check(cb.through_wood(fb), "infantry beaten in a wood is forced back through it, not routed")
	fb.center = _place("Problus") + Vector2(0.0, 12.0)
	_check(not cb.through_wood(fb), "in the open the dice decide as before")
	fb.center = fb_keep
	cb.retreat = {}

	print("Rifles along a parapet")
	var pw = _unit("Brigade Appiano", "austria")
	var pw_keep: Vector2 = pw.center
	var pw_men: int = pw.men
	pw.halt(); pw.blocked = false
	var pw_work: Dictionary = cb.works[2]
	pw.center = pw_work["at"]
	pw.men = int(pw_work["men"])
	_check(is_equal_approx(cb.fire_fraction(pw), cb.PARAPET_FIRE), "as many men as a field work holds all fire from its parapet")
	pw.men = int(pw_work["men"]) * 10
	var pw_share: float = cb.fire_fraction(pw)
	var pw_base: float = float(cb.formation(pw)["fire"])
	_check(is_equal_approx(pw_share, lerpf(pw_base, 1.0, 0.1)), "of a body ten times too big for the work a tenth lines the parapet and the rest stays in its formation (%.2f, in the open %.2f)" % [pw_share, pw_base])
	pw.center = pw_keep; pw.men = pw_men

	print("Rifles along the edge of a wood")
	var we = _unit("Brigade Appiano", "austria")
	var we_keep: Vector2 = we.center
	we.halt(); we.blocked = false
	var we_wood: Dictionary = cb.woods[0]
	we.center = we_wood["at"]
	var we_base: float = float(cb.formation(we)["fire"])
	_check(cb._in_wood(we.center) and is_equal_approx(cb.fire_fraction(we), maxf(we_base, cb.WOOD_EDGE_FIRE)), "infantry halted in a wood fires with just over half its men (%.2f, in the open %.2f)" % [cb.fire_fraction(we), we_base])
	we.has_order = true
	_check(is_equal_approx(cb.fire_fraction(we), we_base), "on the move through the wood it fires as its formation does")
	we.halt(); we.blocked = false
	we.center = we_keep

	print("What guns fire at")
	var gt_a = _unit("3rd Battery Division", "austria")
	var gt_i = _unit("5th Brigade", "prussia")
	var gt_g = _unit("Army reserve artillery", "prussia")
	var gt_keep := [gt_a.center, gt_i.center, gt_g.center]
	var gt_corn: bool = cb.standing_corn
	cb.standing_corn = false
	var gt_at := Vector2(220.0, 215.0)
	for x in [gt_a, gt_i, gt_g]:
		x.halt(); x.blocked = false; x.morale_state = cb.STEADY
	gt_a.center = gt_at; gt_a.bearing = 270.0
	gt_i.center = gt_at + Vector2(-15.0, 0.0); gt_i.bearing = 90.0
	gt_g.center = gt_at + Vector2(-19.0, 6.0); gt_g.bearing = 90.0
	cb._los_cache.clear()
	var gt_all := [gt_a, gt_i, gt_g]
	_check(cb.gap(gt_a, gt_i) < cb.gap(gt_a, gt_g) and cb._target_for(gt_a, gt_all) == gt_i,
		"a battery fires at the infantry standing nearer (%d m) and the enemy's guns behind it (%d m) do not draw its fire" % [roundi(cb.gap(gt_a, gt_i) * 100.0), roundi(cb.gap(gt_a, gt_g) * 100.0)])
	gt_i.center = gt_at + Vector2(-34.0, 0.0)
	gt_g.center = gt_at + Vector2(-27.0, 6.0)
	cb._los_cache.clear()
	_check(cb.gap(gt_a, gt_g) * 100.0 > float(gt_a.gun_rating["effective_m"]) and cb._target_for(gt_a, gt_all) == gt_g,
		"it answers the enemy's guns, beyond its effective range too, while they are the nearest enemy it sees (%d m)" % roundi(cb.gap(gt_a, gt_g) * 100.0))
	gt_i.center = gt_at + Vector2(-15.0 - gt_i.depth * 0.5, 0.0)
	gt_g.center = gt_at + Vector2(-15.0 - gt_g.depth * 0.5, 12.0)
	var on_guns: float = cb.fire_per_minute(gt_a, gt_g, 1500.0)
	var on_foot: float = cb.fire_per_minute(gt_a, gt_i, 1500.0)
	_check(on_guns > 0.0 and on_guns < on_foot * 0.25, "at 1,500 m its shell does a battery in action under a quarter of the harm it does a brigade (%.2f against %.2f a minute)" % [on_guns, on_foot])
	# A gun line fights to its front, and an enemy close by is met wherever he is.
	var gf_spot := Vector2.INF
	for step in 24:
		gt_i.center = gt_at + Vector2(0.0, -15.0).rotated(deg_to_rad(-10.0 + step))
		gt_g.center = gt_at + Vector2(-26.0, 2.0)
		cb._los_cache.clear()
		if cb.sees(gt_a, gt_i) and cb.sees(gt_a, gt_g) and cb._aspect(gt_i, gt_a) > 0 and cb._aspect(gt_g, gt_a) == 0 and cb.gap(gt_a, gt_i) > cb.FACE_REACH:
			gf_spot = gt_i.center
			break
	_check(gf_spot != Vector2.INF and cb.gap(gt_a, gt_i) < cb.gap(gt_a, gt_g) and cb._target_for(gt_a, gt_all) == gt_g,
		"a battery fires at the enemy in front of it (%d m), not at a nearer one off to its flank (%d m)" % [roundi(cb.gap(gt_a, gt_g) * 100.0), roundi(cb.gap(gt_a, gt_i) * 100.0)])
	_check(cb._target_for(gt_a, [gt_a, gt_i]) == gt_i, "with nobody in front it fires at the one on its flank")
	cb._face_enemy(gt_a, gt_all)
	_check(is_equal_approx(gt_a.bearing, 270.0), "and keeps its front while there is somebody before it")
	cb._face_enemy(gt_a, [gt_a, gt_i])
	_check(not is_equal_approx(gt_a.bearing, 270.0), "with nobody in front it changes front to him (now %d degrees)" % roundi(gt_a.bearing))
	gt_a.bearing = 270.0
	gt_i.center = gt_at + (gf_spot - gt_at).normalized() * 9.0
	cb._los_cache.clear()
	_check(cb.gap(gt_a, gt_i) <= cb.FACE_REACH and cb._aspect(gt_i, gt_a) > 0 and cb.sees(gt_a, gt_i) and cb._target_for(gt_a, gt_all) == gt_i, "an enemy inside 1 km is its target wherever he is")
	# Troops that go back in hand front to the enemy again where they halt; men who run do not.
	for state in [cb.STEADY, cb.RETREATING, cb.ROUTED]:
		gt_i.halt(); gt_i.blocked = false; gt_i.center = gt_at + Vector2(-15.0, 0.0); gt_i.bearing = 90.0
		gt_i.morale_state = state
		gt_i.withdrawing = state == cb.STEADY
		gt_i.has_order = true
		gt_i.order_target = gt_i.center + Vector2(-3.0, 0.0)
		gt_i.via = null
		for minute in 60:
			if gt_i.has_order:
				gt_i.advance(60.0)
		var gf_front := absf(gt_i.bearing - 90.0) < 5.0
		_check(not gt_i.has_order and gf_front == (state != cb.ROUTED),
			"%s, halted after going back 300 m, %s" % [{cb.STEADY: "a brigade ordered back", cb.RETREATING: "a brigade beaten back in hand", cb.ROUTED: "a routed brigade"}[state],
			"fronts to the enemy" if state != cb.ROUTED else "still has its back to him"])
	gt_i.halt(); gt_i.morale_state = cb.STEADY; gt_i.withdrawing = false; gt_i.bearing = 90.0
	# Shell on a wood falls on everybody of that side in it.
	var sw_o = _unit("6th Brigade", "prussia")
	var sw_keep: Vector2 = sw_o.center
	sw_o.halt(); sw_o.blocked = false; sw_o.morale_state = cb.STEADY
	var sw_wood: Vector2 = cb.woods[0]["at"]
	gt_i.center = sw_wood
	sw_o.center = sw_wood + Vector2(1.0, 1.0)
	gt_a.center = sw_wood + Vector2(18.0, 0.0)
	var sw_all := [gt_a, gt_i, sw_o]
	var sw_under: Array = cb.shell_falls_on(gt_a, gt_i, sw_all)
	var sw_sum := 0.0
	for entry in sw_under:
		sw_sum += float(entry[1])
	_check(cb.place_at(gt_i.center) != "" and cb.place_at(sw_o.center) == cb.place_at(gt_i.center) and sw_under.size() == 2 and is_equal_approx(sw_sum, 1.0),
		"shell fired at a brigade in a wood falls on both brigades in the wood, by their numbers (%d bodies, shares add to %.2f)" % [sw_under.size(), sw_sum])
	gt_a.center = sw_wood + Vector2(float(cb.CASE_SHOT_M) / 100.0 - 0.5 + gt_i.depth * 0.5, 0.0)
	_check(cb.gap(gt_a, gt_i) * 100.0 <= cb.CASE_SHOT_M and cb.shell_falls_on(gt_a, gt_i, sw_all).size() == 1, "inside case-shot range the guns fire at the body in front of them alone")
	gt_a.center = sw_wood + Vector2(18.0, 0.0)
	sw_o.center = sw_wood + Vector2(60.0, 60.0)
	_check(cb.place_at(sw_o.center) != cb.place_at(gt_i.center) and cb.shell_falls_on(gt_a, gt_i, sw_all).size() == 1, "a brigade outside the wood is not under that fire")
	# Guns shell a wood that somebody of their side knows to be held, without seeing the men in it.
	var sp_eye = _unit("Brigade Kirchsberg", "austria")
	var sp_keep: Vector2 = sp_eye.center
	sp_eye.halt(); sp_eye.morale_state = cb.STEADY
	var sp_all := [gt_a, gt_i, sp_eye]
	var sp_found := false
	for sp_w in cb.woods:
		gt_i.center = sp_w["at"]
		for step in 24:
			var way := Vector2.RIGHT.rotated(TAU * step / 24.0)
			gt_a.center = gt_i.center + way * 17.0
			sp_eye.center = gt_i.center + way.rotated(PI) * 2.0
			cb._los_cache.clear()
			if cb.place_at(gt_i.center) != "" and not cb.sees(gt_a, gt_i) and cb.shells_the_place(gt_a, gt_i, sp_all):
				sp_found = true
				break
		if sp_found:
			break
	_check(sp_found and cb._target_for(gt_a, sp_all) == gt_i, "a battery shells a wood its side knows to be held, though it cannot see the men in it")
	_check(sp_found and cb._target_for(gt_a, [gt_a, gt_i]) == null, "with nobody of its side to see them there it does not")
	var sp_wood: Vector2 = gt_i.center
	gt_i.center = sp_wood + Vector2(60.0, 60.0)
	_check(not cb.shells_the_place(gt_a, gt_i, sp_all), "troops in the open must be seen")
	gt_i.center = sp_wood
	gt_a.center = sp_wood + (gt_a.center - sp_wood).normalized() * ((gt_a.depth + gt_i.depth) * 0.5 + float(cb.CASE_SHOT_M) / 100.0 - 0.5)
	_check(cb.gap(gt_a, gt_i) * 100.0 <= cb.CASE_SHOT_M and not cb.shells_the_place(gt_a, gt_i, sp_all), "inside case-shot range the men must be seen")
	sp_eye.center = sp_keep
	sw_o.center = sw_keep
	gt_a.center = gt_keep[0]; gt_i.center = gt_keep[1]; gt_g.center = gt_keep[2]
	cb.standing_corn = gt_corn
	cb._los_cache.clear()

	print("Per-regiment ratings")
	var wim = _unit("Brigade Wimpffen", "austria")
	var gri = _unit("Brigade Grivicic", "austria")
	print("      Wimpffen (Italian and Ruthenian regiments): morale %.1f; Grivicic (Magyar): melee %.1f" % [
		float(wim.rating["morale"]), float(gri.rating["melee"])])
	_check(float(wim.rating["morale"]) < float(gri.rating["morale"]), "Wimpffen's brigade is shakier than Grivicic's")

	print("Guns on the move are limbered and silent")
	put.call(800.0)
	b8.shells = b8.shells_full
	cb.resolve([b8, po])
	cb.events.clear()
	var fired_to: float = b8.shells
	_check(fired_to < b8.shells_full and cb.fire_per_minute(b8, po) > 0.0, "a battery halted within range of the enemy fires")
	put.call(800.0)
	b8.has_order = true; b8.order_target = spot + Vector2(20.0, 0.0)
	b8.firing = false
	cb.resolve([b8, po])
	cb.events.clear()
	_check(cb.fire_per_minute(b8, po) == 0.0 and b8.shells == fired_to and not b8.firing, "driving, it does not fire and spends no shells")
	_check(po.men == po.men_start, "and its target loses nobody")
	put.call(800.0)
	cb.resolve([b8, po])
	cb.events.clear()
	_check(b8.shells < fired_to, "halted again, it fires again")

	print("A brigade in two lines is not a march column")
	var leib = _unit("Leib Brigade (4th)", "saxony")
	var saxon_fire := float(cb.ratings["saxony"]["formation"]["fire"])
	_check(leib.frontage < leib.depth and not cb.in_march_column(leib) and is_equal_approx(float(cb.formation(leib)["fire"]), saxon_fire),
		"the Leib Brigade, %d m by %d m, fires as a formed brigade" % [roundi(leib.frontage * 100.0), roundi(leib.depth * 100.0)])
	var formed_shape: float = leib.frontage / leib.depth
	leib.set_shape(0.35)
	_check(cb.in_march_column(leib) and float(cb.formation(leib)["fire"]) < saxon_fire, "drawn out on the road it is a march column")
	leib.set_shape(formed_shape)
	var on_road := PackedStringArray()
	for c in game.counters:
		if c.kind == "infantry" and c.active and c != leib and cb.in_march_column(c):
			on_road.append(c.info["name"])
	_check(on_road.is_empty(), "no brigade begins the battle in march column " + ", ".join(on_road))

	print("A force strong enough leaves its own rearguard and goes")
	var small = _unit("21st Brigade", "prussia")
	var small_men: int = small.men
	var small_keep: Vector2 = small.center
	var leib_keep: Vector2 = leib.center
	var leib_front: float = leib.bearing
	var leib_at := Vector2.ZERO
	_stage(small, leib, 240.0, here)
	leib_at = leib.center
	small.morale_state = cb.STEADY
	var way: Vector2 = (small.center - leib.center).normalized()
	cb._fighters = [leib, small]
	var left := {}
	var nearer := false
	var along := true
	for try in [["a quarter", 0.25, 0.0], ["a quarter, on the flank", 0.25, 90.0], ["its equal", 1.0, 0.0]]:
		small.men = int(leib.men * float(try[1]))
		leib.bearing = rad_to_deg(atan2(way.x, -way.y)) + float(try[2])
		left[try[0]] = 0
		cb._los_cache.clear()
		for i in 200:
			cb.seed_value = 8000 + i
			leib.morale_state = cb.STEADY
			leib.disordered = false
			leib.blocked = true
			leib.withdrawing = true
			leib.stance = "advance"
			leib.charge_note = false
			# Its road runs past the enemy, half towards him.
			var road := way.rotated(deg_to_rad(60.0))
			leib.order_march(leib_at + road * 12.0)
			cb._break_off(leib, small)
			if not leib.blocked:
				left[try[0]] += 1
				if float(try[1]) < 0.5:
					var step: Vector2 = Vector2(leib.via) - leib.center
					nearer = nearer or step.dot(way) >= 0.0
					along = along and step.normalized().dot(road) > 0.5
	cb.events.clear()
	cb.seed_value = 1866
	print("      nothing behind it, it got away %s times in 200" % str(left))
	_check(left["a quarter"] == 200, "from an enemy a quarter of its strength it always gets away, with nothing behind it")
	_check(left["a quarter, on the flank"] == 200, "and so it does with him on its flank")
	_check(left["its equal"] < 160, "from its equal it still has to test")
	_check(not nearer and along, "it keeps to its road past him and does not go nearer to him")
	small.men = int(leib.men * 0.25)
	var both = _unit("22nd Brigade", "prussia")
	var both_keep: Vector2 = both.center
	both.center = leib.center - way * 3.0
	both.morale_state = cb.STEADY
	cb._fighters = [leib, small, both]
	_check(not cb.own_rearguard(leib), "with a whole brigade behind it as well it cannot spare a rearguard")
	both.center = both_keep
	small.men = small_men
	small.center = small_keep
	leib.center = leib_keep
	leib.bearing = leib_front
	leib.withdrawing = false
	leib.blocked = false
	leib.via = null
	leib.halt()

	print("A battery that comes up fronts the enemy")
	var ca_a = _unit("3rd Battery Division", "austria")
	var ca_i = _unit("5th Brigade", "prussia")
	var ca_g = _unit("Army reserve artillery", "prussia")
	var ca_keep := [ca_a.center, ca_a.bearing, ca_i.center, ca_g.center]
	var ca_corn: bool = cb.standing_corn
	cb.standing_corn = false
	for x in [ca_a, ca_i, ca_g]:
		x.halt(); x.blocked = false; x.withdrawing = false; x.morale_state = cb.STEADY
	var ca_at := Vector2(220.0, 215.0)
	ca_a.center = ca_at
	ca_a.bearing = 270.0
	ca_g.center = ca_at + Vector2(-26.0, 2.0)
	var ca_all := [ca_a, ca_i, ca_g]
	var ca_found := false
	for step in 24:
		ca_i.center = ca_at + Vector2(0.0, -15.0).rotated(deg_to_rad(-10.0 + step))
		cb._los_cache.clear()
		if cb.sees(ca_a, ca_i) and cb.sees(ca_a, ca_g) and cb._aspect(ca_i, ca_a) > 0 and cb._aspect(ca_g, ca_a) == 0 and cb.gap(ca_a, ca_i) > cb.FACE_REACH:
			ca_found = true
			break
	ca_a.to_front = false
	_check(ca_found and cb._target_for(ca_a, ca_all) == ca_g, "a battery already in action keeps to the enemy in front of it")
	ca_a.order_march(ca_at + Vector2(-20.0, 0.0))
	cb.resolve([ca_a])
	_check(ca_a.to_front, "on the move it has no front")
	ca_a.halt()
	cb._los_cache.clear()
	_check(cb._target_for(ca_a, ca_all) == ca_i, "come up, it takes the nearest enemy, though it drove up facing another way")
	for turn in 6:
		cb._face_enemy(ca_a, ca_all)
	_check(cb._aspect(ca_i, ca_a) == 0 and not ca_a.to_front, "and fronts him (now %d degrees)" % roundi(ca_a.bearing))
	var ca_front: float = ca_a.bearing
	cb._face_enemy(ca_a, ca_all)
	_check(is_equal_approx(ca_a.bearing, ca_front), "that front it keeps")
	ca_a.center = ca_keep[0]
	ca_a.bearing = ca_keep[1]
	ca_a.to_front = false
	ca_i.center = ca_keep[2]
	ca_g.center = ca_keep[3]
	cb.standing_corn = ca_corn
	cb.events.clear()
	# The 49th Regiment's village is a place of its own, not a part of the wood of Sadowa beside it.
	_check(cb.place_at(cb._world([14.5, 10.95])).begins_with("village") and cb.place_at(cb._world([14.7, 11.14])).begins_with("wood"),
		"Ober Dohalitz and the wood beside it are two places")
	_check(cb.place_at(cb._world([13.15, 10.55])).begins_with("village"), "Dohalicka is on the map")

	print("FAILURES: %d" % failures)
	return true
