extends Node3D
## What stands on the ground in the 3D view: trees in the woods, houses and churches in the
## villages, the ramparts of the fortress, battery emplacements, roads and water.
##
## Display only: no rule reads anything here. Woods, villages, works, roads and streams stand
## where the scenario puts them. The single houses, churches, orchards and stream-side trees
## are generic stand-ins scattered by a seeded generator, not the buildings of 1866.

const Terrain := preload("res://scripts/terrain.gd")
const Trees := preload("res://scripts/trees.gd")

const SWIEPWALD := "res://data/swiepwald_1866.json"
const RIM := 0.02               # km either side of a wood's edge that carries underwood
const TREE_SPACING := 0.16      # one tree every 16 m in a wood (thinner than life, enough to close the canopy)
const TREE_HEIGHT := 0.18
const TREE_CHUNK := 6.0         # trees are drawn in squares of this side, each as fine as its distance asks
const FINE_TREES := 10.0        # nearer the eye than this: every leaf card
const LEAFY_TREES := 42.0       # nearer than this: fewer and larger cards; beyond it plain solid trees
const TREE_WIDTH := 0.13
const HOUSES_PER_SIZE := 8      # a village has size 5, a town 9, the fortress town 14
const SIZE := {"village": 5, "town": 9, "fortress": 14}
const ROAD_WIDTH := {"chaussee": 0.10, "road": 0.06}
const ROAD_COLOUR := {"chaussee": Color(0.80, 0.74, 0.60), "road": Color(0.66, 0.58, 0.44)}
const WATER := Color(0.22, 0.36, 0.46)
const EARTH := Color(0.42, 0.34, 0.24)
const TURF := Color(0.36, 0.44, 0.24)

var terrain: Terrain
var scenario := {}
var rng := RandomNumberGenerator.new()
var _sets: Array = []           # MultiMeshes with the ground position of every instance
var _built: Array = []          # nodes whose meshes follow the ground and are rebuilt with it
var _solid: StandardMaterial3D
var _water: StandardMaterial3D
var _leafy: ShaderMaterial
var _broad: Array = []          # three different trees, each as [fine, leafy, solid] meshes
var _firs: Array = []
var _bushes: Array = []
var _bare: Array = []           # [ground position, radius] of the houses, where nothing grows
var _plots: Array = []           # the Swiepwald's plots as Holas maps them: [{"kind", "outline"}], km


func setup(p_terrain: Terrain, p_scenario: Dictionary, leaves: Texture2D) -> void:
	terrain = p_terrain
	scenario = p_scenario
	rng.seed = int(scenario.get("seed", 1866))
	_solid = StandardMaterial3D.new()
	_solid.vertex_color_use_as_albedo = true
	_solid.roughness = 1.0
	_solid.metallic_specular = 0.1
	_water = StandardMaterial3D.new()
	_water.albedo_color = WATER
	_water.roughness = 0.12
	_water.metallic = 0.35
	_leafy = Trees.material(leaves)
	for kind in 3:
		_broad.append([Trees.broad(10 + kind, true), Trees.broad(10 + kind, false), _tree_mesh(false)])
		_firs.append([Trees.fir(20 + kind, true), Trees.fir(20 + kind, false), _tree_mesh(true)])
	_plant_trees()
	_build_villages()
	rebuild()


## Called at the start and whenever the relief exaggeration changes.
func rebuild() -> void:
	var up := terrain.object_scale()
	for s in _sets:
		var mm: MultiMesh = s["mm"]
		if s.has("same_as"):
			var done: PackedFloat32Array = _sets[s["same_as"]]["mm"].buffer
			if not done.is_empty():                 # it is empty when the game runs without a screen
				mm.buffer = done
			continue
		var at: PackedVector2Array = s["at"]
		var yaw: PackedFloat32Array = s["yaw"]
		var wide: PackedFloat32Array = s["wide"]
		var high: PackedFloat32Array = s["high"]
		for i in at.size():
			var b := Basis(Vector3.UP, yaw[i]).scaled(Vector3(wide[i], high[i] * up, wide[i]))
			mm.set_instance_transform(i, Transform3D(b, terrain.point(at[i].x, at[i].y)))
	for n in _built:
		n.queue_free()
	_built.clear()
	_build_ribbons()
	_build_banks(up)


