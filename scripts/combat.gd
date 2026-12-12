extends RefCounted
## Combat, after the combat rules doc (v0.1). Resolved in pulses (3 minutes by default):
##   1. all fire, worked out at once so both sides shoot simultaneously
##   2. casualties, then morale tests for units that crossed a trigger
##   3. assaults: closing tests, then the odds die if both sides stand
##   4. routs, retreats and rallies
## Dice are drawn from a hash of (seed, pulse, unit, roll), so a battle with the same
## seed and the same orders always plays out the same way.
## Not yet modelled: line of sight, ammunition, fatigue, cavalry charge rules,
## commander casualties, brigade break, the staff estimate. Every number is a first guess.

const PULSE_MIN := 3.0
const STEADY := 0
const SHAKEN := 1
const RETREATING := 2
const ROUTED := 3
const STATE_NAMES := ["Steady", "Shaken", "Retreating", "Routed"]
const FIRE_DIE := [0.25, 0.5, 1.0, 1.0, 1.5, 2.0]
const CONTACT := 1.5            # map units (150 m): closer than this, an attack goes in
## Odds dice from the combat doc: one row per force ratio band, one entry per face.
const ODDS_BANDS := [0.5, 0.667, 1.0, 1.5, 2.0, 3.0]
const ODDS_DICE := [
	["AR", "AR", "AP", "AP", "AP", "SO"],
	["AR", "AP", "AP", "SO", "SO", "DB"],
	["AP", "AP", "SO", "SO", "DB", "DB"],
	["AP", "SO", "SO", "DB", "DB", "DR"],
	["SO", "DB", "DB", "DB", "DR", "DR"],
	["DB", "DB", "DR", "DR", "DR", "DR"],
	["DB", "DR", "DR", "DR", "DR", "DS"],
]
## result -> [attacker loss, defender loss, what happened]
const MELEE := {
	"AR": [0.15, 0.03, "the attackers were routed"],
	"AP": [0.10, 0.05, "the attack was repulsed"],
	"SO": [0.05, 0.05, "neither side gave way"],
	"DB": [0.03, 0.10, "the defenders were driven back"],
	"DR": [0.05, 0.15, "the defenders were routed"],
	"DS": [0.03, 0.10, "the defenders were surrounded and surrendered"],
}

var ratings := {}
var seed_value := 0
var pulse := 0
var map_size := Vector2.ZERO
var villages: Array = []        # {"at": Vector2, "r": float}
var woods: Array = []           # {"at": Vector2, "rx": float, "ry": float}
var works: Array = []           # {"at": Vector2, "r": float, "sides": Array}
var events: Array = []          # {"unit": counter, "text": String}; read and cleared by the game


func _init(scenario: Dictionary, size: Vector2) -> void:
	ratings = scenario["ratings"]
	seed_value = int(scenario.get("seed", 1866))
	map_size = size
	var radius := {"village": 2.5, "town": 4.0, "fortress": 6.0}
	for p in scenario["places"]:
		villages.append({"at": _world(p["at"]), "r": radius.get(p["kind"], 2.5)})
	for w in scenario["woods"]:
		woods.append({
			"at": _world(w["at"]), "rx": float(w["radius_km"][0]) * 10.0, "ry": float(w["radius_km"][1]) * 10.0})
	for w in scenario.get("works", []):
		works.append({"at": _world(w["at"]), "r": float(w["radius_km"]) * 10.0, "sides": w["sides"]})


func _world(at: Array) -> Vector2:
	return Vector2(float(at[0]) * 10.0, map_size.y - float(at[1]) * 10.0)


## Give a counter its fighting values from the ratings block.
func equip(u) -> void:
	var side: String = u.info["side"]
	var slot := "infantry"
	if u.kind == "cavalry":
		slot = "cavalry"
	elif u.kind == "artillery" or u.kind == "hq":
		slot = "guns"
	elif ratings[side].has("guard") and str(u.path).contains("Guard"):
		slot = "guard"
	u.rating = ratings[side][slot]
	u.men = int(u.info["men"])
	u.men_start = u.men
	u.guns = int(u.info["guns"])


static func camp(side: String) -> String:
	return "prussia" if side == "prussia" else "austria"


func _fights(u) -> bool:
	return u.active and u.kind != "hq"


## Distance between the nearest edges of two counters, roughly, in map units.
func gap(a, b) -> float:
	var reach: float = (minf(a.frontage, a.depth) + minf(b.frontage, b.depth)) * 0.5
	return maxf(0.0, a.center.distance_to(b.center) - reach)


