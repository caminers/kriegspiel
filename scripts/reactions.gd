extends RefCounted
## Local initiative: what the commanders on the spot do about an enemy without waiting for
## orders, after "Initiative without orders" in the orders and command rules. Run by combat.gd
## at the end of every pulse, for both sides, so the player never has to micromanage it:
##   1. Alarm. A brigade that sees a formed enemy closing on it reports up the chain.
##   2. Counter-charge. A steady brigade with the enemy stalled in front of it may go in with
##      the bayonet (cavalry: charge). The brigadier tests on Aggression; national doctrine
##      adds or subtracts (Austrian shock tactics +1, Prussian and Saxon fire tactics -2).
##   3. Support. An uncommitted brigade near a hard-pressed neighbour may move up to help.
##      The brigadier tests on Initiative and his army's habit of acting unasked. One who
##      fails reports the trouble and asks for orders instead. So does one whose neighbour
##      belongs to another corps, unless his army's habit of initiative is high.
##      With the neighbour out of the fight he goes back, if he is alone in front of an
##      enemy of twice his strength.
##   4. Afterwards the unit goes back to the ground it was given.
## A unit that is carrying out an order is never diverted. "Hold" at freedom level 1 forbids
## leaving the position at all; at level 2 it allows the counter-charge only.
## What the 1866 record supports for each rule, and which numbers are judgement, is set out in
## docs/design/combat-rules.md ("Local initiative and defender reactions") and
## research/defender-reactions-1866.md.

const ALARM_REACH := 10.0       # map units (1 km): a closing enemy nearer than this is reported
const ALARM_REPEAT := 10        # pulses before the same brigade raises the alarm again
const ALARM_SHARE := 0.1        # ... and only about an enemy at least a tenth of its own strength
const PRESSED_REACH := 3.0      # a formed enemy within 300 m makes a unit "engaged"
const PRESSED_SHARE := 0.6      # hard pressed: enemy within 500 m at 60% of its own strength or more
const SUPPORT_REACH := 15.0     # supports come from within 1.5 km
const OWN_FRONT := 6.0          # a unit with a formed enemy within 600 m of itself stays put
const COUNTER_LEASH := 4.0      # a counter-charge follows up no further than 400 m
const SUPPORT_LEASH := 20.0
const ALONE_REACH := 4.0        # who stands in front of a support, and beside it: within 400 m
const ALONE_ODDS := 2.0         # a support left alone in front of this many times its strength goes back
const COUNTER_PULSES := 2       # pulses a counter-charge is kept up
const CALM_PULSES := 2          # quiet pulses before a support goes home
const RETEST_PULSES := 5        # a brigadier who decided against moving up thinks again after 15 minutes
const BAYONET_AT := 7           # Aggression plus doctrine at which a support attacks instead of firing
const MIN_ODDS := 0.67          # nobody counter-charges at worse odds than 2 to 3
const SHOCK := {"austria": 1, "saxony": -2, "prussia": -2}
const HABIT := {"high": 1, "medium": 0, "low": -1}
const COMPASS := ["north", "north-east", "east", "south-east", "south", "south-west", "west", "north-west"]

var combat = null
var counter_on := 1.0           # switches and scales, so a test batch can try the rules apart
var support_on := 1.0
var shock_scale := 1.0
var support_leash := SUPPORT_LEASH
var state := {}                 # unit -> what it is doing on its own initiative
var holds := {}                 # unit -> freedom level of a standing order to hold
var _alarmed := {}              # brigade -> pulse of its last alarm
var _refused := {}              # unit -> the enemy its commander decided not to counter-charge
var _declined := {}             # unit -> pulse at which its commander last decided against acting
var _asked := {}                # unit -> pulse at which its commander last asked for orders


func _init(p_combat) -> void:
	combat = p_combat


## Orders from above end anything a unit was doing on its own, and set how far it may act.
func note_order(units: Array, task: String, level: int) -> void:
	for u in units:
		state.erase(u)
		_declined.erase(u)
		_refused.erase(u)
		if task == "hold":
			holds[u] = level
		else:
			holds.erase(u)


func reacting(u) -> String:
	return str(state[u]["mode"]) if state.has(u) else ""


func tick(fighters: Array) -> void:
	for u in state.keys():
		if not is_instance_valid(u) or not u.active:
			state.erase(u)
	_carry_on(fighters)
	_alarms(fighters)
	if counter_on > 0.0:
		_counter_charges(fighters)
	if support_on > 0.0:
		_supports(fighters)


# ---------------------------------------------------------------- helpers ----

func _mine(a, b) -> bool:
	return combat.camp(a.info["side"]) == combat.camp(b.info["side"])


func _formed(u) -> bool:
	return u.morale_state < combat.RETREATING


func _leader(u) -> Dictionary:
	return combat.brigade_of(u).leader


