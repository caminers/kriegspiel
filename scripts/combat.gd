extends RefCounted
## Combat, after the combat rules doc (v0.1). Resolved in pulses (3 minutes by default):
##   1. marching fatigue; all fire, worked out at once so both sides shoot simultaneously
##   2. casualties, then morale tests for units that crossed a trigger
##   3. assaults and cavalry charges: closing tests, then the odds die if both sides stand
##   4. pursuit, routs, retreats, rallies, rest and ammunition resupply
##   5. commanders under fire, then brigade break tests
## Dice are drawn from a hash of (seed, pulse, unit, roll), so a battle with the same
## seed and the same orders always plays out the same way.
## Modelled since v6: line of sight, ammunition, fatigue, cavalry charges and pursuit,
## commander casualties, brigade break, the staff estimate, the Leadership attribute and
## a rating for every regiment. Every number is a first guess for playtesting.

const Reactions := preload("res://scripts/reactions.gd")

const PULSE_MIN := 3.0
const STEADY := 0
const SHAKEN := 1
const RETREATING := 2
const ROUTED := 3
const STATE_NAMES := ["Steady", "Shaken", "Retreating", "Routed"]
const FIRE_DIE := [0.25, 0.5, 1.0, 1.0, 1.5, 2.0]
# Infantry narrower than this share of its own depth is in march column. The game draws a
# march column at 0.35 and no brigade formed to fight is below 0.98; half lies between the two
# (research/breaking-off-from-a-weaker-enemy-1866.md).
const MARCH_COLUMN := 0.5
const OFF_FRONT := 0.5          # fire at a target outside the 120 degree front arc
## A firing line is not shooting all the time. In a hot fight (the enemy coming on, or the
## first minutes) it fires at this share of its best rate: set so that Prussian infantry empties
## a 60-round pouch in 45 minutes at point blank, as three Guard companies did in Rosberitz
## (staff history pp. 261-262; tests/fire_episodes.gd, episode 2).
## Guns hurt troops an eighth as much as the first guess (Fire / 16) had it (calibrated against
## Königgrätz, December 2026).
const RIFLE_TEMPO := 0.44
## Once two halted bodies have been firing at each other for SLACK_AFTER pulses, the men have gone
## to ground and the fire slackens to SLACK of the hot rate, in rounds and in effect, until either
## side moves. The record says this happened and not by how much: SLACK is set so that a brigade
## holding a wood for six hours against two brigades loses no more than the 7th Division did in
## the Swiepwald (15%, assaults and guns included; tests/fire_episodes.gd, episode 3).
## SLACK_AFTER is a guess.
const SLACK_AFTER := 2
const SLACK := 0.25
## A village shelters the men who can line its edge and houses: two ranks at 0.75 m a file round
## its edge. For the game's 250 m villages that is about 4,200 men, which is the largest
## garrison in the 1866 cases read (Problus, 3 3/4 battalions).
const VILLAGE_MEN_PER_M := 2.67
const GUN_DIVISOR := 128.0
## Men who slip away from a routed unit: a share each pulse, up to a share of the unit, and
## half of them find their way back when it rallies.
const STRAGGLE_RATE := 0.002
const STRAGGLE_CAP := 0.10
const STRAGGLE_RETURN := 0.5
## Prisoners: routed troops with formed enemy infantry on top of them are taken, a share each
## pulse for a few pulses; the remnant of a wrecked unit lays down its arms. (Taking them from
## troops merely falling back as well gave 49,000 Austrian and 28,000 Prussian prisoners.)
const ROUT_RUN := 15.0          # a broken body runs 1.5 km at a time
const COVER_STEEL := 0.33       # share of the hand-to-hand bill charged to infantry fighting infantry in a wood or village
const GARRISON_BACK := 4.5      # a garrison driven out rallies 600 paces behind its village (Problus)
const PARAPET_FIRE := 1.0       # share of the men a field work holds who fire: they line its parapet
const CASE_SHOT_M := 400.0       # inside this guns fire case shot at the body in front of them
const SHELL_AT_BATTERY := 0.15    # effect of shell on a battery in action (was 1.2; an estimate from Hohenlohe's two cases)
const WOOD_EDGE_FIRE := 0.55    # share of infantry halted in a wood that fires: just over half, the lowest of six cases
const GARRISON_FIRE := 0.85     # share of a village garrison that fires: 11 companies of 13 at Problus
const BREAK_BACK := 10.0        # a broken brigade's battalions go back 1 km at a time
const SCREEN_SIDE := 2.0        # a formed body covers fugitives passing within 200 m of its flank
const OVERRUN_REACH := 3.0      # formed enemy infantry within 300 m
const OVERRUN_SHARE := 0.10
const OVERRUN_PULSES := 3
const SURRENDER_BELOW := 0.10   # of starting strength
## Guns: a battery is taken when enemy infantry is within 150 m and it has no escort. The escort
## is formed infantry or cavalry standing within 150 m of the guns: the company, squadron or
## battalion "beside the battery" of the 1866 record (research/guns-defended-and-taken-1866.md).
const GUNS_REACH := 1.5
const ESCORT_REACH := 1.5
## Minutes a battery that goes at once is under the rifles while it limbers up. A guess: no
## figure was found. With one battalion firing it leaves the none to two guns of eight that the
## record gives for batteries that went in time.
const LIMBER_MIN := 1.0
const LIMBERED_PACE := 2.0      # it drives off at a trot, twice the walk (a guess, as for troops running)
const GUNS_CREDIT := 5.0        # abandoned guns go to a formed enemy within 500 m
## A halted unit turns to face the nearest enemy it can see within 1 km; a battery with nobody
## to fire at in front of it, the nearest it can reach.
const FACE_REACH := 10.0
const FACE_DEG_PER_MIN := 30.0
const CLOSING_FIRE_MIN := 1.5   # minutes of rapid fire an assault has to come through
const CONTACT := 1.5            # map units (150 m): closer than this, an attack goes in
const CLOSE_QUARTERS := 0.75    # map units (75 m, 100 paces): nobody stays halted this close in the open
const CHARGE_REACH := 3.0       # cavalry launches its charge from up to 300 m
const GALLOP := 1.5             # a charge that covers 150 m or more has momentum
## Odds dice from the combat doc: one row per force ratio band, one entry per face.
# Attacks in company with others, and the decision to close (research/division-attacks-1866.md).
# Troops within 400 m of a fight weigh in it at half, as the staff estimate has always
# reckoned; attackers in contact with the same defender go in together at full weight.
# A brigadier ordered to attack closes with the bayonet at even weight or better. At worse
# he decides for himself, on Aggression and his army's doctrine, and thinks again every
# 15 minutes; one who decides against it engages by fire and says so.
const CUT_OFF_ARC := 0.707      # cosine of 45 degrees: how square behind it the second enemy must be
const SUPPORT_NEAR := 4.0
const SUPPORT_WEIGHT := 0.5
const CLOSE_ODDS := 1.0
const THINK_AGAIN := 5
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

# --- line of sight ---
const EYE_M := 2.0              # a man's eye, and the height of a man as a target
const WOOD_SCREEN_M := 12.0     # trees hide what is behind them
const VILLAGE_SCREEN_M := 6.0
const END_CLEAR := 2.5          # no screening within 250 m of either end: troops line the edge
const ALWAYS_SEEN := 3.0        # inside 300 m nothing is hidden

# --- breaking off (first guesses: the record gives the kinds of cover, not their weight) ---
const BREAK_BARE := 2           # the test is this much harder with nothing covering the move
const OWN_REARGUARD := 2.0      # times the enemy's men: half stays to face him, half goes (a reading of the cases)
const BREAK_STEP := 5.0         # it steps 500 m clear, out of effective rifle range
const RIFLE_SHOT := 6.0         # map units searched for infantry whose rifles reach (long range, 600 m)
const BREAK_GUNS_REACH := 12.0  # friendly guns within 1,200 m of the enemy and seeing him
const BREAK_HORSE_REACH := 6.0  # formed friendly cavalry within 600 m

# --- field works: sited, facing one way, holding so many guns and men ---
const WORK_REACH := 0.5         # a unit is in a work if its centre is within the work's length + 50 m
const WORK_FIRE := 0.3          # small arms factor for the part of a unit behind a breastwork
const WORK_MELEE := 2.0         # weight in a melee of the part of a unit behind a breastwork

# --- fatigue, on a scale of 0 (fresh) to 100 ---
const FRESH := 0
const TIRED := 1
const EXHAUSTED := 2
const FATIGUE_NAMES := ["Fresh", "Tired", "Exhausted"]
const TIRED_AT := 40.0
const EXHAUSTED_AT := 75.0
const FATIGUE_MARCH := 0.17     # per minute marching: Tired after about four hours on the road
## Per minute in a real fire fight. Set from the two long fights the Prussian staff history
## times, both of which ended with the troops "worn out" but still in action: the 7th Division's
## six hours in the Swiepwald (0.18 would bring it to Exhausted at the end) and the 1st Guard
## Division's two and a half hours at Chlum and Rosberitz after a six hour march (0.13).
const FATIGUE_FIGHT := 0.15
const FATIGUE_LIGHT := 0.1      # per minute under distant or light fire
const HOT_LOSS := 0.01          # losing 1% in a pulse is a real firefight; it also endangers commanders
const FATIGUE_MELEE := 8.0      # each hand-to-hand fight
## Weight in a melee by fatigue state. The record has tired troops attacking and holding as
## well as fresh ones; the cost of exhaustion shows in not attacking and not pursuing (below).
## The 15% for exhausted troops in a fight already joined is a guess.
const FATIGUE_MELEE_WEIGHT := [1.0, 1.0, 0.85]
const FATIGUE_CHARGE := 15.0    # each charge
const FATIGUE_REST := 0.25      # recovered per minute halted and left alone
const PURSUIT_PULSES := 3       # how long horsemen keep after the same fugitives
const BLOWN_PULSES := 4         # horses are blown for 10 minutes or so after a charge

# --- ammunition ---
const FULL := 0
const LOW := 1
const OUT := 2
const AMMO_NAMES := ["ammunition full", "ammunition LOW", "OUT of ammunition"]
const LOW_BELOW := 0.25
const LONG_RANGE_RATE := 0.3    # slow, deliberate fire beyond effective range
const CORN_SIGHT_M := 225.0     # 300 paces: where guns in their smoke first see skirmishers in the corn
const REFILL_ROUNDS := 10.0     # rounds a man per quiet pulse from the battalion carts
const REFILL_SHELLS := 5.0      # rounds a gun per quiet pulse from the wagons

# --- commanders ---
const COMMAND_RADIUS := 4.0     # a commander steadies troops within 400 m
const HIT_CHANCE := 1           # per cent each pulse under fire or in melee
const HIT_CHANCE_LEADING := 3   # per cent when leading an assault or a rally in person
const SUCCESSOR_RATING := 5

var ratings := {}
var commanders := {}            # the scenario's commanders, shared with command.gd
var nations := {}
var seed_value := 0
var pulse := 0
var terrain = null
var map_size := Vector2.ZERO
var visibility_m := 5000.0      # weather hook: mist, rain or smoke shorten this
var villages: Array = []        # {"at": Vector2, "r": float}
var woods: Array = []           # {"at": Vector2, "bounds": Rect2, "outline": PackedVector2Array, "id": int}, one for each piece of a wood
var wood_count := 0
var _village_men := {}           # "village index camp" -> infantry in it this pulse
var works: Array = []           # {"at": Vector2, "r": float, "sides": Array}
var retreat := {}               # army name (first step of a unit's path) -> Vector2 on its line of retreat
var leaders: Array = []         # corps, division and army commanders: {"key", "prefix", "counter"}
var events: Array = []          # {"unit": counter, "text": String, ...}; read and cleared by the game
var _late: Array = []           # reports that read better after the fight they follow from
var _los_cache := {}
var _fighters: Array = []
var reactions = null            # local initiative (scripts/reactions.gd); null switches it off


func _init(scenario: Dictionary, p_terrain) -> void:
	ratings = scenario["ratings"]
	commanders = scenario["commanders"]
	nations = scenario["nations"]
	seed_value = int(scenario.get("seed", 1866))
	standing_corn = bool(scenario.get("standing_corn", false))
	visibility_m = float(scenario.get("visibility_m", 5000.0))
	terrain = p_terrain
	map_size = terrain.size
	reactions = Reactions.new(self)
	var radius := {"village": 2.5, "town": 4.0, "fortress": 6.0}
	for p in scenario["places"]:
		villages.append({"at": _world(p["at"]), "r": radius.get(p["kind"], 2.5)})
	for w in scenario["woods"]:
		wood_count += 1
		for ring in w["outlines"]:
			var outline := PackedVector2Array()
			for c in ring:
				outline.append(_world(c))
			var bounds := Rect2(outline[0], Vector2.ZERO)
			for c in outline:
				bounds = bounds.expand(c)
			woods.append({"at": _world(w["at"]), "bounds": bounds, "outline": outline, "id": wood_count})
	for army in scenario.get("retreat", {}):
		retreat[army] = _world(scenario["retreat"][army])
	for w in scenario.get("works", []):
		var facing := deg_to_rad(float(w.get("bearing", 0.0)))
		works.append({
			"at": _world(w["at"]), "sides": w["sides"],
			"forward": Vector2(sin(facing), -cos(facing)),
			"half": float(w.get("length_m", 200.0)) / 200.0,
			"guns": int(w.get("guns", 0)), "men": int(w.get("men", 0))})


func _world(at: Array) -> Vector2:
	return Vector2(float(at[0]) * 10.0, map_size.y - float(at[1]) * 10.0)


## Give a counter its fighting values. A unit with its own "rating" in the scenario (worked
## out regiment by regiment from the workbook) uses it; otherwise its nation's row for the arm.
func equip(u) -> void:
	var side: String = u.info["side"]
	var slot := "infantry"
	if u.kind == "cavalry":
		slot = "cavalry"
	elif u.kind == "artillery" or u.kind == "hq":
		slot = "guns"
	elif ratings[side].has("guard") and str(u.path).contains("Guard"):
		slot = "guard"
	u.rating = u.info["rating"] if u.info.has("rating") else ratings[side][slot]
	u.gun_rating = u.info["gun_rating"] if u.info.has("gun_rating") else ratings[side]["guns"]
	u.men = int(u.info["men"])
	u.men_start = u.men
	u.guns = int(u.info["guns"])
	u.lance = float(u.info.get("lance", 0.0))
	u.fatigue = float(u.info.get("fatigue", 0.0))
	var supply: Dictionary = ratings[side].get("supply", {})
	u.rounds_full = float(supply.get("rounds", 60.0))
	u.rounds = u.rounds_full
	u.reserve_rounds = float(supply.get("reserve", 40.0))
	u.shells_full = float(supply.get("gun_rounds", 120.0))
	u.shells = u.shells_full
	u.reserve_shells = float(supply.get("gun_reserve", 60.0))
	var who := str(u.info["commander"]).split(" (")[0]
	if u.kind == "hq":
		_add_leader(str(u.info["hq_of"]), u)
		return
	var key := "|".join(PackedStringArray(u.path))
	if str(u.info["type"]) == "Divisional troops" and commanders.has(key):
		_add_leader(key, u)                         # the division commander rides with these troops
	if who == "":
		who = "The commander of %s" % u.info["name"]
	u.leader = {"name": who, "traits": []}


func _add_leader(key: String, counter) -> void:
	if not commanders.has(key):
		return
	leaders.append({"key": key, "prefix": Array(key.split("|")), "counter": counter, "exposed": false})