func _km(at: Array) -> Vector2:
	return Vector2(float(at[0]) * 10.0, terrain.size.y - float(at[1]) * 10.0)


# ------------------------------------------------------------------ meshes ----

func _commit(st: SurfaceTool) -> ArrayMesh:
	st.generate_normals()
	return st.commit()


func _face(st: SurfaceTool, pts: Array, colour: Color) -> void:
	st.set_color(colour)
	st.set_smooth_group(-1)                         # flat faces
	for i in range(1, pts.size() - 1):
		st.add_vertex(pts[0])
		st.add_vertex(pts[i])
		st.add_vertex(pts[i + 1])


## A box on the ground with a ridged roof. x = length, z = width.
func _house(st: SurfaceTool, c: Vector3, lx: float, lz: float, wall: float, ridge: float, walls: Color, roof: Color) -> void:
	var x0 := c.x - lx * 0.5
	var x1 := c.x + lx * 0.5
	var z0 := c.z - lz * 0.5
	var z1 := c.z + lz * 0.5
	var y0 := c.y - 0.05                            # the foot goes into the ground, for slopes
	var y1 := c.y + wall
	var y2 := y1 + ridge
	_face(st, [Vector3(x0, y0, z1), Vector3(x0, y1, z1), Vector3(x1, y1, z1), Vector3(x1, y0, z1)], walls)
	_face(st, [Vector3(x1, y0, z0), Vector3(x1, y1, z0), Vector3(x0, y1, z0), Vector3(x0, y0, z0)], walls)
	_face(st, [Vector3(x0, y0, z0), Vector3(x0, y1, z0), Vector3(x0, y2, c.z), Vector3(x0, y1, z1), Vector3(x0, y0, z1)], walls)
	_face(st, [Vector3(x1, y0, z1), Vector3(x1, y1, z1), Vector3(x1, y2, c.z), Vector3(x1, y1, z0), Vector3(x1, y0, z0)], walls)
	_face(st, [Vector3(x0, y1, z1), Vector3(x0, y2, c.z), Vector3(x1, y2, c.z), Vector3(x1, y1, z1)], roof)
	_face(st, [Vector3(x1, y1, z0), Vector3(x1, y2, c.z), Vector3(x0, y2, c.z), Vector3(x0, y1, z0)], roof.darkened(0.12))
	# What makes a box a house: a darker plinth, windows and a door on the long sides, eaves
	# that overhang, a chimney. Painted on as small faces just proud of the wall.
	var out := 0.0012
	var glass := Color(0.20, 0.22, 0.26)
	var wood := Color(0.36, 0.26, 0.17)
	var bays := maxi(2, int(lx / 0.035))
	for sgn in [1.0, -1.0]:
		var z: float = (z1 + out) if sgn > 0.0 else (z0 - out)
		var foot: Array = [Vector3(x0, y0, z), Vector3(x0, c.y + wall * 0.14, z), Vector3(x1, c.y + wall * 0.14, z), Vector3(x1, y0, z)]
		if sgn < 0.0:
			foot.reverse()
		_face(st, foot, walls.darkened(0.25))
		for b in bays:
			var mx := lerpf(x0, x1, (b + 0.5) / bays)
			var is_door: bool = sgn > 0.0 and b == bays / 2
			var hw := lx / bays * (0.20 if not is_door else 0.24)
			var lo := c.y + (wall * 0.40 if not is_door else 0.0)
			var hi := c.y + wall * 0.80
			var q: Array = [Vector3(mx - hw, lo, z), Vector3(mx - hw, hi, z), Vector3(mx + hw, hi, z), Vector3(mx + hw, lo, z)]
			if sgn < 0.0:
				q.reverse()
			_face(st, q, wood if is_door else glass)
	var over := lz * 0.09
	_face(st, [Vector3(x0, y1 - 0.004, z1 + over), Vector3(x0, y1, z1), Vector3(x1, y1, z1), Vector3(x1, y1 - 0.004, z1 + over)], roof)
	_face(st, [Vector3(x1, y1 - 0.004, z0 - over), Vector3(x1, y1, z0), Vector3(x0, y1, z0), Vector3(x0, y1 - 0.004, z0 - over)], roof.darkened(0.12))
	var cx := lerpf(x0, x1, 0.3)
	var ch := 0.006
	var ct := y2 + 0.012
	var cb := y1 + ridge * 0.6
	var brick := Color(0.50, 0.34, 0.28)
	_face(st, [Vector3(cx - ch, cb, c.z + ch), Vector3(cx - ch, ct, c.z + ch), Vector3(cx + ch, ct, c.z + ch), Vector3(cx + ch, cb, c.z + ch)], brick)
	_face(st, [Vector3(cx + ch, cb, c.z - ch), Vector3(cx + ch, ct, c.z - ch), Vector3(cx - ch, ct, c.z - ch), Vector3(cx - ch, cb, c.z - ch)], brick.darkened(0.2))
	_face(st, [Vector3(cx - ch, cb, c.z - ch), Vector3(cx - ch, ct, c.z - ch), Vector3(cx - ch, ct, c.z + ch), Vector3(cx - ch, cb, c.z + ch)], brick.darkened(0.1))
	_face(st, [Vector3(cx + ch, cb, c.z + ch), Vector3(cx + ch, ct, c.z + ch), Vector3(cx + ch, ct, c.z - ch), Vector3(cx + ch, cb, c.z - ch)], brick.darkened(0.1))
	_face(st, [Vector3(cx - ch, ct, c.z + ch), Vector3(cx - ch, ct, c.z - ch), Vector3(cx + ch, ct, c.z - ch), Vector3(cx + ch, ct, c.z + ch)], brick.darkened(0.3))


