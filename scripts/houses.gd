extends RefCounted
## The buildings of the 3D view, made here face by face: the long low house of the Königgrätz
## country in whitewashed logs under a boarded gable, its successor in brick and plaster, barn,
## granary, yard gate, town house, church and belfry.
##
## The kinds follow the National Heritage Institute's guide to the region's folk building
## ("Honzíkův průvodce po východních Čechách: lidová architektura", NPÚ Josefov 2015, pp. 6-7 and
## 16-17): until the end of the 19th century a smaller single-storey log house, limewashed, its
## gable of patterned boards; living room, hall, then chambers, granary and byre under one roof;
## long and narrow because the plots were; in the Elbe lowland giving way through that century to
## brick, with ornamented gables and an arched gate to the yard. Measures, colours and the share
## of thatch, shingle and tile are judgement, and no mesh is a portrait of a building that stood.
##
## Built in metres, x along the ridge, front to +z, one storey of ground below y = 0 for slopes.

const SHADER := preload("res://assets/house.gdshader")
const M := 0.01                     # world units to a metre
const FOOT := -5.0                  # how far walls go into the ground

# what a face is made of: the numbers assets/house.gdshader knows
const PLAIN := 0
const LIME := 1
const LOGS := 2
const BOARDS := 3
const THATCH := 4
const TILES := 5
const SHINGLE := 6
const STONE := 7
const GLASS := 8

const WHITE := Color(0.83, 0.80, 0.72)
const CREAM := Color(0.80, 0.70, 0.50)
const ROSE := Color(0.76, 0.60, 0.48)
const WOOD := Color(0.30, 0.225, 0.155)
const DARK := Color(0.15, 0.115, 0.085)
const PANE := Color(0.075, 0.085, 0.10)
const STRAW := Color(0.40, 0.345, 0.225)
const GREY := Color(0.35, 0.325, 0.29)
const TILE := Color(0.40, 0.215, 0.15)
const ROCK := Color(0.46, 0.43, 0.38)
const BRICK := Color(0.45, 0.26, 0.19)

static var _material: ShaderMaterial


static func material() -> ShaderMaterial:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = SHADER
	return _material


# ------------------------------------------------------------------- pieces ----

## A flat face, its corners clockwise as seen from outside, laid out in metres for the shader.
static func _face(st: SurfaceTool, pts: Array, colour: Color, kind: int) -> void:
	var a: Vector3 = pts[0]
	var n := Vector3.ZERO
	for i in range(1, pts.size() - 1):
		n += (pts[i + 1] - a).cross(pts[i] - a)
	n = n.normalized()
	var along := Vector3.RIGHT if absf(n.y) > 0.99 else Vector3.UP.cross(n).normalized()
	var up := n.cross(along)
	for i in range(1, pts.size() - 1):
		for p: Vector3 in [a, pts[i], pts[i + 1]]:
			st.set_color(colour)
			st.set_normal(n)
			st.set_uv(Vector2(p.dot(along), p.dot(up)))
			st.set_uv2(Vector2(kind, 0.0))
			st.add_vertex(p * M)


## An upright box from one corner to the other, without its underside.
static func _box(st: SurfaceTool, lo: Vector3, hi: Vector3, colour: Color, kind: int) -> void:
	_face(st, [Vector3(lo.x, lo.y, hi.z), Vector3(lo.x, hi.y, hi.z), Vector3(hi.x, hi.y, hi.z), Vector3(hi.x, lo.y, hi.z)], colour, kind)
	_face(st, [Vector3(hi.x, lo.y, lo.z), Vector3(hi.x, hi.y, lo.z), Vector3(lo.x, hi.y, lo.z), Vector3(lo.x, lo.y, lo.z)], colour, kind)
	_face(st, [Vector3(lo.x, lo.y, lo.z), Vector3(lo.x, hi.y, lo.z), Vector3(lo.x, hi.y, hi.z), Vector3(lo.x, lo.y, hi.z)], colour, kind)
	_face(st, [Vector3(hi.x, lo.y, hi.z), Vector3(hi.x, hi.y, hi.z), Vector3(hi.x, hi.y, lo.z), Vector3(hi.x, lo.y, lo.z)], colour, kind)
	_face(st, [Vector3(lo.x, hi.y, hi.z), Vector3(lo.x, hi.y, lo.z), Vector3(hi.x, hi.y, lo.z), Vector3(hi.x, hi.y, hi.z)], colour, kind)


