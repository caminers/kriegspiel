extends Node3D
## The fighting as it is seen on the map: who fires on whom, shells bursting where they fall, and
## where two bodies are hand to hand. It also gives each unit its sign (Counter.fight_sign), which
## the counter shows on its card.
##
## Display only. It reads what the umpire settled in the last pulse and changes nothing. In the
## reported view the player sees no more than his side does: of an enemy battery nobody sees,
## only the end of the shells' flight and their bursts are drawn, never where it stands.
##
## The movement is in assets/fighting.gdshader and goes by the real clock, so it also runs while the
## battle is stopped: that is when a commander looks. One streak or shell stands for many.

const Counter := preload("res://scripts/counter.gd")
const Terrain := preload("res://scripts/terrain.gd")
const Troops := preload("res://scripts/troops.gd")
const FigureModels := preload("res://scripts/figure_models.gd")
const SHADER := preload("res://assets/fighting.gdshader")

enum {RIBBON, BULLET, SHELL, BURST, MUZZLE, CLASH}
## Signs, the weightier the higher (Counter.fight_sign).
const QUIET := 0
const UNDER_FIRE := 1
const FIRING := 2
const HAND_TO_HAND := 3

const REDRAW := 0.25                # seconds between looks at where the troops now stand
const HOLD_FIRE := 1500             # at the fast rates a pulse is over in a moment: what it showed
const HOLD_MELEE := 3500            # stays at least this long, in milliseconds
const HIDDEN_END := 3.0             # of fire from an unseen enemy the last 300 m are drawn
const SHELL_PACE := 14.0            # map units a second a shell crosses the map (about 5 times life)
const RIFLE_COLOUR := Color(1.0, 0.93, 0.62, 0.95)
const ROOM := 6000                  # the most streaks, shells and bursts drawn at once
const SCRUM := 26                   # figures a side in a hand-to-hand fight seen close to

var game = null
var shown := true                   # View menu: gunfire and shells (the signs always show)
var lines: MultiMeshInstance3D      # the ribbons, cut fine to follow the ground
var shots: MultiMeshInstance3D      # everything else
var mat: ShaderMaterial
var fires := {}                     # firing counter -> {"to", "rifles", "guns", "seen": ms}
var clashes := {}                   # attacking counter -> {"with", "at", "wide", "steel", "seen": ms, "node", "mark"}
var _signs := {}                    # counter -> [sign, ms]
var _pulse := -1
var _due := 0.0
var _n := 0
var _m := 0
var record = null                   # an Array to list what is drawn in, for the test (headless keeps no pictures)


func _init(p_game) -> void:
	game = p_game


func _ready() -> void:
	mat = ShaderMaterial.new()
	mat.shader = SHADER
	for p in ["height_tex", "map_size", "cell", "base_m"]:
		mat.set_shader_parameter(p, game.terrain.material.get_shader_parameter(p))
	mat.render_priority = 5
	lines = _batch(24, 300)
	shots = _batch(1, ROOM)


func _batch(cuts: int, room: int) -> MultiMeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in cuts:
		for c in [Vector2(i, 0), Vector2(i + 1, 0), Vector2(i + 1, 1), Vector2(i, 0), Vector2(i + 1, 1), Vector2(i, 1)]:
			st.set_uv(Vector2(c.x / cuts, c.y))
			st.add_vertex(Vector3(c.x / cuts, 0.0, c.y))
	var node := MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = st.commit()
	mm.instance_count = room
	mm.visible_instance_count = 0
	node.multimesh = mm
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-10.0, -10.0, -10.0), Vector3(game.terrain.size.x + 20.0, 80.0, game.terrain.size.y + 20.0))
	add_child(node)
	return node


func _process(delta: float) -> void:
	if game.combat.pulse != _pulse:
		_pulse = game.combat.pulse
		note_pulse()
		_due = 0.0
	_due -= delta
	if _due <= 0.0:
		_due = REDRAW
		redraw()