func _house_mesh(roof: Color) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_house(st, Vector3.ZERO, 0.14, 0.08, 0.035, 0.03, Color(0.86, 0.82, 0.72), roof)
	return _commit(st)


func _church_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var stone := Color(0.84, 0.82, 0.76)
	var tiles := Color(0.50, 0.24, 0.18)
	_house(st, Vector3(0.05, 0.0, 0.0), 0.22, 0.10, 0.07, 0.045, stone, tiles)
	# the tower at the west end, with a pointed cap
	var h := 0.19
	var r := 0.035
	var c := Vector3(-0.08, 0.0, 0.0)
	var corners := [Vector3(-r, 0, r), Vector3(r, 0, r), Vector3(r, 0, -r), Vector3(-r, 0, -r)]
	for i in 4:
		var a: Vector3 = c + corners[i]
		var b: Vector3 = c + corners[(i + 1) % 4]
		_face(st, [a + Vector3(0, -0.05, 0), a + Vector3(0, h, 0), b + Vector3(0, h, 0), b + Vector3(0, -0.05, 0)], stone)
		_face(st, [a + Vector3(0, h, 0), c + Vector3(0, h + 0.09, 0), b + Vector3(0, h, 0)], Color(0.30, 0.34, 0.32))
	return _commit(st)


## A few felled trunks lying together: "piles of felled wood" (Holas 2023, on the Swiepwald).
func _logs_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for l in [[-0.22, 0.0], [0.0, 0.0], [0.22, 0.0], [-0.11, 0.16], [0.11, 0.16]]:
		_house(st, Vector3(0.0, l[1], l[0]), 1.0, 0.18, 0.08, 0.08, Color(0.40, 0.31, 0.21), Color(0.48, 0.38, 0.26))
	return _commit(st)


## What the study maps at this place of the wood: a kind of plot, or "" where it says nothing.
func _plot_at(p: Vector2) -> String:
	for plot in _plots:
		if Geometry2D.is_point_in_polygon(p, plot["outline"]):
			return plot["kind"]
	return ""


