extends Node3D
## What the ground does for a unit, shown to the player: the cover it has, whether it stands on a
## rise or in a hollow, and what it can and cannot see.
##
## Three ways of showing it. The signs on the strip under every card (Counter._draw_strip) are always
## there. The shade over the ground the picked unit cannot see (Z) and the side view, a cut through the
## ground from the picked unit to the pointer (X), are drawn only when asked for.
##
## Display only. Cover and sight are the umpire's own answers (Combat.cover_for, Combat.looks and
## Combat.line_of_sight). The one thing measured here is the lie of the ground, which the rules do not
## use: height gives no bonus in a fight, it decides only what is seen and how fast infantry marches.

const Counter := preload("res://scripts/counter.gd")
const Combat := preload("res://scripts/combat.gd")
const Terrain := preload("res://scripts/terrain.gd")
const MASK := preload("res://assets/sight_mask.gdshader")
const SHADE := preload("res://assets/sight_shade.gdshader")

const COUNTRY := 10                 # map units (1 km): the country round a place that its height is measured against
const RISE_M := 5.0                 # metres above or below the mean of that country that make a rise or a hollow (a choice
                                    # of this game: half the ground of the field lies within it)
const BUDGET_USEC := 2000           # time in a frame given to counting whom each unit sees
const LOOK_AGAIN := 1.0             # seconds between counts while the troops are moving
const MOST_EYES := 24               # units whose view is shown together (sight_mask.gdshader)
const TALL_CELL := 0.5              # map units: the grain of the picture of what stands on the ground
const CUT_STEPS := 4                # points drawn on the side view for each one the rules test
const SEEN := Color(0.25, 0.85, 0.25)
const NOT_SEEN := Color(0.92, 0.22, 0.12)

var game = null
var shade_on := false               # Z
var cut_on := false                 # X
var cut := {}                       # the side view as it stands: see _measure
var _sums := PackedFloat64Array()   # running sums of the heights at every map unit, for the mean of a square
var _across := 0
var _down := 0
var _queue: Array = []              # the player's units still to be counted for
var _unit = null                    # the one being counted for
var _foes: Array = []
var _foe := 0
var _found := 0
var _wait := 0.0
var _mask: SubViewport
var _mask_mat: ShaderMaterial
var _quad: MeshInstance3D
var _line: MeshInstance3D
var _aim := Vector2.INF             # where the side view looks to
var _aim_unit = null                # the unit under the pointer, if any: the view then follows it


func _init(p_game) -> void:
	game = p_game


func _ready() -> void:
	_sum_heights()
	_line = MeshInstance3D.new()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.no_depth_test = true
	mat.disable_fog = true
	mat.render_priority = 5
	_line.material_override = mat
	_line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_line)


# ------------------------------------------------------------ the lie of the ground ----

func _sum_heights() -> void:
	_across = int(game.terrain.size.x) + 1
	_down = int(game.terrain.size.y) + 1
	_sums.resize((_across + 1) * (_down + 1))
	for r in _down:
		var row := 0.0
		for c in _across:
			row += game.terrain.metres_at(c, r)
			_sums[(r + 1) * (_across + 1) + c + 1] = _sums[r * (_across + 1) + c + 1] + row


## Metres a place lies above (or, below nought, under) the mean height of the country within 1 km.
func rise_at(p: Vector2) -> float:
	var c0 := clampi(int(round(p.x)) - COUNTRY, 0, _across - 1)
	var c1 := clampi(int(round(p.x)) + COUNTRY, 0, _across - 1) + 1
	var r0 := clampi(int(round(p.y)) - COUNTRY, 0, _down - 1)
	var r1 := clampi(int(round(p.y)) + COUNTRY, 0, _down - 1) + 1
	var w := _across + 1
	var sum := _sums[r1 * w + c1] - _sums[r0 * w + c1] - _sums[r1 * w + c0] + _sums[r0 * w + c0]
	return game.terrain.metres_at(p.x, p.y) - sum / float((c1 - c0) * (r1 - r0))


func _rise_sign(metres: float) -> int:
	return 1 if metres >= RISE_M else (-1 if metres <= -RISE_M else 0)