func _who(u) -> String:
	return str(_leader(u)["name"])


func _shock(side: String) -> int:
	return roundi(float(SHOCK.get(side, 0)) * shock_scale)


func _in_works(u) -> bool:
	return bool(combat.cover_for(u)["works"])


func _in_cover(u) -> bool:
	return float(combat.cover_for(u)["c"]) < 1.0


func _hold_level(u) -> int:
	if holds.has(u):
		return int(holds[u])
	var b = combat.brigade_of(u)
	return int(holds[b]) if holds.has(b) else 5


## Halted, in hand and free to act: not marching on an order, not already doing something
## on its own, not shaken, not disordered, not spent.
func _free(u) -> bool:
	if u.kind != "infantry" and u.kind != "cavalry":
		return false
	if u.has_order or u.blocked or state.has(u):
		return false
	if u.morale_state != combat.STEADY or u.disordered or combat.brigade_of(u).broken:
		return false
	return combat.fatigue_state(u) != combat.EXHAUSTED


func _test(u, roll_name: String, target: int) -> bool:
	var roll: int = combat._2d6(u, roll_name)
	return roll != 12 and roll <= target


func _compass(from: Vector2, to: Vector2) -> String:
	var d := to - from
	var deg := fposmod(rad_to_deg(atan2(d.x, -d.y)), 360.0)
	return COMPASS[int(round(deg / 45.0)) % 8]


func _arm(e) -> String:
	if e.kind == "cavalry":
		return "cavalry"
	return "guns" if e.kind == "artillery" else "infantry"


func _go(u, target: Vector2, stance: String, in_contact: bool) -> void:
	u.stance = stance
	u.blocked = in_contact
	u.order_march(target)


func _start(u, mode: String, enemy, friend) -> void:
	state[u] = {
		"mode": mode, "home": u.center, "bearing": u.bearing, "enemy": enemy, "friend": friend,
		"since": combat.pulse, "set": u.order_target, "calm": 0}


func _send_home(u) -> void:
	var st: Dictionary = state[u]
	if u.center.distance_to(st["home"]) < 0.5:
		state.erase(u)
		u.stance = "advance"
		u.blocked = false
		u.halt()
		return
	st["mode"] = "return"
	_go(u, st["home"], "advance", false)
	st["set"] = u.order_target


## Are the formed enemy within 400 m at least ALONE_ODDS times the men of its own side there?
func _left_alone(u, fighters: Array) -> bool:
	var own := 0
	var against := 0
	for f in fighters:
		if not f.kind in ["infantry", "cavalry"] or not _formed(f) or combat.gap(u, f) > ALONE_REACH:
			continue
		if _mine(u, f):
			own += f.men
		else:
			against += f.men
	return against >= ALONE_ODDS * own


## Back to its own ground from in front of an enemy too strong for it. In contact it has to
## break off first, like any other body ordered back.
func _draw_back(u, friend, in_contact: bool) -> void:
	combat.events.append({
		"unit": u, "reaction": "draw_back",
		"text": "%s takes %s back: %s is out of the fight and he is alone in front of a much stronger enemy." % [
			_who(u), u.info["name"], friend.info["name"] if is_instance_valid(friend) else "the neighbour he came to help"]})
	_send_home(u)
	if state.has(u):
		u.withdrawing = true
		u.blocked = in_contact


func _stay(u) -> void:
	state.erase(u)
	u.stance = "advance"
	u.withdrawing = false
	u.blocked = false
	u.halt()


# ------------------------------------------------- units already reacting ----

func _carry_on(fighters: Array) -> void:
	for u in state.keys():
		var st: Dictionary = state[u]
		if u.morale_state >= combat.RETREATING or combat.brigade_of(u).broken:
			state.erase(u)                              # beaten: combat has it now
			continue
		if u.has_order and u.order_target != st["set"]:
			state.erase(u)                              # someone has given it an order since
			continue
		var close = combat._formed_enemy_near(u, combat.storm_reach(u), false)
		match str(st["mode"]):
			"return":
				if close != null and not u.withdrawing:
					_stay(u)                            # caught on the way back: turn and face him
				elif not u.has_order:
					u.withdrawing = false
					u.bearing = float(st["bearing"])
					state.erase(u)
					u.rebuild()
			"counter":
				var far: bool = u.center.distance_to(st["home"]) > COUNTER_LEASH
				if combat.pulse - int(st["since"]) >= COUNTER_PULSES or far or u.morale_state != combat.STEADY:
					if close != null:
						_stay(u)                        # still locked with him: fight it out here
					else:
						_send_home(u)
			"support":
				var foe = st["enemy"]
				var friend = st["friend"]
				var friend_ok: bool = is_instance_valid(friend) and friend.active
				var gone: bool = not is_instance_valid(foe) or not foe.active or not _formed(foe)
				if not gone and combat.gap(u, foe) > OWN_FRONT and not (friend_ok and combat.gap(friend, foe) <= OWN_FRONT):
					gone = true                             # he has drawn off: no chasing him across the field
				if gone:
					foe = combat._formed_enemy_near(u, PRESSED_REACH + 2.0, false)
					if foe == null and friend_ok:
						foe = combat._formed_enemy_near(friend, PRESSED_REACH + 2.0, false)
					st["enemy"] = foe
				if foe == null:
					st["calm"] = int(st["calm"]) + 1
					if int(st["calm"]) >= CALM_PULSES:
						_send_home(u)
					continue
				st["calm"] = 0
				# He came to help his neighbour. With the neighbour out of it he may follow an
				# enemy he can deal with, but not alone after one of twice his strength.
				if (not friend_ok or combat.gap(friend, foe) > OWN_FRONT) and _left_alone(u, fighters):
					_draw_back(u, friend, close != null)
				elif u.center.distance_to(st["home"]) > support_leash:
					if u.has_order and not u.blocked:
						u.halt()                        # far enough from its own ground
				elif u.has_order and not u.blocked:
					u.order_target = foe.center         # keep after him as he moves
					st["set"] = u.order_target