## A tree as seen from far off: a rounded crown (broad-leaved) or tiers of cones (fir), without a
## leaf. One unit high and wide. The trees near the eye are in scripts/trees.gd.
func _tree_mesh(fir: bool) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var leaf := Color(0.19, 0.25, 0.10) if not fir else Color(0.10, 0.155, 0.09)
	# [centre, radius, height] of each mass of foliage: a fir is tiers of cones, a broad-leaved
	# tree two rounded masses
	var masses: Array = []
	if fir:
		masses = [[Vector3(0, 0.16, 0), 0.36, 0.40], [Vector3(0, 0.40, 0), 0.27, 0.36], [Vector3(0, 0.64, 0), 0.17, 0.36]]
	else:
		masses = [[Vector3(0, 0.24, 0), 0.42, 0.62], [Vector3(0.05, 0.50, -0.03), 0.30, 0.50]]
	var sides := 5
	st.set_smooth_group(0)
	for m in masses:
		var at: Vector3 = m[0]
		var r: float = m[1]
		var h: float = m[2]
		var rings: Array = [[0.0, 0.55, 0.50], [0.35, 1.0, 0.70], [0.75, 0.72, 0.95], [1.0, 0.0, 1.08]]
		if fir:
			rings = [[0.0, 1.0, 0.60], [1.0, 0.0, 1.0]]
		for j in rings.size() - 1:
			for i in sides:
				var a0 := TAU * i / sides
				var a1 := TAU * (i + 1) / sides
				var lo: Array = rings[j]
				var hi: Array = rings[j + 1]
				var q := [
					at + Vector3(cos(a0) * lo[1] * r, lo[0] * h, sin(a0) * lo[1] * r), at + Vector3(cos(a0) * hi[1] * r, hi[0] * h, sin(a0) * hi[1] * r),
					at + Vector3(cos(a1) * hi[1] * r, hi[0] * h, sin(a1) * hi[1] * r), at + Vector3(cos(a1) * lo[1] * r, lo[0] * h, sin(a1) * lo[1] * r)]
				var shades := [lo[2], hi[2], hi[2], lo[2]]
				for n in [0, 1, 2, 0, 2, 3]:
					st.set_color(leaf * (float(shades[n]) * lerpf(0.82, 1.0, clampf(at.y + float(q[n].y - at.y), 0.0, 1.0))))
					st.add_vertex(q[n])
	return _commit(st)


## A low rounded bush, one unit wide and high: the underwood at a wood's edge and the hedges
## between gardens. A stand-in, like the trees.
func _bush_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var leaf := Color(0.18, 0.24, 0.10)
	var rings := [[-0.1, 0.42, 0.55], [0.35, 0.5, 0.75], [0.8, 0.3, 0.95], [1.0, 0.0, 1.05]]
	var sides := 5
	st.set_smooth_group(0)
	for j in rings.size() - 1:
		for i in sides:
			var a0 := TAU * i / sides
			var a1 := TAU * (i + 1) / sides
			var lo: Array = rings[j]
			var hi: Array = rings[j + 1]
			var q := [
				Vector3(cos(a0) * lo[1], lo[0], sin(a0) * lo[1]), Vector3(cos(a0) * hi[1], hi[0], sin(a0) * hi[1]),
				Vector3(cos(a1) * hi[1], hi[0], sin(a1) * hi[1]), Vector3(cos(a1) * lo[1], lo[0], sin(a1) * lo[1])]
			var shades := [lo[2], hi[2], hi[2], lo[2]]
			for n in [0, 1, 2, 0, 2, 3]:
				st.set_color(leaf * float(shades[n]))
				st.add_vertex(q[n])
	return _commit(st)


## A length of garden hedge or paling: one unit long (x), thin, one unit high.
func _hedge_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c := Color(0.33, 0.40, 0.23)
	var t := 0.07
	var a := Vector3(-0.5, -0.3, -t)
	var b := Vector3(0.5, 1.0, t)
	_face(st, [Vector3(a.x, a.y, b.z), Vector3(a.x, b.y, b.z), Vector3(b.x, b.y, b.z), Vector3(b.x, a.y, b.z)], c)
	_face(st, [Vector3(b.x, a.y, a.z), Vector3(b.x, b.y, a.z), Vector3(a.x, b.y, a.z), Vector3(a.x, a.y, a.z)], c.darkened(0.15))
	_face(st, [Vector3(a.x, b.y, b.z), Vector3(a.x, b.y, a.z), Vector3(b.x, b.y, a.z), Vector3(b.x, b.y, b.z)], c.lightened(0.12))
	_face(st, [Vector3(a.x, a.y, a.z), Vector3(a.x, b.y, a.z), Vector3(a.x, b.y, b.z), Vector3(a.x, a.y, b.z)], c)
	_face(st, [Vector3(b.x, a.y, b.z), Vector3(b.x, b.y, b.z), Vector3(b.x, b.y, a.z), Vector3(b.x, a.y, a.z)], c)
	return _commit(st)