## Something flat set on a wall. `c` = middle of its foot on the wall's face, `out` = the way the
## wall looks, `proud` = how far it stands out.
static func _panel(st: SurfaceTool, c: Vector3, out: Vector3, wide: float, high: float, proud: float, colour: Color, kind: int, arched := false) -> void:
	var side := Vector3.UP.cross(out) * wide * 0.5
	var p := c + out * proud
	var up := Vector3.UP * high
	if not arched:
		_face(st, [p - side, p - side + up, p + side + up, p + side], colour, kind)
		return
	var pts: Array = [p - side]
	for i in 7:
		var a := PI - PI * i / 6.0
		pts.append(p + side * cos(a) + Vector3.UP * (high - wide * 0.5 + sin(a) * wide * 0.5))
	pts.append(p + side)
	_face(st, pts, colour, kind)


## A window: a painted surround, dark panes, the glazing bars across them.
static func _window(st: SurfaceTool, c: Vector3, out: Vector3, wide: float, high: float, frame: Color, arched := false) -> void:
	_panel(st, c - Vector3.UP * 0.12, out, wide + 0.30, high + 0.27, 0.07, frame, PLAIN, arched)
	_panel(st, c, out, wide, high, 0.13, PANE, GLASS, arched)
	_panel(st, c, out, 0.09, high * (0.98 if not arched else 0.9), 0.18, frame, PLAIN)
	_panel(st, c + Vector3.UP * high * 0.58, out, wide, 0.08, 0.18, frame, PLAIN)


static func _door(st: SurfaceTool, c: Vector3, out: Vector3, wide: float, high: float, frame: Color, colour := WOOD, arched := false) -> void:
	_panel(st, c, out, wide + 0.34, high + 0.17, 0.07, frame, PLAIN, arched)
	_panel(st, c, out, wide, high, 0.13, colour, BOARDS, arched)


## A ridged roof over a body `l` by `w` whose walls end at `h`: overhanging, with thickness, and
## with the top of each gable cut back to a small hip where `hip` (0..1 of the rise) is not 0.
static func _roof(st: SurfaceTool, l: float, w: float, h: float, rise: float, over: float, hip: float, colour: Color, kind: int) -> void:
	var steep := rise / (w * 0.5)
	var x := l * 0.5 + over
	var z := w * 0.5 + over
	var foot := h - over * steep
	var top := h + rise
	var cut := top - hip * (top - foot)
	var cut_z := (top - cut) / steep
	var ridge := x - cut_z * 0.8
	var thick := 0.32 if kind == THATCH else 0.14
	for s in [1.0, -1.0]:
		var side: Array = [Vector3(-x * s, foot, z * s), Vector3(-x * s, cut, cut_z * s), Vector3(-ridge * s, top, 0.0),
			Vector3(ridge * s, top, 0.0), Vector3(x * s, cut, cut_z * s), Vector3(x * s, foot, z * s)]
		if hip <= 0.0:
			side = [side[0], side[2], side[3], side[5]]
		_face(st, side, colour, kind)
		# the edge of the eaves, and of the gable's slope
		var down := Vector3(0.0, -thick, 0.0)
		_face(st, [side[0] + down, side[0], side[-1], side[-1] + down], colour.darkened(0.45), PLAIN)
		for e in [[side[1], side[0]], [side[-1], side[-2]]]:
			_face(st, [e[0] + down, e[0], e[1], e[1] + down], colour.darkened(0.35), PLAIN)
		if hip > 0.0:
			_face(st, [Vector3(x * s, cut, cut_z * s), Vector3(ridge * s, top, 0.0), Vector3(x * s, cut, -cut_z * s)], colour, kind)
		# the soffit, so that the eaves throw a dark line on the wall
		_face(st, [side[-1] + down, Vector3(x * s, h - 0.05, w * 0.5 * s), Vector3(-x * s, h - 0.05, w * 0.5 * s), side[0] + down], colour.darkened(0.6), PLAIN)


