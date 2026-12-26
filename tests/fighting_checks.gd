extends SceneTree
## Headless check of the fighting as drawn on the map (scripts/fighting.gd): signs, lines of fire,
## shells and hand-to-hand marks for a few staged fights, and that the reported view does not give
## away an enemy battery nobody sees.
##   godot --headless --path . --script res://tests/fighting_checks.gd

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


func _unit(side: String, kind: String):
	for c in game.counters:
		if c.active and c.info["side"] == side and c.kind == kind:
			return c
	return null


## The things drawn, by kind: {kind: [transforms]}. Lines of fire are listed under RIBBON.
func _drawn() -> Dictionary:
	var out := {}
	for t in game.fighting.record:
		var what := int(round(t.origin.x))
		if not out.has(what):
			out[what] = []
		out[what].append(t)
	return out


func _look() -> Dictionary:
	game.fighting.record = []
	game.fighting.note_pulse()
	game.fighting.redraw()
	return _drawn()


func _quiet() -> void:
	for c in game.counters:
		c.firing = false
		c.fire_on = null
		c.in_melee = false
		c.melee_with = null
		c.lost_pulse = 0
	game.fighting.fires.clear()
	game.fighting._signs.clear()
	for c in game.counters:
		c.show_sign(0)


func _process(_delta: float) -> bool:
	frame += 1
	if frame < 3:
		return false
	var f = game.fighting
	var foot = _unit("prussia", "infantry")
	var guns = _unit("austria", "artillery")
	var foe = _unit("austria", "infantry")

	_quiet()
	_check("nothing is drawn when nobody fights", _look().is_empty())

	foot.firing = true
	foot.fire_on = foe
	foot.fire_rifles = true
	foot.fire_guns = false
	foe.lost_pulse = 20
	var seen := _look()
	_check("a brigade that fires has the firing sign, its target the sign of being under fire",
		foot.fight_sign == f.FIRING and foe.fight_sign == f.UNDER_FIRE)
	_check("rifle fire is a line and streaks, without shells",
		seen.get(f.RIBBON, []).size() == 1 and seen.has(f.BULLET) and not seen.has(f.SHELL))
	var line: Transform3D = seen[f.RIBBON][0]
	var a := Vector2(line.basis.x.x, line.basis.x.y)
	var b := Vector2(line.basis.y.x, line.basis.y.y)
	_check("the line runs from the firer towards the target",
		a.distance_to(foot.center) < a.distance_to(foe.center) and b.distance_to(foe.center) < b.distance_to(foot.center))

	_quiet()
	guns.firing = true
	guns.fire_on = foot
	guns.fire_rifles = false
	guns.fire_guns = true
	foot.lost_pulse = 10
	seen = _look()
	_check("every shell of a battery has a burst where it lands",
		seen.has(f.SHELL) and seen[f.SHELL].size() == seen[f.BURST].size() and seen.get(f.RIBBON, []).size() == 1)

	guns.visible = false                            # as main hides an enemy the player's side does not see
	seen = _look()
	_check("of a battery nobody sees there is no line and no flash", not seen.has(f.RIBBON) and not seen.has(f.MUZZLE))
	var far: float = guns.center.distance_to(foot.center)
	_check("only the last 300 m of its shells are drawn, and the bursts", seen.has(f.BURST) and seen[f.SHELL].all(
		func(t: Transform3D) -> bool: return (1.0 - t.basis.z.z) * far < f.HIDDEN_END + 1.0))
	foot.visible = false
	_check("a fight with neither side in sight is not drawn", _look().is_empty())
	foot.visible = true
	guns.visible = true

	f.shown = false
	_check("J takes the fire off the map and leaves the signs", _look().is_empty() and guns.fight_sign == f.FIRING)
	f.shown = true

	_quiet()
	foot.in_melee = true
	foot.melee_with = foe
	foot.melee_steel = true
	foe.in_melee = true
	foe.melee_with = foot
	seen = _look()
	_check("two brigades hand to hand carry the crossed blades and make one mark between them",
		foot.fight_sign == f.HAND_TO_HAND and foe.fight_sign == f.HAND_TO_HAND and f.clashes.size() == 1 and seen.has(f.CLASH))

	print("fighting_checks: %s" % ("all passed" if failed == 0 else "%d FAILED" % failed))
	return true