func _add_set(mesh: Mesh, places: Array, shadows: bool = true) -> void:
	if places.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = places.size()
	var s := {"mm": mm, "at": PackedVector2Array(), "yaw": PackedFloat32Array(),
		"wide": PackedFloat32Array(), "high": PackedFloat32Array()}
	for i in places.size():
		var p: Dictionary = places[i]
		s["at"].append(p["at"])
		s["yaw"].append(p.get("yaw", 0.0))
		s["wide"].append(p.get("wide", 1.0))
		s["high"].append(p.get("high", 1.0))
		mm.set_instance_color(i, p.get("tint", Color.WHITE))
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = _solid
	if not shadows:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	_sets.append(s)


## Trees in squares, each square three times over: every leaf card close to, fewer cards at
## middle distance, plain solid trees far off. The camera's distance picks the one drawn.
func _add_trees(kinds: Array, places: Array, shadows: bool = true) -> void:
	var squares := {}
	for i in places.size():
		var at: Vector2 = places[i]["at"]
		var key := Vector3i(int(at.x / TREE_CHUNK), int(at.y / TREE_CHUNK), i % kinds.size())
		if not squares.has(key):
			squares[key] = []
		squares[key].append(places[i])
	for key: Vector3i in squares:
		var first := _sets.size()
		for level in 3:
			_add_set(kinds[key.z][level], squares[key], shadows)
			var node: MultiMeshInstance3D = get_child(-1)
			node.material_override = _leafy if level < 2 else _solid
			node.visibility_range_begin = [0.0, FINE_TREES, LEAFY_TREES][level]
			node.visibility_range_end = [FINE_TREES, LEAFY_TREES, 0.0][level]
			if level > 0:
				_sets[-1]["same_as"] = first


## Where nothing grows, as a picture of the map (white = bare): the roads and the houses.
func bare_ground(px: float) -> Texture2D:
	var w := int(terrain.size.x / px)
	var h := int(terrain.size.y / px)
	var bytes := PackedByteArray()
	bytes.resize(w * h)
	for road in scenario["roads"]:
		var wide: float = ROAD_WIDTH.get(road["kind"], 0.06) * 0.5 + 0.01
		var line: Array = road["line"]
		for i in line.size() - 1:
			var a := _km(line[i])
			var b := _km(line[i + 1])
			var n := int(a.distance_to(b) / (px * 0.8)) + 1
			for j in n + 1:
				_clear(bytes, w, h, a.lerp(b, float(j) / n) / px, wide / px)
	for b in _bare:
		_clear(bytes, w, h, b[0] / px, b[1] / px)
	return ImageTexture.create_from_image(Image.create_from_data(w, h, false, Image.FORMAT_R8, bytes))


func _clear(bytes: PackedByteArray, w: int, h: int, at: Vector2, r: float) -> void:
	for y in range(maxi(0, int(at.y - r)), mini(h - 1, int(at.y + r)) + 1):
		for x in range(maxi(0, int(at.x - r)), mini(w - 1, int(at.x + r)) + 1):
			if Vector2(x + 0.5, y + 0.5).distance_to(at) <= r + 0.3:
				bytes[y * w + x] = 255


# ------------------------------------------------------------------- trees ----

func _tree(at: Vector2, size: float = 1.0) -> Dictionary:
	var g := rng.randf_range(0.82, 1.12)
	return {"at": at, "yaw": rng.randf() * TAU, "wide": TREE_WIDTH * size * rng.randf_range(0.8, 1.25),
		"high": TREE_HEIGHT * size * rng.randf_range(0.75, 1.2), "tint": Color(g * rng.randf_range(0.9, 1.08), g, g * 0.95)}


## How far inside a wood a point lies, in km: below nothing outside it.
func _depth_in(p: Vector2, rings: Array) -> float:
	var edge := INF
	var inside := false
	for ring: PackedVector2Array in rings:
		inside = inside or Geometry2D.is_point_in_polygon(p, ring)
		for i in ring.size():
			edge = minf(edge, p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p, ring[i], ring[(i + 1) % ring.size()])))
	return sqrt(edge) if inside else -sqrt(edge)