## The walls of a ridged body, long sides and gables, the gables in a stuff of their own.
static func _walls(st: SurfaceTool, l: float, w: float, h: float, rise: float, hip: float, wall: Color, kind: int, gable: Color, gable_kind: int) -> void:
	var x := l * 0.5
	var z := w * 0.5
	var t := 1.0 - hip                                  # the gable's top where a hip cuts it
	for s in [1.0, -1.0]:
		_face(st, [Vector3(-x * s, FOOT, z * s), Vector3(-x * s, h, z * s), Vector3(x * s, h, z * s), Vector3(x * s, FOOT, z * s)], wall, kind)
		_face(st, [Vector3(x * s, FOOT, z * s), Vector3(x * s, h, z * s), Vector3(x * s, h, -z * s), Vector3(x * s, FOOT, -z * s)], wall, kind)
		_face(st, [Vector3(x * s, h, z * s), Vector3(x * s, h + rise * t, z * (1.0 - t) * s), Vector3(x * s, h + rise * t, -z * (1.0 - t) * s),
			Vector3(x * s, h, -z * s)], gable, gable_kind)


static func _plinth(st: SurfaceTool, l: float, w: float, high: float, colour: Color) -> void:
	_box(st, Vector3(-l * 0.5 - 0.12, FOOT, -w * 0.5 - 0.12), Vector3(l * 0.5 + 0.12, high, w * 0.5 + 0.12), colour, STONE)


static func _chimney(st: SurfaceTool, x: float, z: float, from: float, to: float) -> void:
	_box(st, Vector3(x - 0.42, from, z - 0.42), Vector3(x + 0.42, to, z + 0.42), WHITE.darkened(0.12), LIME)
	_box(st, Vector3(x - 0.54, to, z - 0.54), Vector3(x + 0.54, to + 0.22, z + 0.54), BRICK, PLAIN)


# ---------------------------------------------------------------- buildings ----

static func _done(st: SurfaceTool) -> ArrayMesh:
	return st.commit()


static func _begin() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


## The log house, limewashed: windows of the living room at the gable end and round the corner,
## the door to the hall, small lights to the chambers, the byre at the back; a stone step along
## the front under the eaves.
static func log_house(l: float, w: float, thatched: bool) -> ArrayMesh:
	var st := _begin()
	var h := 2.7
	var rise := w * 0.46
	var hip := 0.30 if thatched else 0.0
	_walls(st, l, w, h, rise, hip, WHITE, LOGS, WOOD, BOARDS)
	_plinth(st, l, w, 0.35, ROCK)
	_box(st, Vector3(-l * 0.5, FOOT, w * 0.5), Vector3(l * 0.32, 0.28, w * 0.5 + 1.0), ROCK, STONE)
	_roof(st, l, w, h, rise, 0.75, hip, STRAW if thatched else GREY, THATCH if thatched else SHINGLE)
	var frame := Color(0.72, 0.70, 0.62)
	var front := Vector3(0, 0, 1)
	var z := w * 0.5
	for x in [-l * 0.5 + 1.3, -l * 0.5 + 3.1]:
		_window(st, Vector3(x, 1.0, z), front, 0.8, 1.0, frame)
		_window(st, Vector3(x, 1.0, -z), -front, 0.8, 1.0, frame)
	_door(st, Vector3(-l * 0.5 + 5.2, 0.25, z), front, 1.1, 2.0, WOOD.lightened(0.15))
	var x := -l * 0.5 + 7.6
	var n := 0
	while x < l * 0.5 - 1.0:
		if n % 3 == 1 and x < l * 0.5 - 1.8:
			_door(st, Vector3(x, 0.1, z), front, 1.2, 1.9, WOOD.lightened(0.05), DARK.lightened(0.08))
		else:
			_window(st, Vector3(x, 1.35, z), front, 0.5, 0.5, frame.darkened(0.2))
		x += 2.6
		n += 1
	# the gable: three windows below, the boards parted by a ledge and a cross-boarded middle
	var end := Vector3(-1, 0, 0)
	for g in [-w * 0.28, 0.0, w * 0.28]:
		_window(st, Vector3(-l * 0.5, 1.0, g), end, 0.8, 1.0, frame)
	_panel(st, Vector3(-l * 0.5, h - 0.05, 0), end, w * 0.98, 0.22, 0.16, WOOD.darkened(0.3), PLAIN)
	_panel(st, Vector3(-l * 0.5, h + rise * 0.36, 0), end, w * 0.58, 0.16, 0.14, WOOD.darkened(0.3), PLAIN)
	_panel(st, Vector3(-l * 0.5, h + 0.35, 0), end, 0.7, rise * 0.22, 0.10, PANE, PLAIN)
	_chimney(st, -l * 0.5 + 5.2, -0.5, h + rise * 0.5, h + rise + 0.9)
	return _done(st)