func nearest_enemy(a, counters: Array, include_routed: bool = true):
	var best = null
	var best_gap := INF
	var mine := camp(a.info["side"])
	for b in counters:
		if not _fights(b) or camp(b.info["side"]) == mine:
			continue
		if not include_routed and b.morale_state == ROUTED:
			continue
		var g := gap(a, b)
		if g < best_gap:
			best_gap = g
			best = b
	return best


## Cover at a point: {"c": small arms factor, "name": text, "works": bool}.
func cover_at(p: Vector2, side: String) -> Dictionary:
	for w in works:
		if w["sides"].has(side) and p.distance_to(w["at"]) <= float(w["r"]):
			return {"c": 0.3, "name": "field works", "works": true}
	for v in villages:
		if p.distance_to(v["at"]) <= float(v["r"]):
			return {"c": 0.4, "name": "a village", "works": false}
	for w in woods:
		var d: Vector2 = p - w["at"]
		if pow(d.x / float(w["rx"]), 2.0) + pow(d.y / float(w["ry"]), 2.0) <= 1.0:
			return {"c": 0.6, "name": "a wood", "works": false}
	return {"c": 1.0, "name": "", "works": false}


## How the unit stands as a firer and as a target: fire fraction and target densities.
func formation(u) -> Dictionary:
	if u.kind == "cavalry":
		return {"name": "cavalry", "fire": 0.0, "d_small": 1.2, "d_art": 1.0}
	if u.kind != "infantry":
		return {"name": "battery", "fire": 0.0, "d_small": 1.0, "d_art": 1.0}
	if u.frontage < u.depth:
		return {"name": "march column", "fire": 0.05, "d_small": 1.5, "d_art": 2.0}
	return ratings[u.info["side"]]["formation"]


func _state_factor(u) -> float:
	var s := 1.0
	if u.has_order and not u.blocked:
		s *= 0.5                                    # moving
	if u.morale_state == SHAKEN:
		s *= 0.75
	if u.disordered:
		s *= 0.5
	return s


func _d6(u, roll: String) -> int:
	return posmod(hash([seed_value, pulse, u.uid, roll]), 6) + 1


func _2d6(u, roll: String) -> int:
	return _d6(u, roll + "a") + _d6(u, roll + "b")


## Casualties per minute that `a` would inflict on `t` at the present range. No dice.
func fire_per_minute(a, t) -> float:
	var range_m := gap(a, t) * 100.0
	var form_t := formation(t)
	var cover := cover_at(t.center, t.info["side"])
	var state := _state_factor(a)
	var total := 0.0
	if a.kind == "infantry" and range_m <= float(a.rating["long_m"]):
		var r := 0.3
		if range_m <= 100.0:
			r = 1.5
		elif range_m <= float(a.rating["effective_m"]):
			r = 1.0
		# In a brigade counter only the leading battalions can bring their rifles to bear.
		var front := 0.5 if int(a.info["battalion_count"]) > 1 else 1.0
		var firers: float = a.men * float(formation(a)["fire"]) * front
		total += firers / 100.0 * float(a.rating["fire"]) * r * float(form_t["d_small"]) * float(cover["c"]) * state
	if a.guns > 0:
		var g: Dictionary = ratings[a.info["side"]]["guns"]
		if range_m <= float(g["long_m"]):
			var r := 0.3
			if range_m <= 1000.0:
				r = 1.2
			elif range_m <= float(g["effective_m"]):
				r = 1.0
			var in_cover: bool = float(cover["c"]) < 1.0
			var ammo := 1.0 if in_cover else 0.8                      # common shell
			if range_m <= 400.0:
				ammo = 1.0 if in_cover else 3.0                       # canister
			elif range_m >= 500.0 and range_m <= 1500.0 and not in_cover:
				ammo = 1.3                                            # shrapnel
			var shelter := 0.5 if cover["works"] else 1.0
			total += a.guns * float(g["fire"]) / 16.0 * r * ammo * float(form_t["d_art"]) * shelter * state
	return total


func _say(u, text: String) -> void:
	events.append({"unit": u, "text": text})


func _morale_target(u, modifier: int) -> int:
	var t := int(u.rating["morale"]) + 2 + modifier
	t -= int(floor(10.0 * (1.0 - float(u.men) / float(maxi(1, u.men_start)))))   # -1 per 10% lost
	if u.morale_state >= SHAKEN:
		t -= 1
	if u.disordered:
		t -= 1
	if float(cover_at(u.center, u.info["side"])["c"]) < 1.0:
		t += 1
	return t