# ------------------------------------------------------------------ alarm ----

func _alarms(fighters: Array) -> void:
	for u in fighters:
		if u.kind == "artillery" or not _formed(u) or u.has_order:
			continue
		var b = combat.brigade_of(u)
		if _alarmed.has(b) and combat.pulse - int(_alarmed[b]) < ALARM_REPEAT:
			continue
		var foe = null
		var best := ALARM_REACH
		for e in fighters:
			if _mine(u, e) or not _formed(e) or not e.has_order or e.blocked:
				continue
			if e.men < ALARM_SHARE * u.men and e.kind != "cavalry":
				continue
			var g: float = combat.gap(u, e)
			# Only the troops he is making for: within 30 degrees of his line of march.
			var heading: Vector2 = (e.order_target - e.center).normalized()
			if g > best or heading.dot((u.center - e.center).normalized()) < 0.87:
				continue
			if combat.sees(u, e):
				best = g
				foe = e
		if foe == null:
			continue
		_alarmed[b] = combat.pulse
		var what := "about %s enemy %s" % [combat._hundreds(foe.men), _arm(foe)]
		if foe.kind == "artillery":
			what = "%d enemy guns" % foe.guns
		combat.events.append({
			"unit": u, "alarm": foe,
			"text": "%s reports %s advancing on %s from the %s, %d m off. He is standing to arms." % [
				_who(u), what, b.info["name"], _compass(u.center, foe.center), int(round(best * 10.0)) * 10]})


# --------------------------------------------------------- counter-charge ----

## Odds a brigadier can judge by eye: his men against theirs, as the assault would count them.
func _odds(u, e) -> float:
	var va: float = combat._melee_value(u, u.lance if u.kind == "cavalry" else 0.0)
	va *= float([1.0, 1.5, 2.0][combat.taken_in(u, e)])
	var vd: float = 0.0 if e.kind == "artillery" else combat._melee_value(e) * combat._cover_melee(combat.cover_for(e, u.center))
	return va / maxf(1.0, vd)


func _counter_charges(fighters: Array) -> void:
	for u in fighters:
		if not _free(u) or _hold_level(u) <= 1 or _in_works(u):
			continue
		var horse: bool = u.kind == "cavalry"
		if horse and not combat._can_charge(u):
			continue
		var e = combat._formed_enemy_near(u, combat.CHARGE_REACH if horse else combat.storm_reach(u), false)
		if e == null or not combat.sees(u, e):
			continue
		var odds := _odds(u, e)
		if odds < MIN_ODDS:
			continue
		var side: String = u.info["side"]
		var shaky: bool = e.disordered or e.morale_state == combat.SHAKEN
		# He makes up his mind once about the enemy in front of him, and thinks again only if
		# that enemy starts to waver or another takes his place.
		if _refused.has(u) and _refused[u]["enemy"] == e and (bool(_refused[u]["shaky"]) or not shaky):
			continue
		var target: int = combat._attr(_leader(u), side, "aggression") + _shock(side)
		target -= maxi(0, combat._attr(_leader(u), side, "caution") - 6)
		if odds >= 1.5:
			target += 1
		if shaky:
			target += 1
		if _in_cover(u):
			target -= 2                                 # men behind walls and trees are loth to leave them
		if _hold_level(u) <= 2:
			target -= 1
		if horse and e.kind == "infantry" and not shaky and combat.taken_in(u, e) == 0:
			target -= 3                                 # formed infantry, from the front
		if not _test(u, "counter", target):
			_refused[u] = {"enemy": e, "shaky": shaky}
			continue
		_go(u, e.center, "attack", true)
		_start(u, "counter", e, null)
		combat.events.append({
			"unit": u, "reaction": "counter",
			"text": "%s %s %s on his own initiative." % [
				_who(u), "leads %s in a charge against" % u.info["name"] if horse
				else "takes %s forward with the bayonet against" % u.info["name"], _enemy_words(e)]})