## The brick house of the Elbe lowland: plastered, under tiles or still under shingles, its street gable dressed with
## pilasters, a cornice and two small windows.
static func brick_house(l: float, w: float, wall: Color, tiled: bool) -> ArrayMesh:
	var st := _begin()
	var h := 3.2
	var rise := w * 0.44
	var trim := wall.lerp(Color(0.92, 0.90, 0.84), 0.75)
	_walls(st, l, w, h, rise, 0.0, wall, LIME, wall, LIME)
	_plinth(st, l, w, 0.55, ROCK.darkened(0.1))
	_roof(st, l, w, h, rise, 0.45, 0.0, TILE if tiled else GREY, TILES if tiled else SHINGLE)
	var front := Vector3(0, 0, 1)
	var z := w * 0.5
	var bays := maxi(3, int(l / 3.0))
	for b in bays:
		var x := lerpf(-l * 0.5, l * 0.5, (b + 0.5) / bays)
		if b == 1 or (b > 3 and b == bays - 2):
			_door(st, Vector3(x, 0.2, z), front, 1.2, 2.3, trim)
		elif b < bays * 0.6:
			_window(st, Vector3(x, 1.15, z), front, 0.95, 1.35, trim)
		else:
			_window(st, Vector3(x, 1.7, z), front, 0.7, 0.6, trim, true)            # the byre
		if b % 2 == 0:
			_window(st, Vector3(x, 1.25, -z), -front, 0.8, 1.1, trim)
	var end := Vector3(-1, 0, 0)
	for g in [-w * 0.29, 0.0, w * 0.29]:
		_window(st, Vector3(-l * 0.5, 1.15, g), end, 0.95, 1.4, trim)
	for g in [-w * 0.47, w * 0.47]:
		_panel(st, Vector3(-l * 0.5, 0.5, g), end, w * 0.055, h - 0.6, 0.10, trim, LIME)
	_panel(st, Vector3(-l * 0.5, h - 0.15, 0), end, w * 1.02, 0.34, 0.20, trim, PLAIN)
	for g in [-w * 0.105, w * 0.105]:
		_window(st, Vector3(-l * 0.5, h + 0.75, g), end, 0.6, 1.05, trim, true)
	for g in [-w * 0.21, 0.0, w * 0.21]:
		_panel(st, Vector3(-l * 0.5, h + 0.35, g), end, 0.28, rise * 0.42, 0.10, trim, LIME)
	_window(st, Vector3(l * 0.5, h + 0.6, 0), -end, 0.7, 0.8, trim)
	_chimney(st, -l * 0.22, -0.4, h + rise * 0.6, h + rise + 0.8)
	if l > 20.0:
		_chimney(st, l * 0.18, -0.4, h + rise * 0.6, h + rise + 0.7)
	return _done(st)


## The barn: boards on a stone foot, a cart door through the middle, no chimney.
static func barn(l: float, w: float) -> ArrayMesh:
	var st := _begin()
	var h := 3.3
	var rise := w * 0.50
	_walls(st, l, w, h, rise, 0.42, WOOD.lightened(0.07), BOARDS, WOOD, BOARDS)
	_plinth(st, l, w, 0.5, ROCK)
	_roof(st, l, w, h, rise, 0.8, 0.42, STRAW.darkened(0.08), THATCH)
	for s in [1.0, -1.0]:
		var out := Vector3(0, 0, s)
		_panel(st, Vector3(0, 0.05, w * 0.5 * s), out, 3.7, 3.05, 0.14, DARK, PLAIN)
		for d in [-0.9, 0.9]:
			_panel(st, Vector3(d, 0.12, w * 0.5 * s), out, 1.68, 2.8, 0.20, WOOD.lightened(0.16), BOARDS)
		for x in [-l * 0.5 + 0.15, -1.95, 1.95, l * 0.5 - 0.15]:
			_panel(st, Vector3(x, 0.4, w * 0.5 * s), out, 0.24, h - 0.5, 0.16, DARK, PLAIN)
	return _done(st)