## The unit's cover and ground in words, for the selection card.
func ground_words(u) -> PackedStringArray:
	var out := PackedStringArray()
	var cover: Dictionary = game.combat.cover_for(u)
	var saved := int(round((1.0 - float(cover["c"])) * 100.0))
	var place := "In the open"
	if str(cover["name"]) != "":
		place = "%s %s" % ["Behind" if cover["works"] else "In", cover["name"]]
	elif saved > 0:
		place = "Partly under cover"
	out.append("%s: %s." % [place, "no cover" if saved <= 0 else "rifle fire does it %d%% less harm" % saved])
	var rise := rise_at(u.center)
	if _rise_sign(rise) == 0:
		out.append("On level ground.")
	else:
		out.append("%s, %d m %s the country within 1 km." % (["On a rise", int(round(rise)), "above"] if rise > 0.0
			else ["In a hollow", int(round(-rise)), "below"]))
	return out


# ------------------------------------------------------------------- who sees whom ----

func _own(u) -> bool:
	return game._command_side(u.info["side"]) == game.player_side


## The enemy units the player knows of just now.
func foes_of(u) -> Array:
	var side: String = game._command_side(u.info["side"])
	return game.counters.filter(func(e) -> bool:
		return e.active and e.visible and e.kind != "hq" and game._command_side(e.info["side"]) != side)


func count_seen(u) -> int:
	var n := 0
	for e in foes_of(u):
		if game.combat.looks(u, e):
			n += 1
	return n


## Whether the player may be told what this unit sees.
func _told(u) -> bool:
	return u.kind != "hq" and game._known(u)


func _process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0:
		_wait = LOOK_AGAIN
		set_ground_signs()
		if _queue.is_empty() and _unit == null:
			_queue = game.counters.filter(func(c) -> bool: return c.active and _told(c))
		if shade_on:
			_shade()
		if cut_on:
			_measure()
	var stop := Time.get_ticks_usec() + BUDGET_USEC
	while Time.get_ticks_usec() < stop and _count_on():
		pass


## One more look by one unit at one enemy. False when there is nothing left to count.
func _count_on() -> bool:
	if _unit == null:
		if _queue.is_empty():
			return false
		_unit = _queue.pop_back()
		if not is_instance_valid(_unit) or not _unit.active:
			_unit = null
			return true
		_foes = foes_of(_unit)
		_foe = 0
		_found = 0
	if not is_instance_valid(_unit) or not _unit.active:
		_unit = null
		return true
	if _foe < _foes.size():
		var e = _foes[_foe]
		_foe += 1
		if is_instance_valid(e) and e.active and e.visible and game.combat.looks(_unit, e):
			_found += 1
		return true
	_set_seen(_unit, _found)
	_unit = null
	return true


func _set_seen(u, n: int) -> void:
	if u.sees_count != n:
		u.sees_count = n
		u.show_card()


## Cover and the lie of the ground on every card, and no number where the player is not told one.
func set_ground_signs() -> void:
	for c in game.counters:
		if not c.active or c.kind == "hq":
			continue
		var cover: Dictionary = game.combat.cover_for(c)
		var sign := ""
		if cover["works"]:
			sign = "works"
		elif float(cover["c"]) < 1.0:
			sign = "village" if game.combat.village_at(c.center) >= 0 else "wood"
		var rise := _rise_sign(rise_at(c.center))
		var told := _told(c)
		if sign != c.cover_sign or rise != c.rise_sign or (not told and c.sees_count >= 0):
			c.cover_sign = sign
			c.rise_sign = rise
			if not told:
				c.sees_count = -1
			c.show_card()


## Called when another unit is picked, or the view of the field changes hands.
func picked() -> void:
	var u = game.selected
	if u != null and _told(u):
		_set_seen(u, count_seen(u))
	_wait = 0.0
	if shade_on or _quad != null:
		_shade()
	if cut_on:
		_measure()


func toggle_shade() -> void:
	shade_on = not shade_on
	_shade()


func toggle_cut() -> void:
	cut_on = not cut_on
	if cut_on and _aim == Vector2.INF:
		_aim = Vector2(game.rig.position.x, game.rig.position.z)
	_measure()


# --------------------------------------------------------- the ground it cannot see ----

## The units whose view is shown: the one picked, or all of the formation the order would go to.
func eyes() -> Array:
	if game.selected == null:
		return []
	if game.scope == 0:
		return [game.selected]
	var out: Array = game.group.filter(func(c) -> bool: return c.active and c.kind != "hq")
	return out.slice(0, MOST_EYES)