## What the umpire settled in the pulse just played.
func note_pulse() -> void:
	var now := Time.get_ticks_msec()
	for c in game.counters:
		if not c.active:
			continue
		var sign := QUIET
		if c.firing and c.fire_on != null and is_instance_valid(c.fire_on):
			fires[c] = {"to": c.fire_on, "rifles": c.fire_rifles, "guns": c.fire_guns, "seen": now}
			sign = FIRING
		elif c.lost_pulse > 0 and not c.in_melee:
			sign = UNDER_FIRE
		if c.in_melee:
			sign = HAND_TO_HAND
			var d = c.melee_with
			if d != null and is_instance_valid(d) and not (clashes.has(d) and clashes[d]["with"] == c and clashes[d]["pulse"] == _pulse):
				_note_clash(c, d, now)
		if sign != QUIET:
			_signs[c] = [sign, now]


func _note_clash(a, d, now: int) -> void:
	if clashes.has(a):
		_drop_clash(a)
	# The beaten side may be gone already by the end of the pulse; what is kept is where they met.
	var ga: Vector2 = a.fought_at if a.fought_at != Vector2.INF else a.center
	var gd: Vector2 = d.fought_at if d.fought_at != Vector2.INF else d.center
	clashes[a] = {"with": d, "at": (ga + gd) * 0.5, "way": gd - ga, "wide": clampf(minf(a.frontage, d.frontage) * 0.5, 0.4, 3.0),
		"steel": a.melee_steel, "seen": now, "pulse": _pulse, "node": null}


func _drop_clash(a) -> void:
	if clashes[a]["node"] != null:
		clashes[a]["node"].queue_free()
	clashes.erase(a)


# -------------------------------------------------------------------- drawing ----

## Lays everything out again for where the troops are and how the map is seen now.
func redraw() -> void:
	var now := Time.get_ticks_msec()
	_n = 0
	_m = 0
	var view: float = game.cam.size
	var tiles: bool = Counter.as_tiles
	mat.set_shader_parameter("k", game.terrain.exaggeration / Terrain.M_PER_UNIT)
	mat.set_shader_parameter("lift", 0.06 * game.terrain.object_scale() if Counter.as_figures else 0.25)
	mat.set_shader_parameter("pull", Counter.tile_side * 0.35 if tiles else (0.0 if Counter.as_figures else 1.4))
	_set_signs(now)
	var streams := {}
	for c in fires.keys():
		var f: Dictionary = fires[c]
		if not is_instance_valid(c) or not is_instance_valid(f["to"]) or not c.active \
				or (not (c.firing and c.fire_on == f["to"]) and now - int(f["seen"]) > HOLD_FIRE):
			fires.erase(c)
			continue
		if not shown:
			continue
		var t = f["to"]
		var own: bool = game._command_side(c.info["side"]) == game.player_side
		if not c.visible and not t.visible:
			continue                                # neither end of it is known to the player
		if not t.visible and not own:
			continue
		var from = c.stack_top if tiles and c.stack_top != null else c
		var to = t.stack_top if tiles and t.stack_top != null else t
		# Units under one card firing at one card make one stream, or the map is lost under lines.
		var key: Array = [from, to, c.visible]
		if not streams.has(key):
			streams[key] = {"rifles": 0, "guns": 0, "c": c, "t": t}
		var s: Dictionary = streams[key]
		if f["rifles"]:
			s["rifles"] += c.men
		if f["guns"]:
			s["guns"] += c.guns
	for key in streams:
		_stream(key[0], key[1], key[2], streams[key], view, tiles)
	for a in clashes.keys():
		var h: Dictionary = clashes[a]
		var over: bool = not is_instance_valid(a) or not is_instance_valid(h["with"])
		if over or (not (a.in_melee and a.melee_with == h["with"]) and now - int(h["seen"]) > HOLD_MELEE):
			_drop_clash(a)
			continue
		_clash(a, h, view, tiles)
	lines.multimesh.visible_instance_count = _m
	shots.multimesh.visible_instance_count = _n