static func camp(side: String) -> String:
	return "prussia" if side == "prussia" else "austria"


func _fights(u) -> bool:
	return u.active and u.kind != "hq"


## The counter that carries a unit's brigade commander: itself, or the brigade it was split from.
func brigade_of(u):
	return u.parent_counter if u.parent_counter != null else u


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
		if not include_routed and (b.morale_state == ROUTED or b.limbered):
			continue                                    # nobody halts for troops running or guns driving off
		var g := gap(a, b)
		if g < best_gap:
			best_gap = g
			best = b
	return best


# ---------------------------------------------------------- line of sight ----

func _in_wood(p: Vector2) -> bool:
	for w in woods:
		if w["bounds"].has_point(p) and Geometry2D.is_point_in_polygon(p, w["outline"]):
			return true
	return false


## The wood or village a point is in, as a key no two places share; "" in the open.
func place_at(p: Vector2) -> String:
	var vi := village_at(p)
	if vi >= 0:
		return "village %d" % vi
	for w in woods:
		if w["bounds"].has_point(p) and Geometry2D.is_point_in_polygon(p, w["outline"]):
			return "wood %d" % int(w["id"])
	return ""


## Who a battery's shell falls on when it fires at `t` from beyond case-shot range. Guns do not
## pick out one body among the trees or the houses: they shell the wood or the village, and
## everybody of that side in it is under the fire, by numbers. Before Lipa the gun line "kept
## up against the wood" of Sadowa a "very severe fire", and "the shells ... fell incessantly
## in the wood"; every regiment that stood in it paid: the 61st, in the wood from noon, 10
## officers and 370 men, the 49th 332, the 71st 300 (Prussian Staff History pp. 201, 236,
## 241-243; research/shelling-woods-and-villages-1866.md). Returns [[unit, share], ...];
## the shares add up to 1. In the open, and inside case-shot range, the target alone.
func shell_falls_on(a, t, fighters: Array) -> Array:
	if gap(a, t) * 100.0 <= CASE_SHOT_M:
		return [[t, 1.0]]
	var place := place_at(t.center)
	if place == "":
		return [[t, 1.0]]
	var mine := camp(t.info["side"])
	var under: Array = []
	var men := 0.0
	for u in fighters:
		if u.men > 0 and camp(u.info["side"]) == mine and (u == t or place_at(u.center) == place):
			under.append(u)
			men += float(u.men)
	if under.size() < 2 or men <= 0.0:
		return [[t, 1.0]]
	var out: Array = []
	for u in under:
		out.append([u, float(u.men) / men])
	return out


func _in_village(p: Vector2) -> bool:
	return village_at(p) >= 0


## Index of the village a point is in, or -1.
func village_at(p: Vector2) -> int:
	for i in villages.size():
		if p.distance_to(villages[i]["at"]) <= float(villages[i]["r"]):
			return i
	return -1


## Men a village can shelter: two ranks round its edge.
func village_holds(i: int) -> float:
	return TAU * float(villages[i]["r"]) * 100.0 * VILLAGE_MEN_PER_M


## Can a man standing at p see a man standing at q? The ground in between, and woods and
## villages on it, can hide him. Checked every 100 m along the line. `mark_m` is the height of what
## is looked at: a man, unless something taller is meant.
func line_of_sight(p: Vector2, q: Vector2, mark_m: float = EYE_M) -> bool:
	var d := p.distance_to(q)
	if d * 100.0 > visibility_m:
		return false
	if d <= ALWAYS_SEEN:
		return true
	var hp: float = terrain.metres_at(p.x, p.y) + EYE_M
	var hq: float = terrain.metres_at(q.x, q.y) + mark_m
	var steps := int(ceil(d))
	for i in range(1, steps):
		var t := float(i) / float(steps)
		var s := p.lerp(q, t)
		var ground: float = terrain.metres_at(s.x, s.y)
		var line := lerpf(hp, hq, t)
		if ground > line:
			return false
		var along := t * d
		if along > END_CLEAR and d - along > END_CLEAR and ground + WOOD_SCREEN_M > line:
			# only where something as tall as a tree would reach the line is it worth asking what stands there
			if _in_wood(s) or (ground + VILLAGE_SCREEN_M > line and _in_village(s)):
				return false
	return true


## Can unit a see unit b? Remembered for the rest of the pulse.
func sees(a, b) -> bool:
	var lo: int = mini(a.uid, b.uid)
	var hi: int = maxi(a.uid, b.uid)
	var key := lo * 100000 + hi
	if not _los_cache.has(key):
		_los_cache[key] = looks(a, b)
	return _los_cache[key]


## The same, worked out afresh and not remembered: for the map, which may ask at any moment
## and must not change what the umpire remembers.
func looks(a, b) -> bool:
	# Men line the edge of the ground they hold, so a unit also sees, and is seen, from the
	# point of its footprint nearest the other unit: a brigade back from a crest still has
	# its leading battalions and skirmishers looking down the slope.
	var result := line_of_sight(a.center, b.center)
	if not result:
		var pa := _edge_towards(a, b.center)
		var pb := _edge_towards(b, a.center)
		result = line_of_sight(pa, pb) or line_of_sight(pa, b.center) or line_of_sight(a.center, pb)
	return result


## The point of the unit's footprint nearest to `p`.
func _edge_towards(u, p: Vector2) -> Vector2:
	var q: Vector2 = u.to_uv(p)
	return u.from_uv(
		clampf(q.x, -u.frontage * 0.5, u.frontage * 0.5), clampf(q.y, -u.depth * 0.5, u.depth * 0.5))


## True when any unit of the given camp that is not running can see the unit: the "reported view".
func seen_by_camp(b, who: String, counters: Array) -> bool:
	for a in counters:
		if not a.active or camp(a.info["side"]) != who or a.morale_state >= ROUTED:
			continue
		if sees(a, b):
			return true
	return false


## Longest range at which the unit can hurt anyone, in map units.
func _reach(a) -> float:
	var reach := 0.0
	if a.kind == "infantry":
		reach = float(a.rating["long_m"])
	if a.guns > 0:
		reach = maxf(reach, float(a.gun_rating["long_m"]))
	return reach / 100.0


## The nearest enemy the unit can both reach and see.
func _target_for(a, fighters: Array):
	var reach := _reach(a)
	var mine := camp(a.info["side"])
	var near: Array = []
	for b in fighters:
		if camp(b.info["side"]) == mine:
			continue
		var g := gap(a, b)
		if g <= reach:
			near.append([g, b])
	near.sort_custom(func(x, y): return float(x[0]) < float(y[0]))
	var first = null
	for entry in near:
		if first != null and _aspect(entry[1], a) > 0:
			continue
		if (sees(a, entry[1]) and not hidden_in_corn(a, entry[1])) or (a.guns > 0 and shells_the_place(a, entry[1], fighters)):
			first = entry[1]
			# A gun line fights to its front: beyond the reach at which a unit turns to meet an
			# enemy, guns take the nearest enemy before them, and one off to a flank only when
			# there is nobody in front (research/the-austrian-guns-1866.md).
			# A battery that has just come up has no front yet: it takes the nearest.
			if a.guns <= 0 or a.to_front or float(entry[0]) <= FACE_REACH or _aspect(first, a) == 0:
				break
	# Of the enemies in front a battery fires at the nearest it sees, whatever he is. The enemy's guns are
	# its target while nothing nearer shows itself: the duels at 4,000 paces at Lubno and at
	# Horenowes (Prussian Staff History p. 245; Hohenlohe, Letters on Artillery, p. 61). Once
	# infantry stood nearer, guns further off could not take the fire from it: before the
	# wood of Sadowa "all endeavours still failed to induce the enemy to turn his guns on the
	# Prussian batteries, and thereby lessen the very severe fire which his numerous
	# artillery kept up against the wood" (Staff History p. 201; also pp. 191, 236-237), and
	# at Horenowes a battalion that came nearer than the Prussian gun line drew every gun
	# (Hohenlohe p. 62). Where guns did draw the fire, the infantry in front of them was
	# hidden in the corn (Hohenlohe pp. 67-68; `hidden_in_corn`).
	# (research/what-guns-fired-at-1866.md)
	return first


## Guns need not see the men to shell a wood or a village that the enemy is known to hold: the
## place itself is mark enough. The gun line before Lipa "kept up against the wood" of Sadowa a
## "very severe fire" for more than five hours, and the troops lost in it stood among the trees
## (Prussian Staff History pp. 201, 236, 240-242). So a battery fires at a body in a wood or
## village when it sees the near edge of the place, and somebody of its own side sees the body
## there. Inside case-shot range it must see what it fires at.
## (research/shelling-what-is-not-seen-1866.md)
func shells_the_place(a, b, fighters: Array) -> bool:
	if gap(a, b) * 100.0 <= CASE_SHOT_M:
		return false
	var place := place_at(b.center)
	if place == "":
		return false
	# Walk out from the body towards the guns until the wood or village ends.
	var back: Vector2 = (a.center - b.center).normalized()
	var edge: Vector2 = b.center
	var room: float = a.center.distance_to(b.center)
	var out := 0.0
	while out < room and place_at(edge) == place:
		out += 0.5
		edge = b.center + back * out
	if out >= room:
		return false                                # the guns stand in the same place
	# What they look at is the trees or the roofs, not a man; and a line of guns is long, so it is
	# enough that the middle or one of its wings sees them.
	var tall: float = WOOD_SCREEN_M if place.begins_with("wood") else VILLAGE_SCREEN_M
	var wing: Vector2 = a.from_uv(a.frontage * 0.5, 0.0) - a.center
	var seen := false
	for from in [a.center, a.center + wing, a.center - wing, _edge_towards(a, b.center)]:
		if line_of_sight(from, edge, tall):
			seen = true
			break
	if not seen:
		return false
	return seen_by_camp(b, camp(a.info["side"]), fighters)


## Guns in their own powder smoke do not see infantry in open order coming on through standing
## corn until it is within 300 paces: the Guard's skirmishers "advancing in very high corn, had
## approached to within 200 or 300 paces of the enemy's artillery, who could not see them on
## account of the thick smoke caused by his fire" (Hohenlohe, Letters on Artillery, p. 67;
## research/corn-and-smoke-1866.md). The smoke is the battery's own, from firing in the last
## pulse. Infantry that fires shows itself by its own smoke. Columns, cavalry and guns stand
## above the corn.
var standing_corn := false       # the scenario's season: crops uncut on the open ground


func hidden_in_corn(a, b) -> bool:
	if not standing_corn or a.kind == "infantry" or a.guns <= 0 or not a.smoke:
		return false
	if not _open_order(b) or b.smoke or b.morale_state >= RETREATING or b.in_melee:
		return false
	return gap(a, b) * 100.0 > CORN_SIGHT_M and _in_open(b)


func _in_open(u) -> bool:
	return float(cover_at(u.center)["c"]) >= 1.0


# ------------------------------------------------------------------ fire ----

## Cover the ground gives at a point: {"c": small arms factor, "name": text, "works": false,
## "melee": weight of a defender there}.
func cover_at(p: Vector2, _side: String = "") -> Dictionary:
	if village_at(p) >= 0:
		return {"c": 0.4, "name": "a village", "works": false, "melee": 1.5}
	if _in_wood(p):
		return {"c": 0.6, "name": "a wood", "works": false, "melee": 1.0}
	return {"c": 1.0, "name": "", "works": false, "melee": 1.0}


## The field work a unit stands in, if any: its own side's, and the unit's centre within the
## length of the work (plus 50 m).
func work_of(u) -> Variant:
	for w in works:
		if w["sides"].has(u.info["side"]) and u.center.distance_to(w["at"]) <= float(w["half"]) + WORK_REACH:
			return w
	return null


## How much of a unit a work can hold: its guns against the emplacements, its men against
## the breastwork. A battery's escort trench does nothing for a brigade.
func work_share(u, w: Dictionary) -> float:
	if u.kind == "artillery":
		return clampf(float(w["guns"]) / maxf(1.0, float(u.guns)), 0.0, 1.0)
	if u.kind == "infantry":
		return clampf(float(w["men"]) / maxf(1.0, float(u.men)), 0.0, 1.0)
	return 0.0


## Cover a unit has against an enemy at `from` (null: against nobody in particular). Ground
## covers all of it from every side. A field work covers only the part of the unit it can
## hold, and only against what comes over its front.
func cover_for(u, from = null) -> Dictionary:
	var cover := cover_at(u.center)
	var vi := village_at(u.center)
	if vi >= 0 and u.kind == "infantry":
		# A village covers only the men it can hold; the rest of a crowd stands in the open.
		var inside: float = float(_village_men.get("%d %s" % [vi, camp(u.info["side"])], u.men))
		var share := clampf(village_holds(vi) / maxf(1.0, maxf(inside, float(u.men))), 0.0, 1.0)
		cover["c"] = lerpf(1.0, float(cover["c"]), share)
		cover["melee"] = lerpf(1.0, float(cover["melee"]), share)
		if share < 0.5:
			cover["name"] = ""
	var found: Variant = work_of(u)
	if found == null:
		return cover
	var w: Dictionary = found
	if from != null and (Vector2(from) - Vector2(w["at"])).dot(w["forward"]) <= 0.0:
		return cover                                # taken in flank or rear: the work is no use
	var share := work_share(u, w)
	if share <= 0.0:
		return cover
	cover["c"] = lerpf(float(cover["c"]), minf(float(cover["c"]), WORK_FIRE), share)
	cover["melee"] = lerpf(float(cover["melee"]), maxf(float(cover["melee"]), WORK_MELEE), share)
	if share >= 0.5:
		cover["works"] = true
		cover["name"] = "field works"
	return cover


## Is this infantry on the road, one battalion behind the other? Only a body drawn out far
## deeper than it is wide is. A brigade formed to fight in two lines can be about as deep as
## it is wide: the Saxon brigades, five battalions in two lines, stand 420 m by 429 m.
func in_march_column(u) -> bool:
	return u.kind == "infantry" and u.frontage < u.depth * MARCH_COLUMN


## How the unit stands as a firer and as a target: fire fraction and target densities.
func formation(u) -> Dictionary:
	if u.kind == "cavalry":
		return {"name": "cavalry", "fire": 0.0, "d_small": 1.2, "d_art": 1.0}
	if u.kind != "infantry":
		return {"name": "battery", "fire": 0.0, "d_small": 1.0, "d_art": 1.0}
	if in_march_column(u):
		return {"name": "march column", "fire": 0.05, "d_small": 1.5, "d_art": 2.0}
	return ratings[u.info["side"]]["formation"]