func _shade() -> void:
	var who := eyes() if shade_on else []
	for c in game.counters:
		var dim := false
		if not who.is_empty() and c.active and c.visible and c.kind != "hq" and not who.has(c) \
				and game._command_side(c.info["side"]) != game._command_side(who[0].info["side"]):
			dim = not who.any(func(u) -> bool: return game.combat.looks(u, c))
		if dim != c.dimmed:
			c.dimmed = dim
			c.show_card()
	if who.is_empty():
		if _quad != null:
			_quad.visible = false
		return
	if _mask == null:
		_make_mask()
	var body := PackedVector4Array()
	var facing := PackedVector4Array()
	for u in who:
		body.append(Vector4(u.center.x, u.center.y, u.frontage * 0.5, u.depth * 0.5))
		facing.append(Vector4(u.right().x, u.right().y, u.forward().x, u.forward().y))
	body.resize(MOST_EYES)
	facing.resize(MOST_EYES)
	_mask_mat.set_shader_parameter("body", body)
	_mask_mat.set_shader_parameter("facing", facing)
	_mask_mat.set_shader_parameter("count", who.size())
	_mask_mat.set_shader_parameter("reach", game.combat.visibility_m / 100.0)
	_mask.render_target_update_mode = SubViewport.UPDATE_ONCE
	_quad.visible = true


## Built the first time it is asked for: the picture the graphics card paints the seen ground into, and
## the sheet before the camera that darkens the rest.
func _make_mask() -> void:
	var t: Terrain = game.terrain
	_mask_mat = ShaderMaterial.new()
	_mask_mat.shader = MASK
	_mask_mat.set_shader_parameter("height_tex", t.material.get_shader_parameter("height_tex"))
	_mask_mat.set_shader_parameter("tall_tex", _tall_picture())
	_mask_mat.set_shader_parameter("map_size", t.size)
	_mask_mat.set_shader_parameter("cell", t.cell)
	_mask_mat.set_shader_parameter("always", Combat.ALWAYS_SEEN)
	_mask_mat.set_shader_parameter("end_clear", Combat.END_CLEAR)
	_mask_mat.set_shader_parameter("eye_m", Combat.EYE_M)
	_mask = SubViewport.new()
	_mask.size = Vector2i(t.size / t.cell)
	_mask.disable_3d = true
	_mask.render_target_update_mode = SubViewport.UPDATE_ONCE
	var sheet := ColorRect.new()
	sheet.size = Vector2(_mask.size)
	sheet.material = _mask_mat
	_mask.add_child(sheet)
	add_child(_mask)
	_quad = MeshInstance3D.new()
	_quad.mesh = QuadMesh.new()
	var mat := ShaderMaterial.new()
	mat.shader = SHADE
	mat.render_priority = -10
	mat.set_shader_parameter("mask", _mask.get_texture())
	mat.set_shader_parameter("map_size", t.size)
	_quad.material_override = mat
	_quad.extra_cull_margin = 16000.0
	_quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_quad.position = Vector3(0.0, 0.0, -5.0)
	game.cam.add_child(_quad)


## What stands on the ground, in metres, as the rules have it: woods and villages hide what is behind them.
func _tall_picture() -> ImageTexture:
	var across := int(game.terrain.size.x / TALL_CELL)
	var down := int(game.terrain.size.y / TALL_CELL)
	var img := Image.create(across, down, false, Image.FORMAT_L8)
	for v in game.combat.villages:
		var r: float = v["r"]
		_fill(img, Rect2(v["at"] - Vector2(r, r), Vector2(r, r) * 2.0), Combat.VILLAGE_SCREEN_M,
			func(p: Vector2) -> bool: return p.distance_to(v["at"]) <= r)
	for w in game.combat.woods:
		_fill(img, w["bounds"], Combat.WOOD_SCREEN_M,
			func(p: Vector2) -> bool: return Geometry2D.is_point_in_polygon(p, w["outline"]))
	return ImageTexture.create_from_image(img)


func _fill(img: Image, box: Rect2, metres: float, inside: Callable) -> void:
	var from := Vector2i((box.position / TALL_CELL).floor()).clamp(Vector2i.ZERO, img.get_size() - Vector2i.ONE)
	var to := Vector2i((box.end / TALL_CELL).floor()).clamp(Vector2i.ZERO, img.get_size() - Vector2i.ONE)
	for y in range(from.y, to.y + 1):
		for x in range(from.x, to.x + 1):
			if inside.call((Vector2(x, y) + Vector2(0.5, 0.5)) * TALL_CELL):
				img.set_pixel(x, y, Color8(int(metres), int(metres), int(metres)))


# ------------------------------------------------------------------- the side view ----

## The pointer has moved: the side view looks to the unit under it, or to that point of the ground.
func aim(p: Vector2, unit) -> void:
	if not cut_on:
		return
	_aim = p
	_aim_unit = unit if unit != game.selected else null
	_measure()