func _set_signs(now: int) -> void:
	for c in _signs.keys():
		if not is_instance_valid(c):
			_signs.erase(c)
			continue
		var s: Array = _signs[c]
		var still: bool = c.active and ((s[0] == HAND_TO_HAND and c.in_melee) or (s[0] == FIRING and c.firing)
			or (s[0] == UNDER_FIRE and c.lost_pulse > 0))
		var hold: int = HOLD_MELEE if s[0] == HAND_TO_HAND else HOLD_FIRE
		if not still and now - int(s[1]) > hold:
			_signs.erase(c)
			c.show_sign(QUIET)
		else:
			c.show_sign(int(s[0]))


## How far a body reaches to either side of a line of fire.
func _half_width(u, on: Vector2) -> float:
	var by := on.orthogonal()
	return absf(u.right().dot(by)) * u.frontage * 0.5 + absf(u.forward().dot(by)) * u.draw_depth() * 0.5


func _stream(from, to, origin_known: bool, s: Dictionary, view: float, tiles: bool) -> void:
	var a: Vector2 = from.center
	var b: Vector2 = to.center
	var way := b - a
	var far := way.length()
	if far < 0.01:
		return
	var on := way / far
	var wa := _half_width(from, on)
	var wb := _half_width(to, on)
	if tiles:
		# the cards stand over the ground, so the line runs from the front of the one to the near edge of the other
		var side: float = Counter.tile_side
		a += on * minf(absf(from.forward().dot(on)) * from.draw_depth() * 0.5, far * 0.3)
		b -= on * minf(absf(to.forward().dot(on)) * to.draw_depth() * 0.5, far * 0.3)
		wa = side * 0.30
		wb = side * 0.30
	else:
		var edge: float = absf(from.forward().dot(on)) * from.draw_depth() * 0.5
		a += on * minf(edge, far * 0.4)
		var place: int = game.combat.village_at(b)
		if place >= 0:
			wb = maxf(wb, float(game.combat.villages[place]["r"]) * 0.8)
	far = a.distance_to(b)
	var hidden := 0.0 if origin_known else clampf(1.0 - HIDDEN_END / maxf(far, 0.1), 0.0, 0.98)
	var seed_no := float((from.uid * 31 + to.uid * 7) % 911)
	var side_colour: Color = s["c"].fill
	side_colour = side_colour.lightened(0.15) if side_colour.get_luminance() < 0.6 else side_colour
	if origin_known:
		var wide: float = Counter.tile_side * 0.10 if tiles else clampf(view * 0.007, 0.03, 0.3)
		side_colour.a = 0.80 if tiles else (0.30 if Counter.as_figures else 0.6)
		_add_line(a, b, wide, seed_no, side_colour)
	if s["rifles"] > 0:
		var streaks := 9 if tiles else clampi(int(wa * 5.0), 6, 36)
		var size := maxf(0.018, view * 0.0026)
		for i in streaks:
			var pace := clampf(far * 1.6, view * 0.25, 40.0)
			_add(BULLET, a, wa, b, wb, far / pace, 1.0, hidden, size, seed_no + i * 1.37, RIFLE_COLOUR)
			if origin_known and not tiles and i % 2 == 0:
				_add(MUZZLE, a, wa, b, wb, 1.3, 1.0, 0.0, maxf(0.05, view * 0.006), seed_no + i * 1.37, Color(1, 1, 1, 0.8))
	if s["guns"] > 0:
		var shells := clampi(int(s["guns"] / 6.0), 2, 5) if tiles else clampi(int(s["guns"] / 3.0), 2, 12)
		var burst := Counter.tile_side * 0.30 if tiles else maxf(0.45, view * 0.035)
		var ball := Counter.tile_side * 0.06 if tiles else maxf(0.05, view * 0.006)
		var flight := clampf(far / SHELL_PACE, 0.45, 1.8)
		var period := flight + 1.7
		for i in shells:
			var no := seed_no + 0.5 + i * 2.11
			_add(SHELL, a, wa, b, wb, period, flight / period, hidden, ball, no, Color.WHITE)
			_add(BURST, a, wa, b, wb, period, flight / period, 0.0, burst, no, Color.WHITE)
			if origin_known:
				_add(MUZZLE, a, wa, b, wb, period, 1.0, 0.0, burst * 0.55, no, Color.WHITE)