## The share of a unit's men who fire. In the field that is its formation's. Infantry halted
## in a field work lines its parapet, as many as the work holds. Infantry halted in a wood
## lines its edge with just over half its men. Infantry halted
## in a village lines the edge and the houses instead: at Problus 8 of the garrison's 13
## companies stood on the edge and 3 more were sent out on the flanks to fire, 11 of 13
## (Saxon General Staff, Der Antheil ... 1866, pp. 230-231;
## research/village-fighting-problus-nieder-prim-1866.md). Only the men the village can hold
## fire so; the rest of a crowd stays in its formation.
func fire_fraction(a) -> float:
	var base := float(formation(a)["fire"])
	if a.kind != "infantry" or _moving(a):
		return base
	var vi := village_at(a.center)
	if vi < 0:
		# The men a field work holds stand along its parapet, a man to the yard in each rank
		# on the banquette, and all of them fire (Mahan, Field Fortification, Note A); the
		# rest of the unit stays in its formation behind.
		var found: Variant = work_of(a)
		if found != null:
			return lerpf(base, maxf(base, PARAPET_FIRE), work_share(a, found))
		# Infantry halted in a wood holds its edge with half its companies or more, and in
		# the interior it breaks up into company columns and swarms that all fight: the
		# Saxon 1st Brigade east of Problus had over half its men on the edge (Saxon General
		# Staff p. 235); in the Swiepwald II./27 held the south edge "with the greatest
		# part" (Oesterreichs Kaempfe III p. 290), II./26 and three companies of II./66
		# stood whole on the edge before Maslowed, I./26 fought with two companies and kept
		# two back (Prussian Staff History pp. 195-196). The lowest of these cases is the
		# figure (research/wood-edges-1866.md).
		if _in_wood(a.center):
			return maxf(base, WOOD_EDGE_FIRE)
		return base
	var inside: float = float(_village_men.get("%d %s" % [vi, camp(a.info["side"])], a.men))
	var share := clampf(village_holds(vi) / maxf(1.0, maxf(inside, float(a.men))), 0.0, 1.0)
	return lerpf(base, maxf(base, GARRISON_FIRE), share)


func _breech(u) -> bool:
	return u.kind == "infantry" and bool(ratings[u.info["side"]]["formation"]["breech"])


func _moving(u) -> bool:
	return u.has_order and not u.blocked


## Guns on the move are behind their teams and cannot fire; they fire again where they halt.
## (research/guns-on-the-move-1866.md)
func _guns_limbered(u) -> bool:
	return u.guns > 0 and _moving(u)


func _state_factor(u) -> float:
	var s := 1.0
	if _moving(u):
		s *= 0.5
	if u.morale_state == SHAKEN:
		s *= 0.75
	if u.disordered:
		s *= 0.5
	return s


## Rifle fire falls off by degrees with the men's nerves and their fatigue
## (research/fire-morale-fatigue-1700-1945.md). Two things fall: how many of the shots tell
## (`aim_factor`) and how many shots are fired (`rate_factor`). Guns keep `_state_factor`:
## the layer's eye and a laid piece do not shake as a rifle in the hands does (Ardant du
## Picq, Battle Studies, part 2 ch. 1 sec. 6).
##
## Nerves, share of shots that tell: 100% for steady men not themselves under effective fire,
## 50% for shaken men (Balck, Tactics I p. 174: a 30 to 40% core of hits instead of 75% once a
## line has long been under fire = 40 to 53%), 75% for steady men under effective fire (the
## step between the two: my interpolation). Nerves do not lower the rate: frightened men fire
## faster, not slower (du Picq; Balck p. 137 "wild blazing away"); no figure, so 100%.
const AIM_UNDER_FIRE := 0.75
const AIM_SHAKEN := 0.5
## Fatigue, share of shots that tell: falls in a straight line from 100% fresh to 55% at the
## top of the scale. One measured point: after 20 km under 46 kg in 5 h 24 min, 323 infantry
## hit 5.5 times in 10 where they had hit 7.3 (75%; O'Connor, Bahrke, Knapik and Vogel,
## Infantry, May-June 1990); the game's march fatigue for that march is 55. Rate falls from
## 100% to 75%: direction from Liao Yang 1904 (Balck p. 165 note), the size is a guess.
const AIM_LOST_WHEN_SPENT := 0.45
const RATE_LOST_WHEN_SPENT := 0.25
## Training and experience: troops of morale 7 take the falls above in full; each point above
## takes 15% off them and each point below adds 15% (Guard 70%, Austrian line 115%). That
## better troops lose less is in every source (Balck p. 175 "postponed ... by better
## discipline and training"); the 15% is a guess.
const STEADY_RATING := 7.0
const STEADY_STEP := 0.15


func steadiness(u) -> float:
	return clampf(1.0 - STEADY_STEP * (float(u.rating["morale"]) - STEADY_RATING), 0.4, 1.6)


func aim_factor(u) -> float:
	var k := steadiness(u)
	var nerves := 1.0
	if u.morale_state >= SHAKEN:
		nerves = AIM_SHAKEN
	elif u.under_fire:
		nerves = AIM_UNDER_FIRE
	var tired: float = AIM_LOST_WHEN_SPENT * u.fatigue / 100.0
	return maxf(0.1, 1.0 - k * (1.0 - nerves)) * maxf(0.1, 1.0 - k * tired)


func rate_factor(u) -> float:
	return maxf(0.1, 1.0 - steadiness(u) * RATE_LOST_WHEN_SPENT * u.fatigue / 100.0)


## Moving and disorder, for rifles; nerves and fatigue come from the two functions above.
func _rifle_state(u) -> float:
	var s := aim_factor(u) * rate_factor(u)
	if _moving(u):
		s *= 0.5
	if u.disordered:
		s *= 0.5
	return s


func ammo_state(have: float, full: float) -> int:
	if have <= 0.0:
		return OUT
	if have < LOW_BELOW * full:
		return LOW
	return FULL


## The worse of the unit's rifle and gun ammunition, for display.
func ammo_of(u) -> int:
	var worst := FULL
	if u.kind == "infantry":
		worst = ammo_state(u.rounds, u.rounds_full)
	if u.guns > 0:
		worst = maxi(worst, ammo_state(u.shells, u.shells_full))
	return worst


func _ammo_factor(state: int) -> float:
	return [1.0, 0.5, 0.0][state]


## Share of a brigade counter's rifles that can bear: only the leading battalions.
func _front_share(a) -> float:
	return 0.5 if int(a.info["battalion_count"]) > 1 else 1.0


## What the battery commander loads: [name, effect factor A]. Smooth-bores always carry
## shrapnel and their case shot tells more (`canister`); rifled guns have shrapnel only where
## the army had a working one (Hohenlohe, Letters on Artillery, p. 56;
## research/artillery-1866.md).
func gun_ammo(a, range_m: float, in_cover: bool, at_battery: bool, shrapnel = null, canister: float = -1.0) -> Array:
	var has_shrapnel: bool = bool(a.gun_rating.get("shrapnel", true)) if shrapnel == null else bool(shrapnel)
	var case_shot: float = float(a.gun_rating.get("canister", 1.0)) if canister < 0.0 else canister
	if range_m <= CASE_SHOT_M:
		if at_battery:
			return ["canister", 1.5 * case_shot]
		return ["canister", (1.0 if in_cover else 3.0) * case_shot]
	if at_battery:
		# A battery in action is a thin line of guns twenty paces apart, and in 1866 neither
		# artillery could hit one: after 90 guns had fired on 40 at 1,900 paces "not one gun
		# with broken wheels ... absolutely nothing marked the place where the enemy's
		# artillery had stood"; a battery that came into action under more than 100 guns at
		# 1,350 paces "suffered no loss at all" (Hohenlohe, Letters on Artillery, pp. 63, 66).
		# (research/the-gun-line-at-langenhof-1866.md)
		return ["shell", SHELL_AT_BATTERY]
	if in_cover:
		return ["shell", 1.0]
	if has_shrapnel and range_m >= 500.0 and range_m <= 1500.0:
		return ["shrapnel", 1.3]
	return ["shell", 0.8]


## Range factor of a gun: full inside 1,000 m or its effective range, whichever is less,
## then 1.0 to effective range, 0.3 beyond it and nothing beyond its longest range.
func gun_range_factor(range_m: float, effective_m: float, long_m: float) -> float:
	if range_m > long_m:
		return 0.0
	if range_m > effective_m:
		return 0.3
	return 1.2 if range_m <= 1000.0 else 1.0


## The guns of a unit as [guns, fire, effective m, long m, shrapnel, canister] for its rifled
## pieces and, where it has them, its smooth-bore 12-pounders (share `smooth` of its guns).
func gun_parts(a) -> Array:
	var g: Dictionary = a.gun_rating
	var smooth := float(g.get("smooth", 0.0))
	var parts := [[a.guns * (1.0 - smooth), float(g["fire"]), float(g["effective_m"]), float(g["long_m"]),
		bool(g.get("shrapnel", true)), float(g.get("canister", 1.0))]]
	if smooth > 0.0:
		parts.append([a.guns * smooth, float(g["smooth_fire"]), float(g["smooth_effective_m"]), float(g["smooth_long_m"]),
			true, float(g.get("smooth_canister", 1.0))])
	return parts


## Casualties per minute that `a` would inflict on `t`. No dice. The range is the present
## one unless given (the staff estimate and reaction volleys ask about other ranges).
## `volley` is one deliberate volley at point-blank range, which RIFLE_TEMPO does not thin out.
func fire_per_minute(a, t, range_override: float = -1.0, volley: bool = false) -> float:
	var range_m := gap(a, t) * 100.0
	if range_override >= 0.0:
		range_m = range_override
	var form_t := formation(t)
	var cover := cover_for(t, a.center)
	var state := _state_factor(a)
	var rifle_state := _rifle_state(a)
	if _aspect(t, a) > 0:
		state *= OFF_FRONT                          # the target is off to a flank or behind
		rifle_state *= OFF_FRONT
	var total := 0.0
	# Rifles open inside effective range only (Prussian volleys at 350 paces, file fire at 250).
	if a.kind == "infantry" and range_m <= float(a.rating["effective_m"]) and not _rifles_silent:
		var r := 1.5 if range_m <= 100.0 else trial_mid_range
		var firers: float = a.men * fire_fraction(a) * _front_share(a)
		var supply := _ammo_factor(ammo_state(a.rounds, a.rounds_full))
		var tempo := 1.0 if volley else RIFLE_TEMPO * _slack(a, t)
		total += firers / 100.0 * float(a.rating["fire"]) * tempo * r * float(form_t["d_small"]) * float(cover["c"]) * rifle_state * supply
	_rifle_part = total
	if a.guns > 0 and not _guns_limbered(a):
		var in_cover: bool = float(cover["c"]) < 1.0
		var shelter := 0.5 if cover["works"] else 1.0
		var supply := _ammo_factor(ammo_state(a.shells, a.shells_full))
		for part in gun_parts(a):
			var r := gun_range_factor(range_m, float(part[2]), float(part[3]))
			if r <= 0.0:
				continue
			var ammo: float = gun_ammo(a, range_m, in_cover, t.kind == "artillery", part[4], float(part[5]))[1]
			total += float(part[0]) * float(part[1]) / GUN_DIVISOR * r * ammo * float(form_t["d_art"]) * shelter * state * supply
	return total


## Hits by who was hit, by what, at what range and whether the target was moving: for the tests.
var fire_tally := {}
var _rifle_part := 0.0
## With tally_pairs set (tests only): hits by "victim|firer|weapon|band|state|hour".
## Rifles do not fire through a formed body of their own side: infantry whose line to its
## target passes through formed friends keeps its rifles silent and spends no cartridges. Its
## own guns still fire. (research/fire-on-small-bodies-1866.md: in 8 battles half of all rifle
## hits had been fired through the firers' own troops.)
func masked(a, t) -> bool:
	return a.kind == "infantry" and _screened(a, t, 0.0)


var _rifles_silent := false
var trial_mid_range := 1.0       # trial switch: rifle effect between 100 m and effective range
var tally_pairs := false
var tally_hour := 0
var pair_tally := {}


func _tally_fire(a, t, hits: float, per_minute: float) -> void:
	var range_m := gap(a, t) * 100.0
	var rifle := hits * _rifle_part / per_minute
	var state := "moving" if _moving(t) else "halted"
	if rifle > 0.0:
		var band := "to 100 m" if range_m <= 100.0 else "to effective range"
		var key := "%s|rifles|%s|%s" % [t.info["side"], band, state]
		fire_tally[key] = float(fire_tally.get(key, 0.0)) + rifle
	if tally_pairs:
		var near := "to 100 m" if range_m <= 100.0 else ("to 300 m" if range_m <= 300.0 else ("to 1000 m" if range_m <= 1000.0 else "beyond"))
		for part in [["rifles", rifle], ["guns", hits - rifle]]:
			if float(part[1]) > 0.0:
				var pk := "%s|%s|%s|%s|%s|%02d" % [_tally_name(t), _tally_name(a), part[0], near, state + ("/through" if _screened(a, t) else ""), tally_hour]
				pair_tally[pk] = float(pair_tally.get(pk, 0.0)) + float(part[1])
	if hits - rifle > 0.0:
		var band := "to 1000 m" if range_m <= 1000.0 else ("to effective range" if range_m <= float(a.gun_rating["effective_m"]) else "long range")
		var key := "%s|guns|%s|%s" % [t.info["side"], band, state]
		fire_tally[key] = float(fire_tally.get(key, 0.0)) + hits - rifle


## A name no two units share: side, then the parent brigade of a battalion, then the name.
func _tally_name(u) -> String:
	var parent: String = str(u.path[-1]) + "/" if u.path.size() > 3 else ""
	return "%s:%s%s" % [u.info["side"], parent, u.info["name"]]


## 1.0 in a hot fight, SLACK in a standing one: both halted, and `a` firing for some time.
func _slack(a, t) -> float:
	if a.fire_run >= SLACK_AFTER and not _moving(a) and not _moving(t) and not t.in_melee:
		return SLACK
	return 1.0


## Cartridges and shells go as the unit fires. Slow gun fire at long range spends less.
func _spend(a, range_m: float, t = null) -> void:
	var before := ammo_of(a)
	var side_supply: Dictionary = ratings[a.info["side"]].get("supply", {})
	if a.kind == "infantry" and range_m <= float(a.rating["effective_m"]) and a.rounds > 0.0 and not _rifles_silent:
		var rate := _slack(a, t) if t != null else 1.0
		var per_man: float = fire_fraction(a) * _front_share(a) * float(side_supply.get("rpm", 1.5))
		a.rounds = maxf(0.0, a.rounds - per_man * rate * rate_factor(a) * RIFLE_TEMPO * PULSE_MIN)
	if a.guns > 0 and range_m <= float(a.gun_rating["long_m"]) and a.shells > 0.0 and not _guns_limbered(a):
		var rate := 1.0 if range_m <= float(a.gun_rating["effective_m"]) else LONG_RANGE_RATE
		var in_range := 0.0                             # smooth-bores out of range stay silent
		for part in gun_parts(a):
			if range_m <= float(part[3]):
				in_range += float(part[0])
		a.shells = maxf(0.0, a.shells - float(side_supply.get("gun_rpm", 1.0)) * rate * PULSE_MIN * in_range / float(a.guns))
	var after := ammo_of(a)
	if after > before:
		if after == OUT:
			_say(a, "%s is out of ammunition and has ceased fire." % a.info["name"])
		else:
			_say(a, "%s reports its ammunition is running low." % a.info["name"])


## A unit left alone and standing still refills from its carts and wagons.
func _resupply(u) -> void:
	if u.firing or u.quiet < 2 or _moving(u) or u.morale_state >= RETREATING:
		return
	var was := ammo_of(u)
	if u.kind == "infantry" and u.rounds < u.rounds_full and u.reserve_rounds > 0.0:
		var take: float = minf(REFILL_ROUNDS, minf(u.reserve_rounds, u.rounds_full - u.rounds))
		u.rounds += take
		u.reserve_rounds -= take
	if u.guns > 0 and u.shells < u.shells_full and u.reserve_shells > 0.0:
		var take: float = minf(REFILL_SHELLS, minf(u.reserve_shells, u.shells_full - u.shells))
		u.shells += take
		u.reserve_shells -= take
	if was != FULL and ammo_of(u) == FULL:
		_say(u, "%s has refilled its pouches and limbers." % u.info["name"])


# --------------------------------------------------------------- fatigue ----