func _plant_trees() -> void:
	_bushes = [[Trees.broad(31, false), Trees.broad(31, false), _bush_mesh()]]
	var study: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SWIEPWALD))
	for plot in study["plots"]:
		var line := PackedVector2Array()
		for c in plot["outline"]:
			line.append(Vector2(c[0], c[1]))
		_plots.append({"kind": plot["kind"], "outline": line})
	var logs: Array = []
	for wood in scenario["woods"]:
		var rings: Array = []                                                   # km
		var bounds := Rect2(float(wood["at"][0]), float(wood["at"][1]), 0.0, 0.0)
		for ring in wood["outlines"]:
			var line := PackedVector2Array()
			for c in ring:
				line.append(Vector2(c[0], c[1]))
				bounds = bounds.expand(line[-1])
			rings.append(line)
		bounds = bounds.grow(RIM)
		var leafy: Array = []
		var dark: Array = []
		var under: Array = []
		var step := TREE_SPACING / 10.0                                         # km
		var y := bounds.position.y
		while y < bounds.end.y:
			var x := bounds.position.x
			while x < bounds.end.x:
				var p := Vector2(x + rng.randf_range(-0.4, 0.4) * step, y + rng.randf_range(-0.4, 0.4) * step)
				var deep := _depth_in(p, rings)
				# underwood and young growth where the light gets in, along the edge and a little outside it
				if absf(deep) < RIM:
					for n in 2:
						var o := Vector2(rng.randf_range(-0.5, 0.5), rng.randf_range(-0.5, 0.5)) * step
						under.append({"at": _km([p.x + o.x, p.y + o.y]), "yaw": rng.randf() * TAU,
							"wide": rng.randf_range(0.035, 0.07), "high": rng.randf_range(0.02, 0.05),
							"tint": Color(rng.randf_range(0.85, 1.1), rng.randf_range(0.9, 1.1), 0.95)})
				if deep > 0.0:
					# old timber in the heart of a wood, lower trees toward its edge
					var t := _tree(_km([p.x, p.y]), lerpf(0.8, 1.15, clampf(deep / 0.25, 0.0, 1.0)))
					# firs stand in patches
					var fir_here := sin(p.x * 23.0) + sin(p.y * 19.0 + p.x * 7.0) > 0.9
					if wood["name"] == study["wood"]:
						# The kinds of tree Holas maps, plot by plot. Where he has meadow the rules still
						# see wood, so it keeps scattered trees rather than looking open.
						var kind := _plot_at(p)
						var bush := {"at": t["at"], "yaw": t["yaw"], "wide": rng.randf_range(0.05, 0.09),
							"high": rng.randf_range(0.03, 0.06), "tint": t["tint"]}
						match kind:
							"conifers":
								fir_here = true
							"tall_broadleaf":
								fir_here = false
							"mixed", "":
								fir_here = rng.randf() < 0.45
							"alder_bushes":
								under.append(bush)
								x += step
								continue
							"felled":
								if rng.randf() < 0.22:
									logs.append({"at": t["at"], "yaw": t["yaw"], "wide": rng.randf_range(0.07, 0.11), "high": 0.09})
								else:
									under.append(bush)
								x += step
								continue
							"young_broadleaf":
								fir_here = false
								t["wide"] *= 0.55
								t["high"] *= 0.36
								under.append(bush)
							"meadow":
								if rng.randf() > 0.25:
									x += step
									continue
					if fir_here:
						dark.append(t)
					else:
						leafy.append(t)
				x += step
			y += step
		_add_trees(_broad, leafy)
		_add_trees(_firs, dark)
		_add_trees(_bushes, under, false)
	_add_set(_logs_mesh(), logs)
	# stand-ins: willows and alders along the brooks, fruit trees round the villages
	var loose: Array = []
	for stream in scenario["relief"]["streams"]:
		if float(stream["draw_px"]) >= 12.0:
			continue
		var line: Array = stream["line"]
		for i in line.size() - 1:
			var a := _km(line[i])
			var b := _km(line[i + 1])
			var n := int(a.distance_to(b) / 0.45) + 1
			for j in n:
				if rng.randf() < 0.55:
					var side := (b - a).orthogonal().normalized() * rng.randf_range(0.1, 0.3) * (1.0 if rng.randf() < 0.5 else -1.0)
					loose.append(_tree(a.lerp(b, (j + rng.randf()) / n) + side, 0.8))
	for place in scenario["places"]:
		var spread: float = SIZE[place["kind"]] * 0.2 * 1.5
		for i in SIZE[place["kind"]] * 7:
			var at := _km(place["at"]) + Vector2(rng.randfn(0.0, spread), rng.randfn(0.0, spread))
			loose.append(_tree(at, 0.6))
	_add_trees(_broad, loose)


