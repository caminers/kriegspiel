extends RefCounted
## The formations the player does not command do what they did on the day: the timed script
## in tests/history/ that the Monte Carlo test plays for both sides. Here it is played for the
## enemy, and for the player's own side outside his command. An order the record gives to
## troops the player does command is not carried out: it reaches him as his superior's order,
## in words, and what he does about it is his affair.
##
## This mirrors _issue, _march and _resume_orders in tests/montecarlo.gd, which stays as it is
## so that the calibration runs do not move. Keep the two in step.

const Combat := preload("res://scripts/combat.gd")

var plan := {}
var game = null
var events: Array = []
var standing := {}              # counter -> its latest scripted order
var _next_minute := 0.0


func _init(p_game, path: String) -> void:
	game = p_game
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	plan = parsed if parsed is Dictionary else {}
	events = plan.get("events", []).duplicate()
	events.sort_custom(func(a, b): return seconds(a["at"]) < seconds(b["at"]))


static func seconds(clock: String) -> float:
	var hm := clock.split(":")
	return float(hm[0]) * 3600.0 + float(hm[1]) * 60.0


func start_seconds() -> float:
	return seconds(str(plan.get("start", "08:00")))


func end_seconds() -> float:
	return seconds(str(plan.get("end", "18:30")))


## Called every few game seconds: give the orders that have fallen due and, once a minute,
## send re-formed troops back to what they were doing.
func tick() -> void:
	while not events.is_empty() and seconds(events[0]["at"]) <= game.game_seconds:
		_issue(events.pop_front())
	if game.game_seconds >= _next_minute:
		_next_minute = game.game_seconds + 60.0
		_resume_orders()


## A battery that has limbered up or drawn off stays where it has gone until it is ordered again.
func note_event(e: Dictionary) -> void:
	if e.has("limbered") or e.has("drew_off"):
		standing.erase(e["unit"])


func _world(at: Array) -> Vector2:
	return Vector2(float(at[0]) * 10.0, game.terrain.size.y - float(at[1]) * 10.0)


func _matches(c, e: Dictionary) -> bool:
	var parts: PackedStringArray = str(e["who"]).split("/")
	for i in parts.size():
		if i >= c.path.size():
			return false
		var have := str(c.path[i])
		if parts[i] == "":
			if have != "":
				return false
		elif not have.begins_with(parts[i]):
			return false
	if e.has("units"):
		var named := false
		for n in e["units"]:
			if str(c.info["name"]).begins_with(str(n)):
				named = true
		if not named:
			return false
	return e.get("kinds", ["infantry", "artillery"]).has(c.kind)


func _issue(e: Dictionary) -> void:
	var units: Array = []
	var players: Array = []
	var mid := Vector2.ZERO
	for c in game.counters:
		if not c.active or not _matches(c, e):
			continue
		if game.high != null and game.high.runs(c):
			continue                                    # his commander-in-chief thinks for himself in this game
		if game.commands(c):
			players.append(c)
		else:
			units.append(c)
			mid += c.center
	if not players.is_empty():
		game.order_from_above(e, players)
	if units.is_empty():
		return
	if str(e["task"]) == "deploy":
		for c in units:
			if c.parent_counter == null and c.info.get("battalions", []).size() > 0:
				standing.erase(c)
				game._break_down(c, true)
		return
	var rx = game.combat.reactions
	if str(e["task"]) == "hold":
		if rx != null:
			rx.note_order(units, "hold", int(e.get("level", 2)))
		return
	if rx != null:
		for c in units:
			rx.holds.erase(c)
	mid /= float(units.size())
	var to := _world(e["to"])
	var spread := float(e.get("spread", 1.0))
	var standoff := float(e.get("standoff_km", plan.get("guns_standoff_km", 1.2))) * 10.0
	var task: String = e["task"]
	for c in units:
		var target: Vector2 = to + (c.center - mid) * spread
		var stance := "attack" if task == "attack" else "advance"
		if c.kind == "artillery" or c.kind == "hq":
			stance = "advance"
			if task != "retreat" and c.kind == "artillery":
				target -= (to - mid).normalized() * standoff
		target.x = clampf(target.x, 0.5, game.terrain.size.x - 0.5)
		target.y = clampf(target.y, 0.5, game.terrain.size.y - 0.5)
		standing[c] = {"target": target, "stance": stance, "retries": int(plan.get("attack_retries", 1)),
			"withdraw": task == "retreat"}
		_march(c)


func _march(c) -> void:
	var o: Dictionary = standing[c]
	if c.morale_state >= Combat.RETREATING or (game.combat.brigade_of(c).broken and not bool(o.get("withdraw", false))):
		return                                      # past obeying: taken up again when it has rallied
	c.stance = o["stance"]
	c.withdrawing = bool(o.get("withdraw", false))
	if not (c.withdrawing and c.blocked):
		c.blocked = false                           # in contact, a retreat has to break off first
	c.order_march(o["target"])


func _resume_orders() -> void:
	for c in standing.keys():
		if not is_instance_valid(c) or not c.active:
			continue
		var o: Dictionary = standing[c]
		if c.has_order or c.blocked or c.morale_state >= Combat.RETREATING \
				or (game.combat.brigade_of(c).broken and not bool(o.get("withdraw", false))):
			continue
		if o.has("withdraw") and not o["withdraw"] and c.withdrawing:
			c.withdrawing = false
		if c.center.distance_to(o["target"]) < 0.5:
			continue
		if o["stance"] == "attack":
			if int(o["retries"]) <= 0:
				standing.erase(c)
				continue
			o["retries"] = int(o["retries"]) - 1
		_march(c)


## Who holds a place the record watches: formed infantry (or guns, outside a village) of one
## side and none of the other. The measure the history test uses (tests/montecarlo.gd, _watch).
func holder(w: Dictionary) -> String:
	var at := _world(w["at"])
	var village: bool = str(w.get("kind", "")) == "village"
	var r := (0.25 if village else float(w["r_km"])) * 10.0
	var blue := false
	var white := false
	for c in game.counters:
		if not c.active or c.kind == "hq" or c.kind == "cavalry" or c.morale_state >= Combat.RETREATING:
			continue
		if c.center.distance_to(at) > r:
			continue
		if str(c.info["side"]) == "prussia":
			if c.kind == "infantry":
				blue = true
		elif c.kind == "infantry" or (c.guns > 0 and not village):
			white = true
	if blue and white:
		return "contested"
	if blue:
		return "prussia"
	if white:
		return "austria"
	return "empty"