func fatigue_state(u) -> int:
	if u.fatigue >= EXHAUSTED_AT:
		return EXHAUSTED
	if u.fatigue >= TIRED_AT:
		return TIRED
	return FRESH


func _tire(u, amount: float) -> void:
	var before := fatigue_state(u)
	u.fatigue = clampf(u.fatigue + amount, 0.0, 100.0)
	var after := fatigue_state(u)
	if after > before:
		_say(u, "%s is %s." % [u.info["name"], "exhausted" if after == EXHAUSTED else "tiring"])
		u.dirty = true


# ------------------------------------------------------------ commanders ----

func _attr(entry: Dictionary, side: String, attribute: String) -> int:
	if entry.has(attribute):
		return int(entry[attribute])
	return int(nations[side]["defaults"].get(attribute, SUCCESSOR_RATING))


func _covers(l: Dictionary, u) -> bool:
	var prefix: Array = l["prefix"]
	var path: Array = u.path
	if path.size() < prefix.size():
		return false
	for i in prefix.size():
		if str(path[i]) != str(prefix[i]):
			return false
	return true


## Corps, division and army commanders close enough to be seen by the unit's men.
func _leaders_near(u) -> Array:
	var near: Array = []
	for l in leaders:
		if _covers(l, u) and l["counter"].center.distance_to(u.center) <= COMMAND_RADIUS:
			near.append(l)
	return near


## The best Leadership the unit's men can see: their own brigadier or a general within 400 m.
func leadership_near(u) -> int:
	var side: String = u.info["side"]
	var best := _attr(brigade_of(u).leader, side, "leadership")
	for l in _leaders_near(u):
		best = maxi(best, _attr(commanders[l["key"]], l["counter"].info["side"], "leadership"))
	return best


func leadership_bonus(u) -> int:
	var best := leadership_near(u)
	if best >= 9:
		return 2
	return 1 if best >= 7 else 0


func _bold(entry: Dictionary, side: String) -> bool:
	return _attr(entry, side, "leadership") >= 7 and (
		_attr(entry, side, "aggression") >= 7 or entry.get("traits", []).has("Lion"))


## Does a commander put himself at the head of this unit's attack? Only one with Leadership 7
## or more who is also aggressive. He is then marked as exposed for this pulse.
func _led_in_person(u) -> String:
	var who := ""
	var b = brigade_of(u)
	if _bold(b.leader, u.info["side"]):
		b.leader["exposed"] = true
		who = str(b.leader["name"])
	for l in _leaders_near(u):
		var entry: Dictionary = commanders[l["key"]]
		if _bold(entry, l["counter"].info["side"]):
			l["exposed"] = true
			who = str(entry["name"])
	return who


## Generals with Leadership 7 or more who are on the spot when routed men are rallied.
func _rally_in_person(u) -> void:
	var b = brigade_of(u)
	if _attr(b.leader, u.info["side"], "leadership") >= 7:
		b.leader["exposed"] = true
	for l in _leaders_near(u):
		if _attr(commanders[l["key"]], l["counter"].info["side"], "leadership") >= 7:
			l["exposed"] = true


func _successor(label: String) -> Dictionary:
	var s := {"name": "The senior surviving officer of %s" % label, "traits": [], "rated": false}
	for a in ["skill", "initiative", "aggression", "caution", "loyalty", "energy", "staff", "leadership"]:
		s[a] = SUCCESSOR_RATING
	return s


## A commander is hit. Returns true when he is lost and someone else takes over.
func _hit(entry: Dictionary, side: String, at, label: String, key: String) -> bool:
	var who := str(entry["name"])
	var die := _d6(at, "wound" + key)
	if die <= 3:
		entry["energy"] = maxi(1, _attr(entry, side, "energy") - 1)
		_say(at, "%s is lightly wounded but stays with %s." % [who, label])
		return false
	var next: Dictionary = entry["successor"] if entry.has("successor") else _successor(label)
	var fate := "has been killed" if die == 6 else "is badly wounded and carried from the field"
	entry.clear()
	for k in next:
		entry[k] = next[k]
	events.append({
		"unit": at, "leader_lost": key,
		"text": "%s %s. %s takes command of %s." % [
			who, fate, "The senior surviving officer" if not entry.get("rated", false) else entry["name"], label]})
	return true


## In a real fight this pulse: hand to hand, or 1% of the unit shot down.
func _hot(u) -> bool:
	return u.in_melee or u.lost_pulse >= HOT_LOSS * (u.men + u.lost_pulse)


func _commanders_under_fire(fighters: Array) -> void:
	# Brigade commanders: at risk whenever any part of the brigade is hit or in melee.
	var hot := {}
	for u in fighters:
		var b = brigade_of(u)
		if _hot(u):
			hot[b] = true
	for b in hot:
		var chance := HIT_CHANCE_LEADING if b.leader.get("exposed", false) else HIT_CHANCE
		if _d100(b, "cmd") >= chance:
			continue
		if _hit(b.leader, b.info["side"], b, b.info["name"], ""):
			b.info["commander"] = b.leader["name"]
			for u in fighters:
				if brigade_of(u) == b:
					_apply_morale(u, morale_test(u, "cmdlost"), u.center + u.forward(), "at the loss of its commander")
	# Generals: at risk when troops of theirs within 400 m are hit or in melee.
	for l in leaders:
		var at = l["counter"]
		var near: Array = []
		for u in fighters:
			if _hot(u) and _covers(l, u) and at.center.distance_to(u.center) <= COMMAND_RADIUS:
				near.append(u)
		if near.is_empty():
			continue
		var chance := HIT_CHANCE_LEADING if l["exposed"] else HIT_CHANCE
		if _d100(at, "ldr") >= chance:
			continue
		var entry: Dictionary = commanders[l["key"]]
		if _hit(entry, at.info["side"], at, str(l["prefix"].back()), l["key"]):
			if at.kind == "hq":
				at.info["commander"] = entry["name"]
			for u in near:
				_apply_morale(u, morale_test(u, "cmdlost"), u.center + u.forward(), "at the loss of its general")


## Half a brigade's battalions gone: the brigadier tests on the lower of his Leadership and
## the brigade's average Morale. If he fails, the whole brigade goes back and its order is dead.
func _brigade_break(fighters: Array) -> void:
	var subs := {}
	for u in fighters:
		# A battalion that has laid down its arms or been shot to a remnant is no longer one of
		# the brigade's battalions: the rest re-form without it.
		if u.parent_counter != null and u.men >= 20:
			if not subs.has(u.parent_counter):
				subs[u.parent_counter] = []
			subs[u.parent_counter].append(u)
	for b in subs:
		var units: Array = subs[b]
		var gone := 0
		var morale := 0.0
		for u in units:
			morale += float(u.rating["morale"])
			if u.morale_state >= RETREATING:
				gone += 1
		if gone * 2 < units.size():
			if b.broken and gone == 0:
				b.broken = false
				_say(units[0], "%s has re-formed %s." % [b.leader["name"], b.info["name"]])
			b.break_tested = false
			continue
		if b.break_tested:
			continue
		b.break_tested = true
		var value := mini(_attr(b.leader, b.info["side"], "leadership"), roundi(morale / units.size()))
		var roll := _2d6(b, "break")
		if roll <= value + 2 and roll != 12:
			_say(units[0], "%s is holding %s together though half of it has given way (2d6 = %d against %d)." % [
				b.leader["name"], b.info["name"], roll, value + 2])
			continue
		b.broken = true
		var foe = nearest_enemy(units[0], fighters, false)
		var from: Vector2 = foe.center if foe != null else units[0].center + units[0].forward()
		for u in units:
			if u.morale_state < RETREATING:
				_fall_back(u, from, false, BREAK_BACK)
		events.append({
			"unit": units[0], "order_dead": b,
			"text": "%s is broken (2d6 = %d against %d). %s is taking it out of the fight and reports that his order cannot be carried out." % [
				b.info["name"], roll, value + 2, b.leader["name"]]})


# ------------------------------------------------------------------ dice ----

func _d6(u, roll: String) -> int:
	return posmod(hash([seed_value, pulse, u.uid, roll]), 6) + 1


func _2d6(u, roll: String) -> int:
	return _d6(u, roll + "a") + _d6(u, roll + "b")


func _d100(u, roll: String) -> int:
	return posmod(hash([seed_value, pulse, u.uid, roll]), 100)


func _say(u, text: String) -> void:
	events.append({"unit": u, "text": text})


# ---------------------------------------------------------------- morale ----

func _morale_target(u, modifier: int) -> int:
	var t := roundi(float(u.rating["morale"])) + 2 + modifier
	t -= int(floor(10.0 * (1.0 - float(u.men) / float(maxi(1, u.men_start)))))   # -1 per 10% lost
	if u.morale_state >= SHAKEN:
		t -= 1
	if u.disordered:
		t -= 1
	if fatigue_state(u) == EXHAUSTED:
		t -= 1
	if float(cover_for(u)["c"]) < 1.0:
		t += 1
	t += leadership_bonus(u)
	return t


## 2d6 at or under the target passes. Returns 0 on a pass, otherwise the margin of failure.
func morale_test(u, roll_name: String, modifier: int = 0) -> int:
	var roll := _2d6(u, roll_name)
	if roll == 12:
		return 9
	return maxi(0, roll - _morale_target(u, modifier))


## Where a body going back from `from` makes for. It goes straight away from the enemy, unless
## that would carry it further from its army's line of retreat (the scenario's `retreat`
## point): then it slides off sideways across the enemy's front, getting no further from home
## and no nearer the enemy. No body in the 1866 record fell back into the enemy's country: the Problus
## garrison, turned out with Prussians already on the height south-east of it, rallied behind
## the Saxon batteries on the Bor-Briza road (Saxon staff account p. 234); Brandenstein's
## brigade behind Maslowed, Poeckh's between the batteries (Prussian staff history p. 216).
## (research/falling-back-and-wood-fighting-1866.md)
func _away(u, from: Vector2, distance: float) -> Vector2:
	var dir: Vector2 = (u.center - from).normalized()
	if dir == Vector2.ZERO:
		dir = -u.forward()
	var rear = rear_of(u)
	if rear != null:
		var home: Vector2 = (Vector2(rear) - u.center).normalized()
		var back: float = dir.dot(home)
		if back < 0.0:
			var side: Vector2 = dir - home * back
			dir = side.normalized() if side.length() > 0.05 else home.orthogonal()
	var p: Vector2 = u.center + dir * distance
	return Vector2(clampf(p.x, 0.5, map_size.x - 0.5), clampf(p.y, 0.5, map_size.y - 0.5))


## The point on its army's line of retreat that a unit falls back on, or null if the scenario
## names none.
func rear_of(u) -> Variant:
	if u.path.size() > 0 and retreat.has(str(u.path[0])):
		return retreat[str(u.path[0])]
	return null


## The nearest formed enemy that sees a unit within the reach of its own weapons, with no
## formed body of the unit's side standing between the two. Broken troops run on from it.
## (Brandenstein's and Poeckh's brigades rallied behind Maslowed and behind the gun line, the
## Guard out of Rosberitz behind a line in a hollow way, the fugitives at Problus passed through
## the second line: Prussian staff history pp. 216, 248, 262;
## research/austrian-losses-above-the-record-1866.md.)
func _in_reach_of(u):
	var best = null
	var best_gap := INF
	var mine := camp(u.info["side"])
	for e in _fighters:
		if camp(e.info["side"]) == mine or e.morale_state >= RETREATING or e.limbered:
			continue
		var g := gap(u, e)
		if g > _reach(e) or g >= best_gap or not sees(e, u):
			continue
		if _screened(u, e):
			continue
		best = e
		best_gap = g
	return best


## True when a formed body of the unit's own side stands on the line between it and the enemy.
func _screened(u, e, side: float = SCREEN_SIDE) -> bool:
	var mine := camp(u.info["side"])
	var line: Vector2 = e.center - u.center
	var length := line.length()
	if length <= 0.0:
		return false
	for f in _fighters:
		if f == u or camp(f.info["side"]) != mine or f.morale_state >= RETREATING or f.limbered:
			continue
		var along: float = (f.center - u.center).dot(line) / length
		if along <= 0.0 or along >= length:
			continue
		var off: float = absf((f.center - u.center).cross(line) / length)
		if off <= maxf(f.frontage, f.depth) * 0.5 + side:
			return true
	return false


func _fall_back(u, from: Vector2, rout: bool, distance: float = 3.0) -> void:
	# An unbroken brigade that was carrying out an order tells its superior the order is dead.
	if u.parent_counter == null and u.morale_state < RETREATING and (u.has_order or u.blocked):
		_late.append({
			"unit": u, "order_dead": u,
			"text": "%s reports that %s can no longer carry out its order." % [u.leader["name"], u.info["name"]]})
	u.disordered = true
	u.intermixed = false                            # thrown back: this is not the disorder of success
	u.blocked = false
	u.withdrawing = false
	u.stance = "advance"
	u.deploy_ratio = 0.0
	u.quiet = 0
	if rout:
		u.morale_state = ROUTED
		u.routs += 1
		u.speed_mult = 2.0
		if u.guns + u.guns_left > 0:
			_abandon_guns(u)
		u.order_march(_away(u, from, ROUT_RUN))
	else:
		u.morale_state = RETREATING
		u.speed_mult = 1.0
		if u.guns_left > 0:
			var left: int = u.guns_left
			u.guns_left = 0                             # guns without teams stay where they are
			var finder = _formed_enemy_near(u, GUNS_CREDIT, false)
			if finder != null:
				finder.guns_taken += left
				_say(finder, "%s has taken %d guns that %s could not bring off. %d guns were taken." % [
					finder.info["name"], left, u.info["name"], left])
		u.order_march(_away(u, from, distance))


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


# ----------------------------------------------------- assault and charge ----

func _melee_value(u, bonus: float = 0.0) -> float:
	var v: float = u.men * (float(u.rating["melee"]) + bonus)
	# Open-order infantry mixed up by a fight it won or drew goes on at its full weight
	# (research/chlum-village-and-beaten-troops-1866.md); troops thrown back do not.
	if u.disordered and not (u.intermixed and _open_order(u)):
		v *= 0.5
	if u.morale_state == SHAKEN:
		v *= 0.75
	if u.blown > 0:
		v *= 0.5
	v *= float(FATIGUE_MELEE_WEIGHT[fatigue_state(u)])
	return v


func _cover_melee(cover: Dictionary) -> float:
	return float(cover["melee"])


## Is the point on the flank or rear of `d`? 0 = front, 1 = flank, 2 = rear.
func _aspect_from(p: Vector2, d) -> int:
	var to_a: Vector2 = (p - d.center).normalized()
	var facing: float = to_a.dot(d.forward())
	if facing < -0.5:
		return 2
	if facing < 0.5:
		return 1
	return 0


func _aspect(a, d) -> int:
	return _aspect_from(a.center, d)


## How an attack by `a` takes `d`: 0 front, 1 flank, 2 rear. Open-order infantry is a swarm
## of battalions and companies that turn to face what they can see coming, so it is taken in
## flank or rear only when it cannot see the attacker or is already fighting hand to hand on
## another side (research/chlum-and-prisoners-1866.md).
func taken_in(a, d) -> int:
	var aspect := _aspect(a, d)
	if aspect > 0 and _open_order(d) and d.morale_state < RETREATING and not d.in_melee and sees(d, a):
		return 0
	return aspect