## The granary: a small upright building of two floors with slits for windows under a roof in
## two steps.
static func granary() -> ArrayMesh:
	var st := _begin()
	var h := 5.0
	var a := 3.6                                        # half its side
	_box(st, Vector3(-a, FOOT, -a), Vector3(a, h, a), WHITE.darkened(0.04), LIME)
	_plinth(st, a * 2.0, a * 2.0, 0.6, ROCK)
	for step in [[h, a + 0.6, a * 0.52, 1.9], [h + 2.3, a * 0.62, 0.0, 1.9]]:
		var y: float = step[0]
		var lo: float = step[1]
		var hi: float = step[2]
		for i in 4:
			var b := Basis(Vector3.UP, PI * 0.5 * i)
			_face(st, [b * Vector3(-lo, y - 0.1, lo), b * Vector3(-hi, y + step[3], hi), b * Vector3(hi, y + step[3], hi), b * Vector3(lo, y - 0.1, lo)], GREY, SHINGLE)
	_box(st, Vector3(-a * 0.52, h + 1.7, -a * 0.52), Vector3(a * 0.52, h + 2.4, a * 0.52), WOOD, BOARDS)
	for i in 4:
		var out := Basis(Vector3.UP, PI * 0.5 * i) * Vector3(0, 0, 1)
		var side := Vector3.UP.cross(out)
		for d in [-1.6, 1.6]:
			_window(st, out * a + side * d + Vector3.UP * 3.5, out, 0.45, 0.55, WHITE)
	_door(st, Vector3(0, 0.3, a), Vector3(0, 0, 1), 1.2, 2.0, ROCK.lightened(0.3), WOOD, true)
	return _done(st)


## The gate to a farmyard: a wall 9 m long with an arched cart gate and a wicket, tiled on top.
static func gate(wall: Color) -> ArrayMesh:
	var st := _begin()
	var trim := wall.lerp(Color(0.92, 0.90, 0.84), 0.75)
	_box(st, Vector3(-4.5, FOOT, -0.25), Vector3(-1.4, 2.6, 0.25), wall, LIME)
	_box(st, Vector3(-1.4, FOOT, -0.4), Vector3(3.4, 4.3, 0.4), wall, LIME)
	_box(st, Vector3(3.4, FOOT, -0.25), Vector3(4.5, 2.2, 0.25), wall, LIME)
	for cap in [[-4.6, -1.4, 2.6, 0.45], [-1.6, 3.6, 4.3, 0.6], [3.4, 4.6, 2.2, 0.45]]:
		for s in [1.0, -1.0]:
			_face(st, [Vector3((cap[0] if s > 0.0 else cap[1]), cap[2] - 0.05, cap[3] * s), Vector3((cap[0] if s > 0.0 else cap[1]), cap[2] + 0.4, 0),
				Vector3((cap[1] if s > 0.0 else cap[0]), cap[2] + 0.4, 0), Vector3((cap[1] if s > 0.0 else cap[0]), cap[2] - 0.05, cap[3] * s)], TILE, TILES)
	for s in [1.0, -1.0]:
		var out := Vector3(0, 0, s)
		_door(st, Vector3(1.0, 0.0, 0.4 * s), out, 3.1, 3.5, trim, WOOD.lightened(0.05), true)
		_door(st, Vector3(-3.0, 0.0, 0.25 * s), out, 1.1, 2.1, trim, WOOD, true)
	return _done(st)


## A town house of two floors, eaves to the street.
static func town_house(l: float, w: float, wall: Color) -> ArrayMesh:
	var st := _begin()
	var h := 6.6
	var rise := w * 0.42
	var trim := wall.lerp(Color(0.92, 0.90, 0.84), 0.75)
	_walls(st, l, w, h, rise, 0.0, wall, LIME, wall, LIME)
	_plinth(st, l, w, 0.6, ROCK)
	_roof(st, l, w, h, rise, 0.4, 0.0, TILE.darkened(0.05), TILES)
	var bays := maxi(3, int(l / 2.7))
	for s in [1.0, -1.0]:
		var out := Vector3(0, 0, s)
		for b in bays:
			var x := lerpf(-l * 0.5, l * 0.5, (b + 0.5) / bays)
			if b == bays / 2 and s > 0.0:
				_door(st, Vector3(x, 0.1, w * 0.5), out, 1.7, 2.7, trim, WOOD, true)
			else:
				_window(st, Vector3(x, 1.2, w * 0.5 * s), out, 0.95, 1.4, trim)
			_window(st, Vector3(x, 4.2, w * 0.5 * s), out, 0.95, 1.5, trim)
		_panel(st, Vector3(0, 3.45, w * 0.5 * s), out, l, 0.22, 0.12, trim, PLAIN)
		_panel(st, Vector3(0, h - 0.3, w * 0.5 * s), out, l, 0.3, 0.16, trim, PLAIN)
		for g in [-w * 0.2, w * 0.2]:
			_window(st, Vector3(l * 0.5 * s, 4.2, g), Vector3(s, 0, 0), 0.9, 1.4, trim)
	for x in [-l * 0.28, l * 0.28]:
		_chimney(st, x, -0.5, h + rise * 0.6, h + rise + 0.9)
	return _done(st)