## Works out the cut from the unit picked to the point aimed at: {"title", "verdict", "seen", "stop",
## "points": [[metres along, metres of ground, metres standing on it]], "eye", "mark"}. The verdict is the
## umpire's: from the unit's middle or from its nearer edge, whichever sees the place.
func _measure() -> void:
	cut = {}
	_line.mesh = null
	var u = game.selected
	if cut_on and u != null and _aim != Vector2.INF:
		var to := _aim
		if _aim_unit != null and is_instance_valid(_aim_unit) and _aim_unit.active and _aim_unit.visible:
			to = _aim_unit.center
		else:
			_aim_unit = null
		to = to.clamp(Vector2.ZERO, game.terrain.size)
		if to.distance_to(u.center) > 0.5:
			_cut_to(u, to)
	if game.panels != null:
		game.panels.show_cut(cut)


func _cut_to(u, to: Vector2) -> void:
	var combat = game.combat
	var from: Vector2 = combat._edge_towards(u, to)
	var end := to
	var seen: bool = combat.line_of_sight(from, to)
	if not seen and combat.line_of_sight(u.center, to):
		from = u.center
		seen = true
	if _aim_unit != null and not seen and combat.looks(u, _aim_unit):
		# the unit is seen by the edge of the ground it holds
		end = combat._edge_towards(_aim_unit, u.center)
		seen = true
		if not combat.line_of_sight(from, end):
			from = u.center
	var far := from.distance_to(end)
	var steps := maxi(1, int(ceil(far)))
	var eye: float = game.terrain.metres_at(from.x, from.y) + Combat.EYE_M
	var mark: float = game.terrain.metres_at(end.x, end.y) + Combat.EYE_M
	var points: Array = []
	var stop := -1
	var why := ""
	for i in steps * CUT_STEPS + 1:
		var t := float(i) / float(steps * CUT_STEPS)
		var p := from.lerp(end, t)
		var ground: float = game.terrain.metres_at(p.x, p.y)
		var wood: bool = combat._in_wood(p)
		var tall: float = Combat.WOOD_SCREEN_M if wood else (Combat.VILLAGE_SCREEN_M if combat._in_village(p) else 0.0)
		points.append([t * far * 100.0, ground, tall])
		if seen or stop >= 0 or i % CUT_STEPS != 0 or i == 0 or i == steps * CUT_STEPS or far <= Combat.ALWAYS_SEEN:
			continue
		var line := lerpf(eye, mark, t)
		var clear: bool = t * far <= Combat.END_CLEAR or far - t * far <= Combat.END_CLEAR
		if ground > line or (not clear and ground + tall > line):
			stop = i
			why = "the ground" if ground > line else ("trees" if wood else "houses")
			why += " %s out" % ("%d m" % (int(round(t * far * 10.0)) * 10) if t * far < 10.0 else "%.1f km" % (t * far / 10.0))
	var name_ := "that point"
	if _aim_unit != null:
		name_ = str(_aim_unit.info["name"]) if game._known(_aim_unit) else "the enemy there"
	else:
		var place: Dictionary = game.parser.place_at(to)
		if not place.is_empty():
			name_ = str(game.parser._place_label(place))
	var verdict := "In sight."
	if not seen:
		verdict = "Out of sight: more than %d km away." % int(combat.visibility_m / 1000.0) if stop < 0 else "Out of sight: hidden by %s." % why
	cut = {"title": "%s to %s, %.1f km" % [str(u.info["name"]) if game._known(u) else "The enemy", name_, far / 10.0],
		"verdict": verdict, "seen": seen, "stop": stop, "points": points, "eye": eye, "mark": mark}
	_draw_line_of_sight(from, end, points.size() - 1, stop, seen)


## The same line on the map: green as far as the view reaches, then red and broken.
func _draw_line_of_sight(from: Vector2, to: Vector2, n: int, stop: int, seen: bool) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var side: Vector2 = (to - from).normalized().orthogonal() * Counter.edge_zoom * 0.0022
	for i in n:
		var lost := not seen and i >= maxi(stop, 0)
		if lost and i % 4 > 1:
			continue
		st.set_color(NOT_SEEN if lost else SEEN)
		var a := from.lerp(to, float(i) / n)
		var b := from.lerp(to, float(i + 1) / n)
		for p in [a - side, b - side, b + side, a - side, b + side, a + side]:
			st.add_vertex(game.terrain.point(p.x, p.y, 0.2))
	_line.mesh = st.commit()