## Is the way out of `d` cut? The way out is straight back from the enemy it is dealing with
## (`from`, or the nearest formed enemy). It is cut when another body of formed enemy infantry
## or cavalry stands within 400 m in that direction, within 45 degrees either side. An enemy on
## each flank as well as in front leaves the rear open: the Guard went out of Rosberitz with
## the enemy on three sides and left 70 prisoners; the Austrians in it an hour later, entered
## "on all sides", left 3,000 (Prussian staff history pp. 261-263, 285).
func cut_off(d, from = null) -> bool:
	var mine := camp(d.info["side"])
	var ring: Array = []
	var front = from
	var front_gap := INF
	for e in _fighters:
		if camp(e.info["side"]) == mine or e.morale_state >= RETREATING or e.kind == "artillery" or e.kind == "hq":
			continue
		var g := gap(e, d)
		if g > SUPPORT_NEAR:
			continue
		ring.append(e)
		if from == null and g < front_gap:
			front = e
			front_gap = g
	if front == null:
		return false
	var back: Vector2 = (d.center - front.center).normalized()
	for e in ring:
		if e != front and (e.center - d.center).normalized().dot(back) >= CUT_OFF_ARC:
			return true
	return false


## Four men in ten are taken and the rest get out as they can.
func _lay_down_arms(d, a) -> void:
	d.prisoners += _lose(d, int(round(d.men * 0.4)))
	_fall_back(d, a.center, true)


func _odds_band(odds: float) -> int:
	var band := 0
	while band < ODDS_BANDS.size() and odds >= float(ODDS_BANDS[band]):
		band += 1
	return band


## The defender gave way or was beaten. Guns left behind are credited, and reported, by
## _abandon_guns when the defender runs, so there is nothing to add to the attack's own report.
func _guns_taken(_a, _d, _had: int) -> String:
	return ""


## Both sides stood: roll the odds die and apply the result.
func _melee(a, d, va: float, vd: float, where: String, side_text: String, verb: String, partners: Array = []) -> void:
	var name_a: String = a.info["name"]
	var name_d: String = d.info["name"]
	var odds := va / maxf(1.0, vd)
	var result: String = ODDS_DICE[_odds_band(odds)][_d6(a, "odds") - 1]
	# Men lay down their arms when their way out is cut, and not otherwise. A beaten body in a
	# village or wood with the enemy on two sides is cut off; one in the open, or with only
	# one enemy before it, runs.
	if result == "DS" and not cut_off(d, a):
		result = "DR"
	elif result == "DR" and where != "" and cut_off(d, a):
		result = "DS"
	var row: Array = MELEE[result]
	var outcome: String = row[2]
	var had: int = d.guns
	var group: Array = [a]
	group.append_array(partners)
	# Infantry against infantry in the open: the dice say who gives way, but nobody waits for
	# the bayonet, so there is no butcher's bill beyond the fire already taken. ("Bayonets were
	# never once crossed in the open field, and but seldom in village or wood fights",
	# Boguslawski p. 81; "the enemy seldom waits to receive the assault", Hohenlohe, Letters on
	# Infantry p. 35; research/bayonets-in-the-open-1866-1870.md.)
	var steel := 0.0 if where == "" and a.kind == "infantry" and d.kind == "infantry" else 1.0
	# In villages and woods bayonets were crossed "but seldom" (the same witness): the fight
	# there is fire at arm's length, which the game has already charged, and one side going.
	# The Saxon 1st Brigade, driven from the edge of the wood east of Problus and back through
	# it, lost about 150 of 4,600 all told and its attackers 200 of 5,600; the 7th Division
	# lost 2,120 in six hours of the closest wood fighting of the war. A third of the bill is
	# the most the first case leaves room for (research/hand-to-hand-in-woods-1866.md).
	# Field works are stormed over the parapet and keep the whole bill.
	if steel > 0.0 and a.kind == "infantry" and d.kind == "infantry" and (where == " in a wood" or where == " in a village"):
		steel = COVER_STEEL
	# Only the battalions in contact pay the butcher's bill: half of a brigade counter. And no
	# body loses to cold steel a share of more men than the enemy brought against it: a brigade
	# that overruns a battery or a squadron pays on the battery's numbers, not on its own.
	# (Guns in 1866 were taken where their teams had been shot down, not by a costly fight at
	# the guns: Hohenlohe, Letters on Artillery p. 77; research/southern-wing-and-small-bodies-1866.md.)
	var engaged_a := 0.0
	for x in group:
		engaged_a += x.men * _front_share(x)
	var engaged_d: float = d.men * _front_share(d)
	var cap_a := minf(1.0, engaged_d / maxf(1.0, engaged_a))
	var cap_d := minf(1.0, engaged_a / maxf(1.0, engaged_d))
	var lost_a := 0
	d.fought_at = d.center                          # where they met, for the map: the beaten side goes at once
	for x in group:
		x.fought_at = x.center
		lost_a += _lose(x, int(round(x.men * float(row[0]) * _front_share(x) * steel * cap_a)))
		if not x.disordered:
			x.intermixed = true
		x.disordered = true
		x.in_melee = true
		x.melee_with = d
		x.melee_steel = steel > 0.0
		x.dirty = true
		_tire(x, FATIGUE_MELEE)
	var lost_d := _lose(d, int(round(d.men * float(row[1]) * _front_share(d) * steel * cap_d)))
	if not d.disordered:
		d.intermixed = true
	d.disordered = true
	d.in_melee = true
	d.melee_with = a
	d.melee_steel = steel > 0.0
	d.dirty = true
	_tire(d, FATIGUE_MELEE)
	match result:
		"AR":
			for x in group:
				# Company columns thrown back go back to their supports and re-form: they
				# are beaten, not broken up.
				_fall_back(x, d.center, not _open_order(x))
			if _open_order(a):
				outcome = "the attackers were thrown back in disorder"
		"AP":
			for x in group:
				_fall_back(x, d.center, false)
		"SO":
			if a.kind == "cavalry":
				_fall_back(a, d.center, false)          # horsemen draw off to rally
		"DB":
			_garrison_leaves(d, a.center)
			_fall_back(d, a.center, false, GARRISON_BACK if village_at(d.center) >= 0 else 3.0)
			for x in group:
				x.blocked = false
		"DR":
			var garrison: bool = village_at(d.center) >= 0
			# Beaten at the edge of a wood with their way back open, the defenders go back
			# through the trees fighting; the attackers lose their order and their touch in
			# it and do not follow fast (see `through_wood`).
			var wood: bool = through_wood(d)
			_garrison_leaves(d, a.center)
			if garrison:
				_fall_back(d, a.center, false, GARRISON_BACK)
			else:
				_fall_back(d, a.center, not _open_order(d) and not wood)
			if _open_order(d):
				outcome = "the defenders were thrown out in disorder"
			elif garrison:
				outcome = "the defenders were driven out"
			elif wood:
				outcome = "the defenders were forced back through the wood"
			for x in group:
				x.blocked = false
		"DS":
			_lay_down_arms(d, a)
			for x in group:
				x.blocked = false
	var with := ""
	if not partners.is_empty():
		var names: Array = []
		for x in partners:
			names.append(str(x.info["name"]))
		with = " with %s" % " and ".join(names)
	var text := "%s%s %s %s%s%s at odds of %.1f to 1: %s. Losses %d and %d.%s" % [
		name_a, with, verb, name_d, where, side_text, odds, outcome, lost_a, lost_d, _guns_taken(a, d, had)]
	_say(a, text)
	_say(d, text)


## The distance at which infantry halts in front of an enemy and its commander decides whether
## to storm: the effective range of its own rifles, where its fire begins to tell. Nearer than
## that it is either going in or going back (research/halting-distances-1866-1870.md).
func storm_reach(u) -> float:
	if u.kind != "infantry":
		return CONTACT
	return maxf(CONTACT, float(u.rating.get("effective_m", 0.0)) / 100.0)


## Line of sight worked out afresh, for use between pulses when units have moved.
func sees_now(a, b) -> bool:
	_los_cache.erase(mini(a.uid, b.uid) * 100000 + maxi(a.uid, b.uid))
	return sees(a, b)


func _in_the_open(u, from: Vector2) -> bool:
	var cover := cover_for(u, from)
	return float(cover["c"]) >= 1.0 and not cover["works"]


## Nobody stays halted within 100 paces of a formed enemy in the open: the side that came up
## and did not go in with the bayonet draws back to where it can fire. A wall, a work or a
## wood between the two is the exception.
func _clear_close_quarters(fighters: Array) -> void:
	for u in fighters:
		if u.kind != "infantry" or u.morale_state >= RETREATING or u.in_melee or _moving(u):
			continue
		var e = _formed_enemy_near(u, CLOSE_QUARTERS, false)
		if e == null or e.kind == "artillery" or e.in_melee or _moving(e):
			continue
		if not _in_the_open(u, e.center) or not _in_the_open(e, u.center):
			continue
		# The one that came up under orders gives; between two that did, or two that did not,
		# the weaker.
		var came_u: bool = u.blocked or u.has_order
		var came_e: bool = e.blocked or e.has_order
		if came_e and not came_u:
			continue                                    # e gives when its own turn comes
		if came_u == came_e and (e.kind != "infantry" or u.men > e.men or (u.men == e.men and u.uid < e.uid)):
			continue
		var back: float = storm_reach(u) - gap(u, e) + 0.1
		if u.has_order:
			u.blocked = false
			u.via = _away(u, e.center, back)
		else:
			u.order_march(_away(u, e.center, back))
		u.fire_run = 0
		u.dirty = true
		_say(u, "%s draws back from %s to firing distance." % [u.info["name"], e.info["name"]])


## Infantry whose battle formation is a skirmish line fed from small columns behind it.
func _open_order(u) -> bool:
	return u.kind == "infantry" and bool(ratings[u.info["side"]]["formation"].get("open", false))


## Other brigades of the attacker's army in contact with the same defender and able to go in.
func _attack_partners(a, d) -> Array:
	var out: Array = []
	var mine := camp(a.info["side"])
	for x in _fighters:
		if x == a or x.kind != "infantry" or camp(x.info["side"]) != mine:
			continue
		if x.stance != "attack" or not x.blocked or x.in_melee or x.morale_state != STEADY or brigade_of(x).broken:
			continue
		if gap(x, d) <= storm_reach(x):
			out.append(x)
	return out


## The weight of an attack on d by a and its partners, with half the weight of formed friends
## coming on within 400 m of the defender.
func _attack_weight(a, d, partners: Array) -> float:
	var v := 0.0
	var mine := camp(a.info["side"])
	var group: Array = [a]
	group.append_array(partners)
	for x in group:
		v += _melee_value(x) * float([1.0, 1.5, 2.0][taken_in(x, d)])
	for x in _fighters:
		if group.has(x) or x.kind != "infantry" or camp(x.info["side"]) != mine:
			continue
		if x.morale_state >= RETREATING or x.in_melee or gap(x, d) > SUPPORT_NEAR or not sees(x, d):
			continue                                    # out of reach, or out of sight behind a crest
		if x.stance != "attack" or not (x.has_order or x.blocked):
			continue                                    # troops standing by are not part of this attack
		v += _melee_value(x) * SUPPORT_WEIGHT
	return v


## The weight of the defence of d: itself behind its cover, and half the weight of formed
## friends within 400 m who have no enemy of their own on their hands.
func _defence_weight(d, attackers: Array) -> float:
	var from = attackers[0].center if not attackers.is_empty() else null
	# A battery is not weighed as infantry: it defends itself by its fire, and what an
	# assault has to beat hand to hand is the escort and the supports.
	var v: float = 0.0 if d.kind == "artillery" else _melee_value(d) * _cover_melee(cover_for(d, from))
	var mine := camp(d.info["side"])
	if d.kind == "artillery":
		# Only the escort standing with the guns is weighed for them, and at its full weight:
		# it is the body the attackers have to beat.
		for f in escort_of(d):
			if not f.in_melee:
				v += _melee_value(f, f.lance if f.kind == "cavalry" else 0.0) * _cover_melee(cover_for(f, from))
		return v
	for f in _fighters:
		if f == d or f.kind != "infantry" or camp(f.info["side"]) != mine:
			continue
		if f.morale_state >= RETREATING or f.in_melee or _moving(f) or gap(f, d) > SUPPORT_NEAR:
			continue
		var own = _formed_enemy_near(f, storm_reach(f), false)
		if own != null and not attackers.has(own):
			continue
		if not attackers.is_empty() and not sees(f, attackers[0]):
			continue                                    # behind a crest: no part in this fight
		# The garrison of a village is one defender: its companies were posted round the one
		# edge whatever battalion they belonged to (Problus, Saxon General Staff p. 230).
		var part := 1.0 if _same_village(f, d) else SUPPORT_WEIGHT
		v += _melee_value(f) * _cover_melee(cover_for(f, from)) * part
	return v


## Infantry beaten in a wood, and not cut off, is forced back through it and is not routed.
## The Saxon 1st Brigade, driven from the abatis on the edge of the wood east of Problus and
## anxious for its flank, "retreated but very slowly ... into the interior of the wood", a
## delaying fight that cost it about 150 men and the attackers 200; the Prussian battalions
## "were soon halted" for fear of losing touch among the trees (Prussian staff history p. 270;
## Saxon staff account pp. 235-237). In the Swiepwald detachments of the 7th Division driven
## out were "rallied ... and led forward again" at once (p. 234). Whoever is cut off in a wood
## still lays down his arms. (research/falling-back-and-wood-fighting-1866.md)
func through_wood(d) -> bool:
	return d.kind == "infantry" and _in_wood(d.center)


func _same_village(a, b) -> bool:
	var vi := village_at(a.center)
	return vi >= 0 and vi == village_at(b.center)


## When a village is lost its whole garrison leaves it: the rest of the formed infantry in it
## go back with the body that was beaten. They go formed. With the way back open a garrison
## was driven out, not broken up: the battalions out of Problus rallied 600 paces behind it
## and marched off in order, those out of Nieder Prim were collected within the half hour,
## the Guard out of Rosberitz re-formed 400 m back (Saxon General Staff pp. 223-224, 231;
## Prussian staff history p. 262; research/village-fighting-problus-nieder-prim-1866.md).
func _garrison_leaves(d, from: Vector2) -> void:
	if village_at(d.center) < 0:
		return
	var mine := camp(d.info["side"])
	for f in _fighters:
		if f == d or f.kind != "infantry" or camp(f.info["side"]) != mine or not _same_village(f, d):
			continue
		if f.morale_state >= RETREATING or f.in_melee:
			continue
		_fall_back(f, from, false, GARRISON_BACK)


## Does the brigadier take his men in with the bayonet? At even weight or better, yes. At
## worse he makes up his own mind, and keeps to it for 15 minutes against the same enemy.
func _will_close(a, d, odds: float) -> bool:
	if odds >= CLOSE_ODDS:
		return true
	var mind: Dictionary = a.close_mind
	if not mind.is_empty() and mind["enemy"] == d.uid and pulse - int(mind["pulse"]) < THINK_AGAIN:
		return bool(mind["go"])
	var side: String = a.info["side"]
	var leader: Dictionary = brigade_of(a).leader
	var target: int = _attr(leader, side, "aggression") - maxi(0, _attr(leader, side, "caution") - 6)
	target += reactions._shock(side) if reactions != null else int(Reactions.SHOCK.get(side, 0))
	if d.disordered or d.morale_state == SHAKEN:
		target += 1
	var roll := _2d6(a, "storm")
	var go: bool = roll != 12 and roll <= target
	a.close_mind = {"enemy": d.uid, "pulse": pulse, "go": go}
	if not go:
		_say(a, "%s halts %s in front of %s: he judges it too strong to storm at %.1f to 1 and engages it by fire." % [
			leader["name"], a.info["name"], d.info["name"], odds])
	return go