## The village church: nave, lower choir with a rounded end, and a tower at the west end under a
## bulbous cap, the common look of country churches rebuilt in the 18th century.
static func church() -> ArrayMesh:
	var st := _begin()
	var stone := Color(0.82, 0.77, 0.63)
	var trim := Color(0.88, 0.86, 0.79)
	var l := 17.0
	var w := 10.0
	var h := 7.5
	var rise := 5.2
	_walls(st, l, w, h, rise, 0.0, stone, LIME, stone, LIME)
	_plinth(st, l, w, 0.7, ROCK)
	_roof(st, l, w, h, rise, 0.45, 0.0, TILE, TILES)
	for s in [1.0, -1.0]:
		var out := Vector3(0, 0, s)
		for x in [-5.0, 0.0, 5.0]:
			_window(st, Vector3(x, 2.6, w * 0.5 * s), out, 1.3, 3.6, trim, true)
		for x in [-8.2, -2.5, 2.5, 8.2]:
			_panel(st, Vector3(x, 0.6, w * 0.5 * s), out, 0.6, h - 0.8, 0.22, trim, LIME)
		_panel(st, Vector3(0, h - 0.35, w * 0.5 * s), out, l, 0.4, 0.28, trim, PLAIN)
	# the choir, five sides of an eight-sided end
	var r := 3.9
	var east := l * 0.5
	var ring: Array = [Vector3(east - 0.5, 0, -r), Vector3(east + 3.4, 0, -r), Vector3(east + 6.4, 0, -r * 0.45),
		Vector3(east + 6.4, 0, r * 0.45), Vector3(east + 3.4, 0, r), Vector3(east - 0.5, 0, r)]
	var peak := Vector3(east + 2.6, 9.4, 0)
	for i in ring.size() - 1:
		var a: Vector3 = ring[i + 1]
		var b: Vector3 = ring[i]
		_face(st, [a + Vector3.UP * FOOT, a + Vector3.UP * 6.2, b + Vector3.UP * 6.2, b + Vector3.UP * FOOT], stone, LIME)
		var grow := func(p: Vector3) -> Vector3: return Vector3(p.x + (0.4 if p.x > east else 0.0), 6.1, p.z * 1.1)
		var tip := peak if i > 0 and i < 4 else Vector3(east - 0.5, 9.4, 0)
		if i == 0 or i == 4:
			_face(st, [grow.call(a), peak if i == 0 else tip, tip if i == 0 else peak, grow.call(b)], TILE, TILES)
		else:
			_face(st, [grow.call(a), peak, grow.call(b)], TILE, TILES)
		if i != 0 and i != 4:
			var out := (a - b).cross(Vector3.UP).normalized() * -1.0
			_window(st, (a + b) * 0.5 + Vector3.UP * 2.2, out if out.x > 0.0 else -out, 1.0, 2.8, trim, true)
	# the tower
	var c := -l * 0.5 - 2.4
	var t := 2.9
	var y := 16.5
	_box(st, Vector3(c - t, FOOT, -t), Vector3(c + t, y, t), stone, LIME)
	_box(st, Vector3(c - t - 0.15, FOOT, -t - 0.15), Vector3(c + t + 0.15, 0.8, t + 0.15), ROCK, STONE)
	for band in [8.2, y - 0.5]:
		_box(st, Vector3(c - t - 0.25, band, -t - 0.25), Vector3(c + t + 0.25, band + 0.4, t + 0.25), trim, PLAIN)
	for i in 4:
		var out := Basis(Vector3.UP, PI * 0.5 * i) * Vector3(0, 0, 1)
		_window(st, Vector3(c, 11.2, 0) + out * t, out, 1.5, 3.2, trim, true)
		_panel(st, Vector3(c, 9.0, 0) + out * t, out, 1.5, 1.5, 0.12, trim, PLAIN)          # the clock
	_door(st, Vector3(c - t, 0.3, 0), Vector3(-1, 0, 0), 1.8, 3.2, trim, WOOD, true)
	# the cap: rings of eight, [radius, height]
	var copper := Color(0.24, 0.29, 0.25)
	var rings := [[t * 1.42, 0.0], [t * 1.18, 0.9], [t * 1.22, 1.9], [t * 0.95, 3.1], [t * 0.42, 4.0], [t * 0.36, 5.0], [t * 0.50, 5.5], [t * 0.30, 6.4], [0.06, 8.6]]
	for j in rings.size() - 1:
		for i in 8:
			var a0 := TAU * (i + 0.5) / 8.0
			var a1 := TAU * (i + 1.5) / 8.0
			var d0 := Vector3(cos(a0), 0, sin(a0))
			var d1 := Vector3(cos(a1), 0, sin(a1))
			var lo := Vector3(c, y + rings[j][1], 0)
			var hi := Vector3(c, y + rings[j + 1][1], 0)
			_face(st, [lo + d1 * rings[j][0], hi + d1 * rings[j + 1][0], hi + d0 * rings[j + 1][0], lo + d0 * rings[j][0]], copper, PLAIN)
	return _done(st)