## 2d6 at or under the target passes. Returns 0 on a pass, otherwise the margin of failure.
func morale_test(u, roll_name: String, modifier: int = 0) -> int:
	var roll := _2d6(u, roll_name)
	if roll == 12:
		return 9
	return maxi(0, roll - _morale_target(u, modifier))


func _away(u, from: Vector2, distance: float) -> Vector2:
	var dir: Vector2 = (u.center - from).normalized()
	if dir == Vector2.ZERO:
		dir = -u.forward()
	var p: Vector2 = u.center + dir * distance
	return Vector2(clampf(p.x, 0.5, map_size.x - 0.5), clampf(p.y, 0.5, map_size.y - 0.5))


func _fall_back(u, from: Vector2, rout: bool) -> void:
	u.disordered = true
	u.blocked = false
	u.stance = "advance"
	u.deploy_ratio = 0.0
	u.quiet = 0
	if rout:
		u.morale_state = ROUTED
		u.routs += 1
		u.speed_mult = 2.0
		if u.kind == "artillery" and u.guns > 0:
			u.guns = 0                              # the guns are abandoned
		u.order_march(_away(u, from, 15.0))
	else:
		u.morale_state = RETREATING
		u.speed_mult = 1.0
		u.order_march(_away(u, from, 3.0))


func _apply_morale(u, margin: int, from: Vector2, cause: String) -> void:
	if margin <= 0 or u.morale_state >= RETREATING:
		return
	if margin <= 2:
		if u.morale_state == STEADY:
			u.morale_state = SHAKEN
			_say(u, "%s is shaken %s." % [u.info["name"], cause])
	elif margin <= 4:
		_fall_back(u, from, false)
		_say(u, "%s is falling back %s." % [u.info["name"], cause])
	else:
		_fall_back(u, from, true)
		_say(u, "%s has broken and is running %s." % [u.info["name"], cause])
	u.dirty = true


func _lose(u, men: int) -> int:
	var lost := clampi(men, 0, maxi(0, u.men - 1))
	u.men -= lost
	u.dirty = true
	return lost


func _melee_value(u) -> float:
	var v: float = u.men * float(u.rating["melee"])
	if u.disordered:
		v *= 0.5
	if u.morale_state == SHAKEN:
		v *= 0.75
	return v


## Is `a` on the flank or rear of `d`? 0 = front, 1 = flank, 2 = rear.
func _aspect(a, d) -> int:
	var to_a: Vector2 = (a.center - d.center).normalized()
	var facing := to_a.dot(d.forward())
	if facing < -0.5:
		return 2
	if facing < 0.5:
		return 1
	return 0


func _assault(a, d) -> void:
	var name_a: String = a.info["name"]
	var name_d: String = d.info["name"]
	# Attacker's closing test: -1 for every 5% lost to fire in this pulse.
	var hurt := int(floor(20.0 * float(a.lost_pulse) / float(maxi(1, a.men + a.lost_pulse))))
	var fail_a := morale_test(a, "close", -hurt)
	if fail_a >= 3:
		_fall_back(a, d.center, false)
		_say(a, "%s's attack on %s broke up under fire before contact." % [name_a, name_d])
		return
	if fail_a >= 1:
		return                                      # stalls 100 m short and tries again next pulse
	var cover := cover_at(d.center, d.info["side"])
	var aspect := _aspect(a, d)
	var va: float = _melee_value(a) * float([1.0, 1.5, 2.0][aspect])
	var vd := _melee_value(d)
	if cover["works"]:
		vd *= 2.0
	elif float(cover["c"]) <= 0.4:
		vd *= 1.5
	# Defender's closing test.
	var mod_d := 0
	if va >= 2.0 * vd:
		mod_d -= 1
	if aspect > 0:
		mod_d -= 2
	if float(cover["c"]) < 1.0:
		mod_d += 1                                  # morale_test already adds 1 for cover: +2 in all
	var steady: bool = d.morale_state == STEADY and not d.disordered
	if steady and d.kind == "infantry" and ratings[d.info["side"]]["formation"]["breech"]:
		mod_d += 1
	if steady and d.kind == "infantry" and a.kind == "cavalry" and aspect == 0:
		mod_d += 2
	var where := " in %s" % cover["name"] if str(cover["name"]) != "" else ""
	var side_text: String = ["", " in flank", " in rear"][aspect]
	var fail_d := morale_test(d, "stand", mod_d)
	if fail_d >= 1:
		_fall_back(d, a.center, fail_d >= 5)
		a.disordered = true
		a.blocked = false
		a.dirty = true
		_say(a, "%s attacked %s%s%s, who gave way before contact." % [name_a, name_d, where, side_text])
		_say(d, "%s gave way before %s's attack%s." % [name_d, name_a, side_text])
		return
	# Both stand: the odds die.
	var odds := va / maxf(1.0, vd)
	var band := 0
	while band < ODDS_BANDS.size() and odds >= float(ODDS_BANDS[band]):
		band += 1
	var result: String = ODDS_DICE[band][_d6(a, "odds") - 1]
	var row: Array = MELEE[result]
	var lost_a := _lose(a, int(round(a.men * float(row[0]))))
	var lost_d := _lose(d, int(round(d.men * float(row[1]))))
	a.disordered = true
	d.disordered = true
	match result:
		"AR":
			_fall_back(a, d.center, true)
		"AP":
			_fall_back(a, d.center, false)
			a.morale_state = RETREATING
		"DB":
			_fall_back(d, a.center, false)
			a.blocked = false
		"DR":
			_fall_back(d, a.center, true)
			a.blocked = false
		"DS":
			d.prisoners += _lose(d, int(round(d.men * 0.4)))
			_fall_back(d, a.center, true)
			a.blocked = false
	var text := "%s against %s%s%s at odds of %.1f to 1: %s. Losses %d and %d." % [
		name_a, name_d, where, side_text, odds, row[2], lost_a, lost_d]
	_say(a, text)
	_say(d, text)