func _assault(a, d) -> void:
	if a.kind == "cavalry":
		_charge(a, d)
		return
	var name_a: String = a.info["name"]
	var name_d: String = d.info["name"]
	# Exhausted infantry is not taken into a new assault: it halts and fires until it has rested.
	if fatigue_state(a) == EXHAUSTED:
		if not a.charge_note:
			a.charge_note = true
			_say(a, "%s halts in front of %s: the men are spent, and it engages by fire." % [name_a, name_d])
		return
	a.charge_note = false
	# Horsemen do not wait for infantry to come at them on foot: they charge it or they go.
	# Against horsemen who mean to charge, the infantry stands and fires.
	if d.kind == "cavalry" and _draws_off(d, a):
		if not _moving(d):
			_draw_off(d, a)
		a.blocked = false
		return
	if d.kind == "cavalry" and d.stance == "attack" and _can_charge(d):
		return
	var partners := _attack_partners(a, d)
	var group: Array = [a]
	group.append_array(partners)
	var va: float = _attack_weight(a, d, partners)
	var vd: float = _defence_weight(d, group)
	if not _will_close(a, d, va / maxf(1.0, vd)):
		return
	# The defenders' rapid fire as the attack comes on: infantry standing its ground, taken
	# from the front, fires as fast as it can load for the last two minutes. Breech-loaders
	# load half as fast again, which is what broke the Austrian bayonet charges of 1866.
	# Infantry on the march that sees the attack coming halts and receives it: the companies
	# out of Rosberitz "halted and fronted", and the line in the hollow way awaited the attack
	# (research/how-the-attacks-on-chlum-were-met-1866.md). Troops ordered away keep going.
	if d.kind == "infantry" and d.morale_state < RETREATING and _moving(d) and not d.withdrawing and sees(d, a):
		d.blocked = true
		d.dirty = true
		_say(d, "%s halts to receive %s's attack." % [name_d, name_a])
	# The fire goes by how the attack takes the defenders, not by the way the counter faces:
	# open-order infantry turns to what it sees coming (taken_in).
	var shot := 0
	if d.kind == "infantry" and d.morale_state < RETREATING and not _moving(d) and taken_in(a, d) == 0:
		var rapid := fire_per_minute(d, a, 80.0, true) * (1.5 if _breech(d) else 1.0) * CLOSING_FIRE_MIN
		# Before that the attack has to cross the ground from where it stood to 150 m, at its
		# marching pace, under the defenders' ordinary fire once it is inside their range.
		var from_m := minf(gap(a, d) * 100.0, float(d.rating["effective_m"]))
		var cross_m := from_m - CONTACT * 100.0
		if cross_m > 0.0:
			var pace: float = float(a.SPEED_KMH["infantry"]) * 1000.0 / 60.0
			var run: int = d.fire_run
			d.fire_run = 0                              # an attack coming on wakes the fire up
			rapid += fire_per_minute(d, a, CONTACT * 100.0 + cross_m * 0.5) * cross_m / pace
			d.fire_run = run
		shot = _lose(a, int(round(rapid * float(FIRE_DIE[_d6(d, "rapid") - 1]))))
		a.lost_pulse += shot
		if shot > 0:
			d.firing = true
			d.fire_at = a.center
			d.fire_on = a
			d.fire_rifles = true
			d.fire_guns = d.guns > 0
			d.dirty = true
	# Attacker's closing test: -1 for every 5% lost to fire in this pulse.
	var hurt := int(floor(20.0 * float(a.lost_pulse) / float(maxi(1, a.men + a.lost_pulse))))
	var leader := _led_in_person(a)
	var fail_a := morale_test(a, "close", -hurt + (1 if leader != "" else 0))
	if fail_a >= 3:
		_fall_back(a, d.center, false)
		_say(a, "%s's attack on %s broke up under fire before contact%s." % [
			name_a, name_d, ", with %d men shot down in the last 100 m" % shot if shot > 0 else ""])
		return
	if fail_a >= 1:
		return                                      # stalls 100 m short and tries again next pulse
	var cover := cover_for(d, a.center)
	var aspect := taken_in(a, d)
	# Weighed again: the lead brigade has just been through the defenders' fire.
	va = _attack_weight(a, d, partners)
	# Defender's closing test.
	var mod_d := 0
	if va >= 2.0 * vd:
		mod_d -= 1
	elif vd >= 4.0 * va:
		mod_d += 2                                  # a handful coming at a brigade frightens nobody
	elif vd >= 2.0 * va:
		mod_d += 1
	if aspect > 0:
		mod_d -= 2
	if float(cover["c"]) < 1.0:
		mod_d += 1                                  # morale_test already adds 1 for cover: +2 in all
	if d.morale_state == STEADY and not d.disordered and _breech(d):
		mod_d += 1
	var where := " in %s" % cover["name"] if str(cover["name"]) != "" else ""
	var side_text: String = ["", " in flank", " in rear"][aspect]
	if leader != "":
		side_text += ", led in person by %s" % leader
	var fail_d := morale_test(d, "stand", mod_d)
	if fail_d >= 1:
		var had: int = d.guns
		# Troops in a village, wood or work who give way with the enemy on two sides have
		# nowhere to go: Rosberitz was entered "on all sides, whereupon the greater part of
		# its defenders laid down their arms".
		var trapped: bool = where != "" and cut_off(d, a)
		if trapped:
			_lay_down_arms(d, a)
		else:
			var garrison: bool = village_at(d.center) >= 0
			_garrison_leaves(d, a.center)
			if garrison:
				_fall_back(d, a.center, false, GARRISON_BACK)
			else:
				_fall_back(d, a.center, fail_d >= 5 and not _open_order(d) and not through_wood(d))
		for x in group:
			if not x.disordered:
				x.intermixed = true
			x.disordered = true
			x.blocked = false
			x.dirty = true
		if trapped:
			_say(a, "%s attacked %s%s%s, who were cut off and laid down their arms: %d prisoners." % [
				name_a, name_d, where, side_text, d.prisoners])
			_say(d, "%s, cut off%s, has laid down its arms: %d taken." % [name_d, where, d.prisoners])
			return
		_say(a, "%s attacked %s%s%s, who gave way before contact.%s" % [
			name_a, name_d, where, side_text, _guns_taken(a, d, had)])
		_say(d, "%s gave way before %s's attack%s." % [name_d, name_a, side_text])
		return
	_melee(a, d, va, vd, where, side_text, "against", partners)


func _can_charge(u) -> bool:
	return u.morale_state == STEADY and not u.disordered and u.blown == 0 and fatigue_state(u) != EXHAUSTED


## A cavalry charge: the target's volley or canister, the closing tests, then the odds die.
## Afterwards the horses are blown whatever happened.
func _charge(a, d) -> void:
	var name_a: String = a.info["name"]
	var name_d: String = d.info["name"]
	if not _can_charge(a):
		if not a.charge_note:
			a.charge_note = true
			var why := "its horses are blown" if a.blown > 0 else "it is not formed and steady"
			if fatigue_state(a) == EXHAUSTED:
				why = "it is exhausted"
			_say(a, "%s cannot charge %s: %s." % [name_a, name_d, why])
		return
	a.charge_note = false
	var aspect := taken_in(a, d)
	var cover := cover_for(d, a.center)
	var where := " in %s" % cover["name"] if str(cover["name"]) != "" else ""
	var side_text: String = ["", " in flank", " in rear"][aspect]
	var formed: bool = d.morale_state == STEADY and not d.disordered
	# The weight of the charge, taken before the ride in tires and scatters the regiment.
	var va: float = _melee_value(a, a.lance) * float([1.0, 1.5, 2.0][aspect])
	if gap(a, d) >= GALLOP:
		va *= 1.5                                   # momentum
	# What the target can throw at the horsemen as they come on.
	var volley := 0.0
	var volley_text := ""
	if d.morale_state < RETREATING and not _moving(d):
		if d.kind == "infantry":
			volley = fire_per_minute(d, a, 80.0, true) * (1.5 if _breech(d) else 1.0)
			if aspect > 0:
				volley *= 0.5
			volley_text = "a volley at close range"
		elif d.guns > 0 and aspect == 0:
			volley = fire_per_minute(d, a, 200.0)
			volley_text = "canister"
	var before: int = a.men
	var shot := _lose(a, int(round(volley * float(FIRE_DIE[_d6(d, "volley") - 1]))))
	va *= float(a.men) / float(maxi(1, before))
	a.lost_pulse += shot
	a.blown = BLOWN_PULSES
	a.disordered = true
	_tire(a, FATIGUE_CHARGE)
	var met := ""
	if shot > 0:
		met = ", lost %d men to %s" % [shot, volley_text]
	var hurt := int(floor(20.0 * float(shot) / float(maxi(1, before))))
	var leader := _led_in_person(a)
	if leader != "":
		side_text += ", led in person by %s" % leader
	# Disorder from the ride itself does not count against the closing test.
	if morale_test(a, "close", -hurt + 1 + (1 if leader != "" else 0)) >= 1:
		_fall_back(a, d.center, false)
		_say(a, "%s charged %s%s%s and turned back before contact." % [name_a, name_d, where, met])
		_say(d, "%s beat off a charge by %s." % [name_d, name_a])
		return
	var vd: float = _melee_value(d) * _cover_melee(cover)
	if d.kind == "cavalry":
		# Cavalry meets cavalry: no closing test, straight to the odds die.
		if _can_charge(d) and not _moving(d):
			vd = _melee_value(d, d.lance) * 1.5
			d.blown = BLOWN_PULSES
			_tire(d, FATIGUE_CHARGE)
			met += ", was met by a countercharge"
		else:
			vd *= 0.5
			met += ", caught them at the halt"
		_melee(a, d, va, vd, where, side_text + met, "charged")
		return
	var mod_d := 0
	if va >= 2.0 * vd:
		mod_d -= 1
	if float(cover["c"]) < 1.0:
		mod_d += 1
	if d.kind == "infantry":
		if formed and aspect == 0 and str(formation(d)["name"]) != "march column":
			mod_d += 2
			if _breech(d):
				mod_d += 1
		else:
			# Infantry with breech-loaders, "even if defeated and dispersed, still possesses
			# great power of resistance against" cavalry (Boguslawski p. 157; p. 94).
			mod_d -= 1 if _breech(d) else 3
	elif aspect > 0:
		mod_d -= 2
	var fail_d := morale_test(d, "stand", mod_d)
	if fail_d >= 1:
		var had: int = d.guns
		_fall_back(d, a.center, fail_d >= 3)           # men caught by cavalry run rather than retire
		a.blocked = false
		a.dirty = true
		_say(a, "%s charged %s%s%s%s, who broke before contact.%s" % [
			name_a, name_d, where, side_text, met, _guns_taken(a, d, had)])
		_say(d, "%s broke before a charge by %s%s." % [name_d, name_a, side_text])
		return
	_melee(a, d, va, vd, where, side_text + met, "charged")


## The nearest formed enemy (optionally infantry only) within `reach` of the unit, or null.
func _formed_enemy_near(u, reach: float, infantry_only: bool):
	var best = null
	var best_gap := reach
	var mine := camp(u.info["side"])
	for e in _fighters:
		if camp(e.info["side"]) == mine or e.morale_state >= RETREATING:
			continue
		if infantry_only and e.kind != "infantry":
			continue
		if e.limbered:
			continue                                    # a battery driving off is nobody's front
		var g := gap(u, e)
		if g <= best_gap:
			best_gap = g
			best = e
	return best


## The escort of a battery: formed infantry and cavalry standing within 150 m of it. Troops
## farther off, or still marching up, are not with the guns; they fight their own fight when
## they arrive.
func escort_of(u) -> Array:
	var out: Array = []
	var mine := camp(u.info["side"])
	for f in _fighters:
		if f == u or camp(f.info["side"]) != mine or f.morale_state >= RETREATING:
			continue
		if (f.kind == "infantry" or f.kind == "cavalry") and not _moving(f) and gap(u, f) <= ESCORT_REACH:
			out.append(f)
	return out


## A unit that runs leaves its guns. A battery always does; a brigade or cavalry regiment
## only when the enemy is close enough to take them. Whoever is nearest gets the credit.
func _abandon_guns(u) -> void:
	var taker = _formed_enemy_near(u, GUNS_CREDIT, false)
	if u.kind != "artillery" and (taker == null or gap(u, taker) > OVERRUN_REACH):
		return
	var had: int = u.guns + u.guns_left
	u.guns = 0
	u.guns_left = 0
	if taker != null:
		taker.guns_taken += had
		_say(taker, "%s has taken %d guns abandoned by %s. %d guns were taken." % [
			taker.info["name"], had, u.info["name"], had])


## A battery with enemy rifles on it inside their effective range limbers up and goes at once,
## or loses its guns (research/guns-defended-and-taken-1866.md). It goes unless it is ordered
## to stand fast, its way out is cut, or it cannot see who is shooting at it. What it leaves
## are the guns whose teams the rifles bring down while it limbers up. A battery that stays is
## fought for where it stands: the fire, the assault and the overrun rules take it from there.
## Returns the batteries that go this pulse.
func _guns_under_rifles(rifled: Dictionary) -> Dictionary:
	var going := {}
	for u in rifled:
		var e = rifled[u]
		if u.morale_state >= RETREATING or u.guns <= 0 or _moving(u):
			continue
		if reactions != null and reactions._hold_level(u) <= 1:
			continue                                    # ordered to stand fast
		if not sees(u, e) or cut_off(u, e):
			continue
		going[u] = true
		u.limbered = true
		u.blocked = false
		u.withdrawing = false
		u.stance = "advance"
		var to := _away(u, e.center, BREAK_STEP)
		# Limbering up turns the teams to the rear: the battery does not have to wheel about.
		u.bearing = fposmod(rad_to_deg(atan2(to.x - u.center.x, -(to.y - u.center.y))), 360.0)
		u.speed_mult = LIMBERED_PACE
		u.order_march(to)
		u.dirty = true
		_late.append({
			"unit": u, "order_dead": u, "limbered": true,
			"text": "%s has %s within rifle shot and has limbered up to take a position farther back." % [
				u.info["name"], e.info["name"]]})
	return going


## Cavalry that is not about to charge does not stand within rifle shot of formed infantry
## (the rifles' long range): it draws off, in hand, before the fire tells. ("Die Cavallerie-Division Holstein musste sich aus dem Feuer ziehen", Österreichs
## Kämpfe III p. 348; "we are obliged to keep them further back", Boguslawski p. 157;
## research/cavalry-and-rifles-1866.md.) It stays unless ordered to stand fast, cut off, or
## unable to see who is firing. Horsemen with an order to attack who can still charge stay.
func _draws_off(u, e) -> bool:
	if u.kind != "cavalry" or u.morale_state >= RETREATING:
		return false
	if u.stance == "attack" and _can_charge(u):
		return false
	if reactions != null and reactions._hold_level(u) <= 1:
		return false
	return sees(u, e) and not cut_off(u, e)


func _draw_off(u, e) -> void:
	u.blocked = false
	u.withdrawing = false
	u.stance = "advance"
	var to := _away(u, e.center, BREAK_STEP)
	u.bearing = fposmod(rad_to_deg(atan2(to.x - u.center.x, -(to.y - u.center.y))), 360.0)
	u.order_march(to)
	u.trot = true
	u.dirty = true
	_late.append({
		"unit": u, "order_dead": u, "drew_off": true,
		"text": "%s has %s within rifle shot and has drawn off out of the fire." % [u.info["name"], e.info["name"]]})