# ---------------------------------------------------------------- villages ----

func _build_villages() -> void:
	var tiled: Array = []
	var thatched: Array = []
	var churches: Array = []
	var sheds: Array = []
	var hedges: Array = []
	var fruit: Array = []
	for place in scenario["places"]:
		var size: int = SIZE[place["kind"]]
		var mid := _km(place["at"])
		var spread := size * 0.2                    # the same scatter as the map's village sign
		var street := rng.randf() * PI
		var taken: Array = [mid]
		churches.append({"at": mid, "yaw": street})
		var wanted := size * HOUSES_PER_SIZE
		var tries := 0
		while taken.size() <= wanted and tries < wanted * 30:
			tries += 1
			var at := mid + Vector2(rng.randfn(0.0, spread), rng.randfn(0.0, spread))
			var clear := true
			for t in taken:
				if at.distance_to(t) < 0.26:
					clear = false
					break
			if not clear:
				continue
			taken.append(at)
			var b := rng.randf_range(0.88, 1.06)
			var house := {"at": at, "yaw": street + (PI * 0.5 if rng.randf() < 0.35 else 0.0) + rng.randf_range(-0.15, 0.15),
				"wide": rng.randf_range(1.2, 1.9), "high": rng.randf_range(1.0, 1.4), "tint": Color(b, b, b)}
			# Behind each village house its yard: a barn or shed, a hedged garden, a fruit tree or
			# two. Stand-ins for the look of a Bohemian village, not any village's plan.
			if place["kind"] == "village" or rng.randf() < 0.4:
				var along := Vector2(cos(house["yaw"]), -sin(house["yaw"]))
				var back := along.orthogonal() * (1.0 if rng.randf() < 0.5 else -1.0)
				if rng.randf() < 0.6:
					sheds.append({"at": at + back * 0.11 + along * rng.randf_range(-0.05, 0.05), "yaw": house["yaw"] + PI * 0.5,
						"wide": rng.randf_range(0.8, 1.2), "high": rng.randf_range(0.7, 0.95), "tint": Color(0.82, 0.78, 0.72)})
				var deep := rng.randf_range(0.16, 0.26)
				var half := rng.randf_range(0.07, 0.11)
				var high := rng.randf_range(0.012, 0.02)
				for side in [-1.0, 1.0]:
					hedges.append({"at": at + along * half * side + back * (0.08 + deep * 0.5), "yaw": house["yaw"] + PI * 0.5,
						"wide": deep, "high": high})
				hedges.append({"at": at + back * (0.08 + deep), "yaw": house["yaw"], "wide": half * 2.0, "high": high})
				for n in rng.randi_range(1, 3):
					fruit.append(_tree(at + back * rng.randf_range(0.12, 0.06 + deep) + along * rng.randf_range(-half, half) * 0.8, 0.45))
			if rng.randf() < (0.75 if place["kind"] != "village" else 0.3):
				tiled.append(house)
			else:
				thatched.append(house)
	_add_set(_house_mesh(Color(0.58, 0.27, 0.19)), tiled)
	_add_set(_house_mesh(Color(0.45, 0.39, 0.29)), thatched)
	_add_set(_church_mesh(), churches)
	_add_set(_house_mesh(Color(0.40, 0.34, 0.26)), sheds)
	_add_set(_hedge_mesh(), hedges, false)
	_add_trees(_broad, fruit)
	for h in tiled + thatched + sheds + churches:
		_bare.append([h["at"], 0.05])


