extends SceneTree
## Headless check of what the map says about cover, ground and sight (scripts/sight.gd), and of the
## standing cards: that they say what the umpire's rules say, that they give nothing away in the
## reported view, and that a click on a card finds its unit at every zoom.
##   godot --headless --path . --script res://tests/sight_checks.gd

var game = null
var frame := 0
var failed := 0


func _initialize() -> void:
	game = load("res://main.tscn").instantiate()
	root.add_child(game)


func _check(what: String, ok: bool) -> void:
	if not ok:
		failed += 1
	print("%s  %s" % ["ok  " if ok else "FAIL", what])


func _foes(u) -> Array:
	return game.counters.filter(func(e) -> bool:
		return e.active and e.kind != "hq" and game._command_side(e.info["side"]) != game._command_side(u.info["side"]))


func _process(_delta: float) -> bool:
	frame += 1
	if frame < 4:
		return false
	game.ui.start.visible = false
	game.paused = true
	_ground()
	_umpire()
	_cards()
	_secrets()
	print("sight_checks: ", "all passed" if failed == 0 else "%d FAILED" % failed)
	quit(1 if failed > 0 else 0)
	return true


func _place(name_: String) -> Vector2:
	for g in game.parser.gazetteer:
		if g["kind"] == "village" and str(g["name"]) == name_:
			return g["at"]
	return Vector2.INF


func _ground() -> void:
	_check("Chlum stands on a rise", game.sight.rise_at(_place("Chlum")) > 5.0)
	_check("Rosberitz lies in a hollow", game.sight.rise_at(_place("Rosberitz")) < -5.0)
	var p := Vector2(150.0, 110.0)
	var sum := 0.0
	for y in range(100, 121):
		for x in range(140, 161):
			sum += game.terrain.metres_at(x, y)
	_check("a rise is measured against the mean of the country within 1 km",
		absf(game.sight.rise_at(p) - (game.terrain.metres_at(p.x, p.y) - sum / 441.0)) < 0.01)
	var u = null
	for c in game.counters:
		if c.active and c.kind == "infantry":
			u = c
			break
	var home: Vector2 = u.center
	u.center = _place("Chlum")
	game.sight.set_ground_signs()
	_check("a unit in Chlum shows a house and a rise", u.cover_sign == "village" and u.rise_sign == 1)
	u.center = home
	game.sight.set_ground_signs()
	var right := true
	for c in game.counters:
		if c.active and c.kind != "hq":
			right = right and (c.cover_sign != "") == (float(game.combat.cover_for(c)["c"]) < 1.0)
	_check("every cover sign agrees with the rules", right)


## The display asks the same question as the umpire, and leaves the umpire's notes alone.
func _umpire() -> void:
	var own: Array = game.counters.filter(func(c) -> bool: return c.active and c.kind != "hq" and game.sight._own(c))
	var pairs := 0
	var agree := true
	var cut_agrees := true
	var before: int = game.combat._los_cache.size()
	var answers := {}
	game.sight.cut_on = true
	for i in range(0, own.size(), 9):
		game.selected = own[i]
		for e in _foes(own[i]).slice(0, 40):
			answers[[own[i], e]] = game.combat.looks(own[i], e)
			game.sight._aim_unit = e
			game.sight._cut_to(own[i], e.center)
			cut_agrees = cut_agrees and game.sight.cut["seen"] == answers[[own[i], e]]
	_check("asking for the display leaves the umpire's notes alone", game.combat._los_cache.size() == before)
	for k in answers:
		pairs += 1
		agree = agree and game.combat.sees(k[0], k[1]) == answers[k]
	_check("the display and the umpire agree on %d pairs, %d of them in sight" % [pairs, answers.values().count(true)], agree and pairs > 100)
	_check("the side view gives the same verdict", cut_agrees)
	game.sight.cut_on = false
	game.selected = null
	var u = own[0]
	for c in own:
		if game.sight.count_seen(c) > game.sight.count_seen(u):
			u = c
	game._select(u)
	var seen: Array = game.sight.foes_of(u).filter(func(e) -> bool: return game.combat.looks(u, e))
	_check("the card counts the enemy units it sees (%d)" % seen.size(), u.sees_count == seen.size())
	game._on_key(KEY_Z)
	var dims := true
	for e in game.sight.foes_of(u):
		dims = dims and e.dimmed != seen.has(e)
	_check("Z darkens just the enemy units it cannot see", dims and game.sight.shade_on)
	game._on_key(KEY_Z)
	_check("Z again lights them", not game.counters.any(func(c) -> bool: return c.dimmed))
	game._on_key(KEY_X)
	_check("X opens the side view", game.panels.cut_panel.visible or not game.panels.bar.visible)
	game._on_key(KEY_X)
	_check("X again puts it away", not game.panels.cut_panel.visible)
	game._select(null)


func _cards() -> void:
	for table in [false, true]:
		if game.perspective == table:
			game._on_key(KEY_C)
		for zoom in [120.0, 45.0, 20.0, 9.0]:
			var tried := 0
			var found := true
			for c in game.counters:
				if not c.active or not c.visible or c.kind == "hq" or tried >= 12:
					continue
				game.rig.position = game.terrain.point(c.center.x, c.center.y)
				game.cam.size = zoom
				game._zoom(1.0)
				if c.stack_top != null:
					continue
				var r: Rect2 = game._card_rect(c)
				var hit = game._unit_at(r.get_center())
				if hit == null:
					found = false
				elif hit != c:                      # another card lies over this one there
					var over: Rect2 = game._card_rect(hit)
					over.size.y *= 1.4
					found = found and over.has_point(r.get_center())
				tried += 1
			_check("%s, %d hm of ground in view: a click on a card finds a unit whose card is there" % ["map table" if table else "3D view", int(zoom)], found and tried > 0)
	if not game.perspective:
		game._on_key(KEY_C)


## In the reported view an enemy known only by sight has no name anywhere, and what it sees is not told.
func _secrets() -> void:
	game.ui._begin()
	game.paused = true
	if game.true_view:
		game._on_key(KEY_T)
	for c in game.counters:
		c.visible = c.active
	game.sight.set_ground_signs()
	var told := false
	var named := false
	var unknown := 0
	for c in game.counters:
		if not c.active or not c.visible or game._known(c):
			continue
		unknown += 1
		told = told or c.sees_count >= 0
		game.panels.show_tag(c, Vector2(400.0, 400.0))
		named = named or game.panels.tag_name.text.contains(str(c.info["name"]))
	_check("none of %d enemy cards tells what the enemy sees" % unknown, not told and unknown > 10)
	_check("the tag at the pointer does not name the enemy", not named)
	game.panels.show_tag(null, Vector2.ZERO)
	for c in game.counters:
		if c.active and not game._known(c):
			var was: bool = c.visible
			c.visible = false
			var hit = game._counter_at(c.center, true)
			_check("an enemy nobody sees cannot be found by clicking", hit != c)
			c.visible = was
			break