## A village belfry: a squat boarded turret on a stone foot under a pointed shingle cap.
static func belfry() -> ArrayMesh:
	var st := _begin()
	var a := 1.7
	_box(st, Vector3(-a, FOOT, -a), Vector3(a, 2.6, a), WHITE, LIME)
	_box(st, Vector3(-a - 0.2, 2.6, -a - 0.2), Vector3(a + 0.2, 6.2, a + 0.2), WOOD, BOARDS)
	for i in 4:
		var b := Basis(Vector3.UP, PI * 0.5 * i)
		_face(st, [b * Vector3(-a - 0.6, 6.0, a + 0.6), b * Vector3(0, 10.2, 0), b * Vector3(a + 0.6, 6.0, a + 0.6)], GREY, SHINGLE)
		_panel(st, b * Vector3(0, 4.3, a + 0.2), b * Vector3(0, 0, 1), 1.1, 1.3, 0.08, PANE, PLAIN, true)
	_door(st, Vector3(0, 0.1, a), Vector3(0, 0, 1), 1.0, 1.9, ROCK, WOOD, true)
	return _done(st)


## Any house from far off: walls and a roof, one metre long and wide, to be drawn out to size.
static func plain(wall: Color, roof: Color, h: float, rise: float) -> ArrayMesh:
	var st := _begin()
	_walls(st, 1.0, 1.0, h, rise, 0.0, wall.darkened(0.08), PLAIN, wall.darkened(0.12), PLAIN)
	for s in [1.0, -1.0]:
		_face(st, [Vector3(-0.53 * s, h - 0.3, 0.55 * s), Vector3(-0.53 * s, h + rise, 0), Vector3(0.53 * s, h + rise, 0), Vector3(0.53 * s, h - 0.3, 0.55 * s)], roof, PLAIN)
	return _done(st)


## Felled trunks lying together, one unit long: "piles of felled wood" (Holas 2023, on the Swiepwald).
static func logs() -> ArrayMesh:
	var st := _begin()
	for q in [[-22.0, 0.0], [0.0, 0.0], [22.0, 0.0], [-11.0, 16.0], [11.0, 16.0]]:
		for i in 6:
			var a0 := TAU * i / 6.0
			var a1 := TAU * (i + 1) / 6.0
			var c := Vector3(0, q[1] + 8.0, q[0])
			var p0 := c + Vector3(0, sin(a0), cos(a0)) * 9.0
			var p1 := c + Vector3(0, sin(a1), cos(a1)) * 9.0
			var far := Vector3(50, 0, 0)
			_face(st, [p0 - far, p1 - far, p1 + far, p0 + far], Color(0.40, 0.31, 0.21), PLAIN)
			_face(st, [c + far, p0 + far, p1 + far], Color(0.62, 0.50, 0.34), PLAIN)
			_face(st, [c - far, p1 - far, p0 - far], Color(0.62, 0.50, 0.34), PLAIN)
	return _done(st)