func _enemy_words(e) -> String:
	return "the enemy %s in front of him (%s)" % [_arm(e), e.info["name"]]


# ---------------------------------------------------------------- support ----

func _same_formation(a, b) -> bool:
	var n: int = mini(mini(a.path.size(), b.path.size()), 2)
	for i in n:
		if str(a.path[i]) != str(b.path[i]):
			return false
	return n > 0


func _same_division(a, b) -> bool:
	if combat.brigade_of(a) == combat.brigade_of(b):
		return true
	return a.path.size() >= 3 and a.path == b.path and str(a.path[2]) != ""


## The enemy pressing a unit, or null if it is not hard pressed.
func _pressing(f, fighters: Array):
	var reach: float = PRESSED_REACH if _formed(f) else PRESSED_REACH + 2.0
	var foe = combat._formed_enemy_near(f, reach, false)
	if foe == null:
		return null
	if not _formed(f) or f.morale_state == combat.SHAKEN or f.in_melee or f.kind == "artillery":
		return foe
	var men := 0
	for e in fighters:
		if not _mine(f, e) and _formed(e) and e.kind != "artillery" and combat.gap(f, e) <= PRESSED_REACH + 2.0:
			men += e.men
	return foe if men >= PRESSED_SHARE * f.men else null


func _supports(fighters: Array) -> void:
	var helped := {}                                    # friend -> supports already on their way
	for s in state:
		var st: Dictionary = state[s]
		if str(st["mode"]) == "support" and st["friend"] != null:
			helped[st["friend"]] = int(helped.get(st["friend"], 0)) + 1
	for f in fighters:
		if f.kind == "hq" or int(helped.get(f, 0)) >= 1:
			continue
		if state.has(f) and str(state[f]["mode"]) != "return":
			continue                                    # he is attacking, not being attacked
		var foe = _pressing(f, fighters)
		if foe == null:
			continue
		var near: Array = []
		for s in fighters:
			if s == f or not _mine(s, f) or not _free(s) or _hold_level(s) <= 2 or _in_works(s):
				continue
			var d: float = s.center.distance_to(f.center)
			if d > SUPPORT_REACH or (not _same_formation(s, f) and d > SUPPORT_REACH * 0.5):
				continue
			if combat._formed_enemy_near(s, OWN_FRONT, false) != null:
				continue                                # has its own front to mind
			if _declined.has(s) and combat.pulse - int(_declined[s]) < RETEST_PULSES:
				continue
			near.append([d, s])
		near.sort_custom(func(x, y): return float(x[0]) < float(y[0]))
		for entry in near.slice(0, 2):
			var s = entry[1]
			var side: String = s.info["side"]
			var horse: bool = s.kind == "cavalry"
			var shaky: bool = foe.disordered or foe.morale_state == combat.SHAKEN or foe.in_melee
			if horse and not (combat._can_charge(s) and (
					foe.kind != "infantry" or shaky or combat.taken_in(s, foe) > 0)):
				continue                                # no opening for horsemen
			var habit: String = str(combat.nations[side].get("initiative", "medium"))
			var target: int = combat._attr(_leader(s), side, "initiative") + 1
			target += int(HABIT.get(habit, 0))
			if _same_division(s, f):
				target += 1
			# Troops of another corps: only an army in the habit of acting unasked marches to
			# them. Elsewhere the commander reports and asks for orders (Ramming at Chlum).
			var own_corps: bool = _same_formation(s, f) or habit == "high"
			if not own_corps or not _test(s, "support", target):
				_declined[s] = combat.pulse
				if not _asked.has(s) or combat.pulse - int(_asked[s]) >= ALARM_REPEAT:
					_asked[s] = combat.pulse
					combat.events.append({
						"unit": s, "reaction": "ask", "friend": f,
						"text": "%s reports %s hard pressed to the %s of %s and asks for orders." % [
							_who(s), f.info["name"], _compass(s.center, f.center), s.info["name"]]})
				continue
			var bayonet: bool = horse or (
				combat._attr(_leader(s), side, "aggression") + _shock(side) >= BAYONET_AT)
			_go(s, foe.center, "attack" if bayonet else "advance", false)
			_start(s, "support", foe, f)
			combat.events.append({
				"unit": s, "reaction": "support",
				"text": "%s is bringing %s up to support %s, on his own initiative%s." % [
					_who(s), s.info["name"], f.info["name"],
					", and means to attack" if bayonet else ""]})
			break