## One combat pulse over every counter on the map.
func resolve(counters: Array) -> void:
	pulse += 1
	var fighters: Array = []
	for u in counters:
		if _fights(u):
			fighters.append(u)
			u.lost_pulse = 0
			if u.firing:
				u.firing = false
				u.dirty = true

	# 1. Fire, all worked out from the same positions.
	var damage := {}
	var shooter := {}
	for a in fighters:
		if a.morale_state >= RETREATING or (a.kind != "infantry" and a.guns <= 0):
			continue
		var t = nearest_enemy(a, fighters)
		if t == null:
			continue
		var per_minute := fire_per_minute(a, t)
		if per_minute <= 0.0:
			continue
		var hits: float = per_minute * PULSE_MIN * float(FIRE_DIE[_d6(a, "fire") - 1])
		damage[t] = float(damage.get(t, 0.0)) + hits
		shooter[t] = a
		a.firing = true
		a.fire_at = t.center
		a.dirty = true

	# 2. Casualties and morale.
	for t in damage:
		var before: int = t.men
		var hits: float = damage[t]
		if t.kind == "artillery":
			t.gun_damage += hits
			while t.gun_damage >= 10.0 and t.guns > 0:
				t.gun_damage -= 10.0
				t.guns -= 1
			hits *= 0.5
		var lost := _lose(t, int(round(hits)))
		t.lost_pulse = lost
		t.quiet = 0
		var was: float = 1.0 - float(before) / float(maxi(1, t.men_start))
		var now: float = 1.0 - float(t.men) / float(maxi(1, t.men_start))
		var trigger: bool = lost >= 0.1 * before
		for mark in [0.25, 0.5]:
			if was < mark and now >= mark:
				trigger = true
		if trigger:
			_apply_morale(t, morale_test(t, "fire"), shooter[t].center, "under fire")

	# 3. Assaults by units that are in contact with orders to attack.
	for a in fighters:
		if not a.blocked or a.morale_state >= RETREATING:
			continue
		var d = nearest_enemy(a, fighters, false)
		if d == null or gap(a, d) > CONTACT:
			a.blocked = false                       # nothing in the way any more: march on
			continue
		if a.stance == "attack" and a.morale_state == STEADY:
			_assault(a, d)

	# 4. Rout, rally and recovery.
	for u in fighters:
		u.quiet += 1
		if u.men < 0.1 * u.men_start and u.morale_state != ROUTED:
			_fall_back(u, u.center + u.forward(), true)
			_say(u, "%s is spent as a fighting force." % u.info["name"])
		if u.morale_state == ROUTED:
			u.missing += _lose(u, int(round(u.men * 0.02)))
			if u.quiet >= 2 and morale_test(u, "rally", -2 * u.routs) == 0:
				u.morale_state = SHAKEN
				u.speed_mult = 1.0
				u.halt()
				_say(u, "%s has rallied." % u.info["name"])
		elif u.morale_state == RETREATING and not u.has_order:
			u.morale_state = SHAKEN
			u.dirty = true
		elif u.morale_state == SHAKEN and u.quiet >= 4:
			u.morale_state = STEADY
			u.dirty = true
		if u.disordered and u.quiet >= 2 and not u.has_order:
			u.disordered = false
			u.dirty = true
	for u in fighters:
		if u.dirty:
			u.dirty = false
			u.rebuild()