func _horse_under_rifles(fighters: Array) -> void:
	for u in fighters:
		if u.kind != "cavalry" or _moving(u):
			continue                                    # riding past, or already going
		var e = _formed_enemy_near(u, RIFLE_SHOT, true)
		if e != null and gap(u, e) * 100.0 <= float(e.rating["long_m"]) and _draws_off(u, e):
			_draw_off(u, e)


## Guns whose teams were shot down stay where they are when their battery drives off, and
## belong to the infantry that shot them.
func _guns_left_behind(rifled: Dictionary) -> void:
	for u in rifled:
		if u.guns_left <= 0 or not _moving(u) or u.morale_state >= RETREATING:
			continue
		var e = rifled[u]
		e.guns_taken += u.guns_left
		_say(e, "%s has shot down the teams of %s, which drove off without them. %d guns were taken." % [
			e.info["name"], u.info["name"], u.guns_left])
		u.guns_left = 0


## Infantry among broken troops takes prisoners; infantry among unsupported guns takes the guns;
## the last tenth of a wrecked unit with the enemy on top of it surrenders.
func _overrun(fighters: Array) -> void:
	for u in fighters:
		if u.kind == "artillery" and u.guns + u.guns_left > 0 and u.morale_state < ROUTED:
			var taker = _formed_enemy_near(u, GUNS_REACH, true)
			if taker != null and escort_of(u).is_empty():
				var had: int = u.guns + u.guns_left
				u.guns = 0
				u.guns_left = 0
				u.limbered = false
				taker.guns_taken += had
				_fall_back(u, taker.center, true)
				_say(taker, "%s has overrun %s, which had no infantry to cover it. %d guns were taken." % [
					taker.info["name"], u.info["name"], had])
				_say(u, "%s has been overrun by %s and its guns are lost." % [u.info["name"], taker.info["name"]])
				u.dirty = true
				continue
		if u.morale_state < RETREATING or u.men < 20:
			continue
		var wrecked: bool = u.men < SURRENDER_BELOW * u.men_start
		if not wrecked and (u.morale_state != ROUTED or u.overrun >= OVERRUN_PULSES):
			continue
		var captor = _formed_enemy_near(u, OVERRUN_REACH, true)
		if captor == null:
			continue
		if wrecked:
			var all := _lose(u, u.men)
			u.prisoners += all
			_say(captor, "The remnant of %s has surrendered to %s: %d prisoners." % [u.info["name"], captor.info["name"], all])
			_say(u, "The remnant of %s has laid down its arms." % u.info["name"])
			continue
		var taken := _lose(u, int(round(u.men * OVERRUN_SHARE)))
		u.prisoners += taken
		u.overrun += 1
		if u.overrun == 1:
			_say(captor, "%s is among the broken ranks of %s and taking prisoners: %d so far." % [
				captor.info["name"], u.info["name"], taken])


# ----------------------------------------------------------- breaking off ----

## What covers a formation that wants to get away from the enemy `e` in contact with it. Each
## kind is one of those the 1866 record names where a break-off succeeded: guns, cavalry, a
## formed line behind, ground.
func break_off_cover(u, e) -> PackedStringArray:
	var out := PackedStringArray()
	var mine := camp(u.info["side"])
	var line := false
	var guns := false
	var horse := false
	for f in _fighters:
		if f == u or camp(f.info["side"]) != mine or f.morale_state >= RETREATING or brigade_of(f).broken:
			continue
		if f.kind == "infantry" and not line:
			# A formed line or rearguard that is standing, and has no enemy of its own in contact.
			if not _moving(f) and not f.in_melee and not f.withdrawing and gap(f, u) <= SUPPORT_NEAR \
					and _formed_enemy_near(f, storm_reach(f), false) in [null, e]:
				line = true
		elif f.kind == "artillery" and not guns:
			if f.guns > 0 and not _moving(f) and ammo_state(f.shells, f.shells_full) != OUT \
					and gap(f, e) <= BREAK_GUNS_REACH and sees(f, e):
				guns = true
		elif f.kind == "cavalry" and not horse:
			if _can_charge(f) and gap(f, u) <= BREAK_HORSE_REACH:
				horse = true
	if line:
		out.append("a formed line")
	if guns:
		out.append("guns")
	if horse:
		out.append("cavalry")
	# Ground: a wood or village behind, or a fold that hides the first few hundred metres.
	var behind := _away(u, e.center, BREAK_STEP)
	if float(cover_at(behind)["c"]) < 1.0 or not line_of_sight(e.center, behind):
		out.append("the ground")
	return out


## Can this infantry leave part of itself facing the enemy while the rest draws off? When a
## Prussian battalion came out of the wood on the flank of the Saxon Leib Brigade, one of its
## five battalions "faced towards the wood, and the others retreated"; the 2nd Rifles did the
## same for the 2nd Brigade an hour later (Prussian staff history pp. 247-248; Saxon General
## Staff pp. 207-208, 214-215). It can when the part that stays is no weaker than the enemy and
## no larger than the part that goes: when it has OWN_REARGUARD times the men of all the formed
## enemy within 400 m, wherever they stand (research/breaking-off-from-a-weaker-enemy-1866.md).
func own_rearguard(u) -> bool:
	if u.kind != "infantry" or u.morale_state >= RETREATING:
		return false
	var against := 0
	for f in _fighters:
		if camp(f.info["side"]) == camp(u.info["side"]) or f.morale_state >= RETREATING \
				or not f.kind in ["infantry", "cavalry"] or gap(f, u) > SUPPORT_NEAR:
			continue
		against += f.men
	return u.men >= OWN_REARGUARD * against


## A formation ordered away while an enemy holds it in contact. With something to cover the
## move and the enemy in front only, it goes without a test; so does one strong enough to leave
## its own rearguard, wherever the enemy stands. With nothing to cover it, it tests two harder;
## taken in flank or rear it tests whatever covers it, one harder, each kind of cover one
## easier. When it goes it steps clear, round the enemy if he lies on its road; behind a
## rearguard of its own it goes on along its road past him.
func _break_off(u, e) -> void:
	var cover := break_off_cover(u, e)
	var rearguard := own_rearguard(u)
	if rearguard:
		cover.append("a rearguard of its own")
	var mod := cover.size() - BREAK_BARE
	if _aspect(e, u) > 0:
		mod -= 1
	var name_u: String = u.info["name"]
	# With something to cover the move and the enemy in front only, it goes: every covered
	# withdrawal in the record got away (six of six, research/works-fatigue-breaking-off-1866.md
	# and research/breaking-off-with-cover-1866.md). Bare, or taken in flank or rear, it tests.
	# Nothing covers a body that has a second formed enemy across its way back: the troops in
	# Rosberitz, entered "on all sides", in Wsestar, taken in flank from the village, and in
	# Rosnitz, "cut off", did not get away (Prussian staff history pp. 285-290;
	# research/the-retreat-by-rosberitz-1866.md). It tests like a body taken in flank.
	var hemmed: bool = cut_off(u, e)
	if hemmed:
		mod -= 1
	var covered: bool = rearguard or (not cover.is_empty() and _aspect(e, u) == 0 and not hemmed)
	if not covered and morale_test(u, "break off", mod) > 0:
		if not u.charge_note:
			u.charge_note = true
			_say(u, "%s cannot break off from %s%s and fights on where it stands." % [
				name_u, e.info["name"], ": the enemy is on two sides of it" if hemmed else ("" if not cover.is_empty() else ": nothing covers it")])
		return
	u.charge_note = false
	var away: Vector2 = (u.center - e.center).normalized()
	var goal: Vector2 = (u.order_target - u.center).normalized()
	var dir: Vector2 = away + goal
	if dir.length() < 0.3:
		dir = away.orthogonal()                     # the enemy is square on its road: go round him
	var step: Vector2 = (away + dir.normalized()).normalized()
	# While its own rearguard holds the enemy the rest keeps to its road. Where the road would
	# bring it nearer to him it bears off, so as to be clear of him by the end of the step.
	var aside: Vector2 = goal - away * goal.dot(away)
	if rearguard and aside.length() >= 0.3:
		var gain := CONTACT / BREAK_STEP
		step = goal if goal.dot(away) >= gain else aside.normalized() * sqrt(1.0 - gain * gain) + away * gain
	u.blocked = false
	u.via = _away(u, u.center - step, BREAK_STEP)
	if cover.is_empty():
		u.disordered = true                         # pulling out with nothing behind is never tidy
		u.intermixed = false
	_say(u, "%s breaks off from %s%s." % [
		name_u, e.info["name"], " under cover of " + _list_text(cover) if not cover.is_empty() else ", uncovered and in some disorder"])


func _list_text(words: PackedStringArray) -> String:
	if words.size() <= 1:
		return "".join(words)
	return ", ".join(words.slice(0, words.size() - 1)) + " and " + words[words.size() - 1]


## A halted unit turns towards the nearest enemy it can see, so that only a real surprise, or
## a second enemy, finds its flank. Troops in field works keep the front the works were dug for.
func _face_enemy(u, fighters: Array) -> void:
	if u.morale_state >= RETREATING or (u.has_order and not u.blocked):
		return
	if cover_for(u)["works"]:
		return
	var best = null
	var best_gap := FACE_REACH
	var mine := camp(u.info["side"])
	for e in fighters:
		if camp(e.info["side"]) == mine or e.morale_state >= ROUTED:
			continue
		var g := gap(u, e)
		if g < best_gap and sees(u, e):
			best_gap = g
			best = e
	if best == null and u.kind == "artillery":
		# With nobody in front to fire at, a battery changes front to the enemy it can reach. That
		# batteries changed front in action: Heydenreich's at Tresowitz (Saxon General Staff p. 226).
		# A battery that has just come up fronts the nearest enemy it can reach, whichever way it
		# drove to its place, and keeps that front afterwards: "in the enemy infantry that had come
		# so near" the gun line at Langenhof "found the true target" (Österreichs Kämpfe III
		# p. 280; research/the-prussian-second-corps-1866.md).
		best = _target_for(u, fighters)
		if best != null and _aspect(best, u) == 0 and not u.to_front:
			return
	if best == null:
		return
	var to: Vector2 = best.center - u.center
	var want := fposmod(rad_to_deg(atan2(to.x, -to.y)), 360.0)
	var diff := fposmod(want - u.bearing + 180.0, 360.0) - 180.0
	var turn := FACE_DEG_PER_MIN * PULSE_MIN
	if absf(diff) <= turn:
		u.to_front = false
	if absf(diff) < 5.0:
		return
	u.bearing = fposmod(u.bearing + clampf(diff, -turn, turn), 360.0)
	u.dirty = true


## Formed cavalry within 500 m of running men rides them down: prisoners and casualties.
func _pursue(fighters: Array) -> void:
	var busy := {}
	for r in fighters:
		if r.morale_state != ROUTED or r.men < 20 or r.pursued >= PURSUIT_PULSES:
			continue
		for c in fighters:
			if c.kind != "cavalry" or busy.has(c) or camp(c.info["side"]) == camp(r.info["side"]):
				continue
			if not _can_charge(c) or gap(c, r) > 5.0 or not sees(c, r):
				continue
			busy[c] = true
			var taken := _lose(r, int(round(r.men * 0.10)))
			var cut := _lose(r, int(round(r.men * 0.05)))
			r.prisoners += taken
			_tire(c, 3.0)
			r.pursued += 1
			if r.pursued == 1:
				_say(c, "%s is riding down the fugitives of %s: %d prisoners so far." % [
					c.info["name"], r.info["name"], taken])
				_say(r, "%s is being ridden down by %s as it runs: %d taken, %d cut down." % [
					r.info["name"], c.info["name"], taken, cut])
			break


# ------------------------------------------------------- the staff estimate ----

## Chance that 2d6 comes up at or under the target; a 12 always fails.
func _p_at_most(target: int) -> float:
	var ways := 0
	for x in range(1, 7):
		for y in range(1, 7):
			if x + y <= target and x + y != 12:
				ways += 1
	return ways / 36.0


func _hundreds(men: float) -> String:
	var n := int(round(men / 100.0)) * 100
	var s := str(n)
	return s if n < 1000 else "%s,%s" % [s.substr(0, s.length() - 3), s.substr(s.length() - 3)]


## The engine fights unit against unit, so the estimate is about the enemy unit nearest the
## point (`principal`): the whole force against it and half the weight of any enemy within
## 400 m of it, under the fire of every enemy unit within 600 m.
func _estimate_numbers(force: Array, foes: Array, principal, odds_error: float, fire_error: float) -> Dictionary:
	var men_a := 0.0
	var men_d := 0.0
	var mid := Vector2.ZERO
	var biggest_a = force[0]
	for a in force:
		men_a += a.men
		mid += a.center
		if a.men > biggest_a.men:
			biggest_a = a
	mid /= float(force.size())
	var aspect := _aspect_from(mid, principal)
	var cover := cover_for(principal, mid)
	var va := 0.0
	var vd := 0.0
	var fire := 0.0
	for a in force:
		va += _melee_value(a, a.lance) * float([1.0, 1.5, 2.0][aspect])
	for d in foes:
		men_d += d.men
		var off: float = d.center.distance_to(principal.center)
		var weight := 1.0 if d == principal else (0.5 if off <= 4.0 else 0.0)
		vd += _melee_value(d) * _cover_melee(cover_for(d, mid)) * weight
		if d.morale_state < RETREATING and off <= 6.0:
			fire += fire_per_minute(d, biggest_a, 200.0)
	fire *= fire_error
	var odds := va * odds_error / maxf(1.0, vd)
	# Four minutes under fire on the way in; the closing test feels the last pulse of it.
	var approach := minf(fire * 4.0, men_a * 0.5)
	var hurt := int(floor(20.0 * minf(fire * PULSE_MIN, men_a) / maxf(1.0, men_a)))
	var target_a := _morale_target(biggest_a, -hurt)
	var p_close := _p_at_most(target_a)
	var p_break := 1.0 - _p_at_most(target_a + 2)
	var mod_d := 0
	if va * odds_error >= 2.0 * vd:
		mod_d -= 1
	if aspect > 0:
		mod_d -= 2
	if float(cover["c"]) < 1.0:
		mod_d += 1
	if principal.morale_state == STEADY and not principal.disordered and _breech(principal):
		mod_d += 1
	var p_stand := _p_at_most(_morale_target(principal, mod_d))
	var faces: Array = ODDS_DICE[_odds_band(odds)]
	var wins := 0.0
	var losses := 0.0
	var melee_loss := 0.0
	for f in faces:
		if str(f).begins_with("D"):
			wins += 1.0 / 6.0
		elif str(f).begins_with("A"):
			losses += 1.0 / 6.0
		melee_loss += float(MELEE[f][0]) / 6.0
	return {
		"men_a": men_a, "men_d": men_d, "odds": odds, "cover": str(cover["name"]), "aspect": aspect,
		"carry": p_close * ((1.0 - p_stand) + p_stand * wins),
		"fail": p_break + p_close * p_stand * losses,
		"loss": approach + p_close * p_stand * melee_loss * men_a,
	}


func _estimate_words(n: Dictionary) -> String:
	var carry: float = n["carry"]
	var verdict := "will almost certainly fail"
	if carry >= 0.7:
		verdict = "should carry the position"
	elif carry >= 0.5:
		verdict = "will probably carry the position"
	elif carry >= 0.3:
		verdict = "could go either way"
	elif carry >= 0.15:
		verdict = "is likely to be repulsed"
	var share: float = float(n["loss"]) / maxf(1.0, float(n["men_a"]))
	var cost := "heavy"
	if share < 0.04:
		cost = "light"
	elif share < 0.10:
		cost = "moderate"
	return "The attack %s, at %s cost: expect to lose %s to %s men." % [
		verdict, cost, _hundreds(float(n["loss"]) * 0.7), _hundreds(float(n["loss"]) * 1.4 + 100.0)]