# ----------------------------------------------- roads, water, earthworks ----

func _mesh_node(mesh: Mesh, mat: Material, shadows: bool) -> void:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	if not shadows:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	_built.append(node)


## Points along a line of map positions, close enough together to follow the ground.
func _along(line: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in line.size() - 1:
		var a: Vector2 = line[i]
		var b: Vector2 = line[i + 1]
		var n := maxi(1, int(ceil(a.distance_to(b) / 0.3)))
		for j in n:
			out.append(a.lerp(b, float(j) / n))
	out.append(line[line.size() - 1])
	return out


## A flat band lying on the ground.
func _ribbon(st: SurfaceTool, line: Array, width: float, lift: float, colour: Color) -> void:
	var pts := _along(line)
	st.set_color(colour)
	st.set_normal(Vector3.UP)
	var prev_l := Vector3.ZERO
	var prev_r := Vector3.ZERO
	for i in pts.size():
		var dir := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var side := dir.orthogonal() * width * 0.5
		var l := terrain.point(pts[i].x - side.x, pts[i].y - side.y, lift)
		var r := terrain.point(pts[i].x + side.x, pts[i].y + side.y, lift)
		if i > 0:
			for v in [prev_l, l, r, prev_l, r, prev_r]:
				st.add_vertex(v)
			for v in [prev_l, r, l, prev_l, prev_r, r]:      # both ways up, whichever way the line was drawn
				st.add_vertex(v)
		prev_l = l
		prev_r = r


func _build_ribbons() -> void:
	var water := SurfaceTool.new()
	water.begin(Mesh.PRIMITIVE_TRIANGLES)
	for stream in scenario["relief"]["streams"]:
		var line: Array = []
		for p in stream["line"]:
			line.append(_km(p))
		# the Elbe is some 70 m across here; the brooks are drawn wider than life so that they show
		_ribbon(water, line, 0.7 if float(stream["draw_px"]) >= 12.0 else float(stream["draw_px"]) * 0.025, 0.012, Color.WHITE)
	_mesh_node(water.commit(), _water, false)
	var roads := SurfaceTool.new()
	roads.begin(Mesh.PRIMITIVE_TRIANGLES)
	for road in scenario["roads"]:
		var line: Array = []
		for p in road["line"]:
			line.append(_km(p))
		_ribbon(roads, line, ROAD_WIDTH[road["kind"]], 0.022, ROAD_COLOUR[road["kind"]])
	_mesh_node(roads.commit(), _solid, false)


## An earth bank along a line: flat top, sloping sides.
func _bank(st: SurfaceTool, line: Array, half_top: float, half_foot: float, height: float) -> void:
	var pts := _along(line)
	var prev: Array = []
	for i in pts.size():
		var dir := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var side := dir.orthogonal()
		var row: Array = []
		for off in [[-half_foot, 0.0], [-half_top, height], [half_top, height], [half_foot, 0.0]]:
			var p: Vector2 = pts[i] + side * float(off[0])
			row.append(terrain.point(p.x, p.y, float(off[1]) - (0.02 if off[1] == 0.0 else 0.0)))
		if i > 0:
			for j in 3:
				var colour := TURF if j == 1 else EARTH
				_face(st, [prev[j], row[j], row[j + 1], prev[j + 1]], colour)
				_face(st, [prev[j + 1], row[j + 1], row[j], prev[j]], colour)
		prev = row


func _build_banks(up: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for work in scenario.get("works", []):
		var mid := _km(work["at"])
		var a := deg_to_rad(float(work["bearing"]))
		var along := Vector2(cos(a), sin(a)) * float(work["length_m"]) / 200.0     # across the facing
		_bank(st, [mid - along, mid + along], 0.02, 0.07, 0.025 * up)
	for place in scenario["places"]:
		if place["kind"] != "fortress":
			continue
		# the fortress: a ring of ramparts in the place the map sign shows it (not its true trace)
		var ring: Array = []
		for i in 9:
			var b := TAU * (i + 0.5) / 8.0
			ring.append(_km(place["at"]) + Vector2(cos(b), sin(b)) * 5.6)
		_bank(st, ring, 0.12, 0.35, 0.09 * up)
	_mesh_node(_commit(st), _solid, true)