func _pack(a: Vector2, wa: float, b: Vector2, wb: float, period: float, flight: float, hidden: float, what: int, size: float, no: float) -> Transform3D:
	return Transform3D(Vector3(a.x, a.y, wa), Vector3(b.x, b.y, wb), Vector3(period, flight, hidden), Vector3(what, size, no))


func _add(what: int, a: Vector2, wa: float, b: Vector2, wb: float, period: float, flight: float, hidden: float, size: float, no: float, col: Color) -> void:
	if _n >= ROOM:
		return
	var t := _pack(a, wa, b, wb, period, flight, hidden, what, size, no)
	if record != null:
		record.append(t)
	shots.multimesh.set_instance_transform(_n, t)
	shots.multimesh.set_instance_color(_n, col)
	_n += 1


func _add_line(a: Vector2, b: Vector2, wide: float, no: float, col: Color) -> void:
	if _m >= lines.multimesh.instance_count:
		return
	var t := _pack(a, 0.0, b, 0.0, 1.0, 1.0, 0.0, RIBBON, wide, no)
	if record != null:
		record.append(t)
	lines.multimesh.set_instance_transform(_m, t)
	lines.multimesh.set_instance_color(_m, col)
	_m += 1


# ---------------------------------------------------------------- hand to hand ----

## Where two bodies met: dust and glints, and from close to, men of both sides mixed together.
## Not in the open, where the rules follow the record that one side went before the bayonets
## crossed (Combat._melee, `steel`): there only the sign and the dust tell of the assault.
func _clash(a, h: Dictionary, view: float, tiles: bool) -> void:
	var seen: bool = a.visible or h["with"].visible
	if h["node"] != null:
		h["node"].visible = seen and Counter.as_figures
	if not seen:
		return
	var at: Vector2 = h["at"]
	var wide: float = maxf(h["wide"], Counter.tile_side * 0.3 if tiles else 0.0)
	var size := maxf(0.28, view * 0.02)
	for i in 14:
		_add(CLASH, at, 0.0, at, wide * 0.6, 1.1 + 0.05 * i, 1.0, 0.0, size, float(a.uid % 97) + i * 1.9, Color.WHITE)
	if Counter.as_figures and h["steel"] and h["node"] == null:
		h["node"] = _scrum(a, h)


func _scrum(a, h: Dictionary) -> Node3D:
	var node := Node3D.new()
	add_child(node)
	var along: Vector2 = (h["way"] as Vector2).normalized() if (h["way"] as Vector2).length() > 0.01 else a.forward()
	var by: Vector2 = along.orthogonal()
	for u in [a, h["with"]]:
		var mine: bool = u == a
		var kind := "horseman" if u.kind == "cavalry" else "soldier"
		var m: Dictionary = FigureModels.model(kind, u.info["side"], "fire")
		var mmi := MultiMeshInstance3D.new()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = m["mesh"]
		mm.instance_count = SCRUM
		for i in SCRUM:
			var u0 := (float(i) + 0.5) / SCRUM * 2.0 - 1.0
			var deep := 0.035 + 0.05 * absf(sin(i * 12.9898 + a.uid))
			var p: Vector2 = h["at"] + by * (u0 * float(h["wide"]) * 0.6 + 0.02 * sin(i * 7.1)) + along * (-deep if mine else deep)
			var face: Vector2 = (along if mine else -along).rotated(sin(i * 3.7 + (0.0 if mine else 2.0)) * 0.5)
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, atan2(-face.x, -face.y)), Vector3(p.x, 0.0, p.y)))
			mm.set_instance_color(i, Color.WHITE)
			mm.set_instance_custom_data(i, Color(u.fill.r, u.fill.g, u.fill.b, 1.0))
		mmi.multimesh = mm
		mmi.material_override = a.troops._material(Color(0, 0, 0, 0), m["tex"])
		mmi.visibility_range_end = Troops.SEEN_WITHIN
		mmi.custom_aabb = AABB(Vector3(h["at"].x - 4.0, -1.0, h["at"].y - 4.0), Vector3(8.0, 30.0, 8.0))
		node.add_child(mmi)
	return node