## What the staff expects of an attack by `force` on the enemy about `target`. The answer is
## worked out from the real odds, then blurred: the lower the Staff rating, the wider the
## error. Only enemy units someone on our side can see are counted. Returns the estimate as
## the player sees it ("text") and what the umpire knows ("truth").
func estimate(force_in: Array, target: Vector2, counters: Array, staff: int, officer: String) -> Dictionary:
	var force: Array = []
	for a in force_in:
		if _fights(a) and a.morale_state < RETREATING and a.kind != "artillery":
			force.append(a)
	if force.is_empty():
		return {"text": "%s: there are no formed troops to make this attack." % officer, "truth": ""}
	var mine := camp(force[0].info["side"])
	# The enemy in question: whoever stands within 800 m of the point, or failing that
	# within 800 m of the nearest enemy unit to it (up to 2 km off).
	var anchor := target
	var nearest := INF
	for d in counters:
		if _fights(d) and camp(d.info["side"]) != mine and d.morale_state < ROUTED:
			var away: float = d.center.distance_to(target)
			if away < nearest:
				nearest = away
				anchor = d.center
	if nearest <= 8.0 or nearest > 20.0:
		anchor = target
	var real: Array = []
	var seen: Array = []
	for d in counters:
		if _fights(d) and camp(d.info["side"]) != mine and d.morale_state < ROUTED:
			if d.center.distance_to(anchor) <= 8.0:
				real.append(d)
				if seen_by_camp(d, mine, counters):
					seen.append(d)
	var by_distance := func(x, y): return x.center.distance_to(anchor) < y.center.distance_to(anchor)
	real.sort_custom(by_distance)
	seen.sort_custom(by_distance)
	var truth := ""
	if not real.is_empty():
		var t := _estimate_numbers(force, real, real[0], 1.0, 1.0)
		truth = "Umpire: true odds %.1f to 1 on %s, %d enemy units within 800 m (%s men); %d%% to carry, %d%% to be thrown back, expected loss %d." % [
			float(t["odds"]), real[0].info["name"], real.size(), _hundreds(t["men_d"]),
			int(round(100.0 * float(t["carry"]))), int(round(100.0 * float(t["fail"]))), int(round(float(t["loss"])))]
	if seen.is_empty():
		return {"text": "%s: no enemy has been seen near that point, so no estimate can be made." % officer, "truth": truth}
	# The blur: the same question in the same quarter of an hour always gets the same answer.
	var spread := maxf(0.0, 10.0 - staff) * 0.15
	var key := [seed_value, "estimate", int(pulse / 5.0), int(anchor.x), int(anchor.y), force[0].uid]
	var e1 := posmod(hash(key + ["odds"]), 2001) / 1000.0 - 1.0
	var e2 := posmod(hash(key + ["fire"]), 2001) / 1000.0 - 1.0
	var n := _estimate_numbers(force, seen, seen[0], pow(2.0, e1 * spread), pow(2.0, e2 * spread))
	var place := " in the open"
	if str(n["cover"]) != "":
		place = " in %s" % n["cover"]
	var angle: String = ["from the front", "in flank", "from the rear"][int(n["aspect"])]
	var text := "%s (Staff %d): %d of our units, about %s men, against %d enemy units in sight, about %s men, the nearest%s, taken %s. %s" % [
		officer, staff, force.size(), _hundreds(n["men_a"]), seen.size(), _hundreds(n["men_d"]), place, angle,
		_estimate_words(n)]
	return {"text": text, "truth": truth}


# ------------------------------------------------------------- the pulse ----

## One combat pulse over every counter on the map.
func resolve(counters: Array) -> void:
	pulse += 1
	_los_cache.clear()
	for l in leaders:
		l["exposed"] = false
	var fighters: Array = []
	_fighters = fighters
	_village_men.clear()
	for u in counters:
		if _fights(u):
			fighters.append(u)
			if u.kind == "infantry":
				var vi := village_at(u.center)
				if vi >= 0:
					var key := "%d %s" % [vi, camp(u.info["side"])]
					_village_men[key] = int(_village_men.get(key, 0)) + u.men
			u.lost_pulse = 0
			if u.in_melee:
				u.in_melee = false
				u.melee_with = null
				u.dirty = true                      # the crossed bayonets come off the counter
			if u.limbered and not _moving(u):
				u.limbered = false                  # it has come into action again
				if u.morale_state < RETREATING:
					u.speed_mult = 1.0
			brigade_of(u).leader["exposed"] = false
			if _moving(u):
				u.to_front = u.kind == "artillery"
				_tire(u, FATIGUE_MARCH * PULSE_MIN * maxf(1.0, u.speed_mult * u.speed_mult))
			u.smoke = u.firing
			u.fire_on = null
			if u.firing:
				u.firing = false
				u.dirty = true

	for u in fighters:
		_face_enemy(u, fighters)

	_horse_under_rifles(fighters)                       # cavalry keeps out of rifle shot before the fire

	# 1. Fire, all worked out from the same positions, at the nearest enemy in sight.
	var damage := {}
	var by_rifles := {}                                 # the part of it done by small arms
	var shooter := {}
	var tiring := {}
	var rifles := {}
	var rifled := {}                                    # battery -> infantry firing on it inside effective range
	var targets := {}
	for a in fighters:
		if a.morale_state >= RETREATING or (a.kind != "infantry" and a.guns <= 0):
			continue
		var t = _target_for(a, fighters)
		if t == null:
			continue
		targets[a] = t
		if a.kind == "infantry" and t.kind == "artillery" and gap(a, t) * 100.0 <= float(a.rating["effective_m"]) and not masked(a, t):
			if not rifled.has(t) or gap(a, t) < gap(rifled[t], t):
				rifled[t] = a                           # the nearest infantry with its rifles on the battery
	var going := _guns_under_rifles(rifled)             # batteries that limber up now, before the fire tells
	for a in targets:
		var t = targets[a]
		_rifles_silent = masked(a, t)
		var per_minute := fire_per_minute(a, t)
		var silent := _rifles_silent
		_rifles_silent = false
		if per_minute <= 0.0:
			continue
		if a.kind == "infantry" and not silent and not _moving(a) and gap(a, t) * 100.0 <= float(a.rating["effective_m"]):
			rifles[a] = true
		# A battery that goes at once is under the rifles only while it limbers up.
		var minutes: float = LIMBER_MIN if going.has(t) and a.kind == "infantry" else PULSE_MIN
		var hits: float = per_minute * minutes * float(FIRE_DIE[_d6(a, "fire") - 1])
		var by_guns: float = hits * (1.0 - _rifle_part / per_minute)
		var under: Array = shell_falls_on(a, t, fighters) if by_guns > 0.0 else [[t, 1.0]]
		if under.size() < 2:
			damage[t] = float(damage.get(t, 0.0)) + hits
			_tally_fire(a, t, hits, per_minute)
		else:
			# Shell on a wood or village: the rifles' part stays on the target, the guns' part
			# is shared out among everybody of that side in the place.
			var rifle_part := _rifle_part
			for entry in under:
				var u = entry[0]
				var part: float = by_guns * float(entry[1]) + (hits - by_guns if u == t else 0.0)
				damage[u] = float(damage.get(u, 0.0)) + part
				_rifle_part = rifle_part if u == t else 0.0
				_tally_fire(a, u, part, per_minute * part / hits)
				if not shooter.has(u):
					shooter[u] = a
			_rifle_part = rifle_part
		by_rifles[t] = float(by_rifles.get(t, 0.0)) + hits * _rifle_part / per_minute
		shooter[t] = a
		a.firing = true
		a.fire_at = t.center
		a.fire_on = t
		a.fire_rifles = _rifle_part > 0.0
		a.fire_guns = by_guns > 0.0
		a.dirty = true
		var range_m := gap(a, t) * 100.0
		_rifles_silent = silent
		_spend(a, range_m, t)
		_rifles_silent = false
		var close: bool = a.kind == "infantry" and not silent and range_m <= float(a.rating["effective_m"])
		tiring[a] = FATIGUE_FIGHT if close else FATIGUE_LIGHT
		_tire(a, float(tiring[a]) * PULSE_MIN)

	# A standing fire fight is counted in pulses; it starts again whenever the firing stops.
	for a in fighters:
		a.fire_run = a.fire_run + 1 if rifles.has(a) else 0

	# 2. Casualties and morale.
	for t in damage:
		var before: int = t.men
		var hits: float = damage[t]
		if t.kind == "artillery":
			# Only rifles put guns out of action, by shooting down teams and detachments. Shell
			# and shrapnel hit men and horses, but in 1866 took off no gun: of nearly 200 guns
			# taken at Königgrätz "not one ... had been injured by fire", and one gun was
			# disabled by fire in the whole war (Hohenlohe, Letters on Artillery, p. 73;
			# research/guns-not-dismounted-1866.md).
			t.gun_damage += float(by_rifles.get(t, 0.0))
			while t.gun_damage >= 10.0 and t.guns > 0:
				t.gun_damage -= 10.0
				t.guns -= 1
				if rifled.has(t):
					t.guns_left += 1                    # its team is down: the gun stays where it is
			hits *= 0.5
		var lost := _lose(t, int(round(hits)))
		# Broken troops under fire with enemy infantry on two sides lay down their arms: four
		# in ten, once, and the rest get out as they can. (Rosberitz, Wsestar, the 11th
		# Division's 5,000: Prussian staff history pp. 227, 285-291.) Troops falling back in
		# hand do not: the Guard went out of Rosberitz with the enemy on three sides, left 70
		# prisoners and stood again 500 m back (pp. 261-263).
		if lost > 0 and t.kind == "infantry" and t.morale_state == ROUTED and not t.gave_up and t.men >= 20 and cut_off(t, shooter[t]):
			t.gave_up = true
			var taken := _lose(t, int(round(t.men * 0.4)))
			t.prisoners += taken
			_say(shooter[t], "%s, broken and with the enemy on two sides, has laid down its arms under fire: %d prisoners." % [t.info["name"], taken])
		t.lost_pulse = lost
		t.quiet = 0
		var strain := FATIGUE_FIGHT if lost >= HOT_LOSS * before else FATIGUE_LIGHT
		if strain > float(tiring.get(t, 0.0)):
			_tire(t, (strain - float(tiring.get(t, 0.0))) * PULSE_MIN)
		var was: float = 1.0 - float(before) / float(maxi(1, t.men_start))
		var now: float = 1.0 - float(t.men) / float(maxi(1, t.men_start))
		var trigger: bool = lost >= 0.1 * before
		for mark in [0.25, 0.5]:
			if was < mark and now >= mark:
				trigger = true
		if trigger:
			_apply_morale(t, morale_test(t, "fire"), shooter[t].center, "under fire")

	_guns_left_behind(rifled)

	# 3. Assaults and charges by units that are in contact with orders to attack.
	for a in fighters:
		if not a.blocked or a.morale_state >= RETREATING or a.in_melee:
			continue                                    # in_melee: it has already fought this pulse
		# Troops already falling back are followed up, not assaulted again from behind: the
		# attack goes in against the nearest enemy still standing.
		var reach := CHARGE_REACH if a.kind == "cavalry" else storm_reach(a)
		var d = _formed_enemy_near(a, reach, false)
		if d == null:
			a.blocked = false                       # nothing in the way any more: march on
			continue
		if a.stance == "attack" and a.morale_state == STEADY and not brigade_of(a).broken:
			_assault(a, d)
		elif a.withdrawing and a.has_order and a.kind != "hq":
			_break_off(a, d)

	_clear_close_quarters(fighters)

	# 4. Pursuit, rout, rally, rest and resupply.
	_pursue(fighters)
	_overrun(fighters)
	for u in fighters:
		# Under effective fire: it lost 1% or more to fire in this pulse (read by aim_factor next pulse).
		u.under_fire = u.quiet == 0 and u.lost_pulse >= HOT_LOSS * (u.men + u.lost_pulse) and u.lost_pulse > 0
		u.quiet += 1
		if u.blown > 0:
			u.blown -= 1
		if u.men < 0.1 * u.men_start and u.morale_state != ROUTED:
			_fall_back(u, u.center + u.forward(), true)
			_say(u, "%s is spent as a fighting force." % u.info["name"])
		if u.morale_state == ROUTED:
			if u.missing < STRAGGLE_CAP * u.men_start:
				var gone := _lose(u, int(round(u.men * STRAGGLE_RATE)))
				u.missing += gone
				u.strays += gone
			# Broken troops do not halt in the enemy's sight and reach: they go on until their
			# own formed troops or the ground cover them, and only there can they rally.
			var chaser = _in_reach_of(u)
			if chaser != null and not _moving(u):
				var on: Vector2 = _away(u, chaser.center, ROUT_RUN)
				if on.distance_to(u.center) > 1.0:
					u.speed_mult = 2.0
					u.order_march(on)
			if u.quiet >= 2 and chaser == null:
				_rally_in_person(u)
				if morale_test(u, "rally", -2 * u.routs) == 0:
					u.morale_state = SHAKEN
					u.speed_mult = 1.0
					u.pursued = 0
					u.overrun = 0
					u.gave_up = false
					var back := int(round(u.strays * STRAGGLE_RETURN))
					u.men += back
					u.missing -= back
					u.strays = 0
					u.halt()
					_say(u, "%s has rallied." % u.info["name"])
		elif u.morale_state == RETREATING and not u.has_order:
			u.morale_state = SHAKEN
			u.dirty = true
		elif u.morale_state == SHAKEN and u.quiet >= 4 and u.routs == 0:
			# Troops that have routed today rally, hold and fire, but stay shaken for the day.
			u.morale_state = STEADY
			u.dirty = true
		# A broken brigade is being taken out of the fight by its brigadier: its battalions do
		# not halt in the enemy's sight and reach any more than a broken brigade counter does
		# (the same rule and the same evidence as for routed troops above).
		if u.parent_counter != null and u.parent_counter.broken and u.morale_state != ROUTED \
				and u.men >= 20 and not _moving(u) and not u.in_melee:
			var foe = _in_reach_of(u)
			if foe != null and _away(u, foe.center, BREAK_BACK).distance_to(u.center) > 1.0:
				_fall_back(u, foe.center, false, BREAK_BACK)
		# A skilled brigadier gets his men back into their ranks sooner.
		var reform := 1 if _attr(brigade_of(u).leader, u.info["side"], "skill") >= 7 else 2
		if u.disordered and u.quiet >= reform and not u.has_order:
			u.disordered = false
			u.intermixed = false
			u.dirty = true
		if not _moving(u) and not u.firing and u.quiet >= 1:
			var was_tired := fatigue_state(u)
			u.fatigue = maxf(0.0, u.fatigue - FATIGUE_REST * PULSE_MIN)
			if fatigue_state(u) != was_tired:
				u.dirty = true
		_resupply(u)

	# 5. Commanders under fire, then brigades that have lost half their battalions.
	_commanders_under_fire(fighters)
	_brigade_break(fighters)

	# 6. What commanders on the spot do about it without waiting for orders.
	if reactions != null:
		reactions.tick(fighters)
	events.append_array(_late)
	_late.clear()
	for u in fighters:
		if u.dirty:
			u.dirty = false
			u.rebuild()
