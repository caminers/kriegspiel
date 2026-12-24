extends Node3D
## What stands on the ground in the 3D view: trees in the woods, houses and churches in the
## villages, the ramparts of the fortress, battery emplacements, roads and water.
##
## Display only: no rule reads anything here. Woods, villages, works, roads and streams stand
## where the scenario puts them. Houses stand where the military survey of 1852-53 draws them
## (data/villages_1852.json), but their looks (scripts/houses.gd), the churches' sites, gardens,
## orchards and stream-side trees are generic stand-ins dealt out by a seeded generator.

const Terrain := preload("res://scripts/terrain.gd")
const Trees := preload("res://scripts/trees.gd")
const Houses := preload("res://scripts/houses.gd")

const VILLAGES := "res://data/villages_1852.json"
const SWIEPWALD := "res://data/swiepwald_1866.json"
const RIM := 0.02               # km either side of a wood's edge that carries underwood
const TREE_SPACING := 0.16      # one tree every 16 m in a wood (thinner than life, enough to close the canopy)
const TREE_HEIGHT := 0.18
const TREE_CHUNK := 6.0         # trees are drawn in squares of this side, each as fine as its distance asks
const FINE_TREES := 10.0        # nearer the eye than this: every leaf card
const LEAFY_TREES := 42.0       # nearer than this: fewer and larger cards; beyond it plain solid trees
const TREE_WIDTH := 0.13
const FINE_HOUSES := 16.0       # nearer the eye than this: doors, windows, boards and tiles; beyond it walls and a roof
const HOUSE_LENGTHS := [12.0, 18.0, 27.0]    # metres; each house is drawn from the nearest of these
const HOUSE_WIDTH := 8.5        # metres, of those meshes
const HOUSES_PER_SIZE := 8      # where no plan was read: a village has size 5, a town 9, the fortress town 14
const SIZE := {"village": 5, "town": 9, "fortress": 14}
const EDGE_STEPS := 72          # a village's outline is kept every five degrees
const EDGE_REACH := 3.6         # 360 m: past the rules' 250 m circle, short of the next hamlet
const HULL_SHARE := 0.85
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
var village_plans: Array = []   # for each place in the scenario's order: {"mid", "plots": ground of each house, "edge"}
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
		var deep: PackedFloat32Array = s["deep"]
		var high: PackedFloat32Array = s["high"]
		for i in at.size():
			var b := Basis(Vector3.UP, yaw[i])* Basis.from_scale(Vector3(wide[i], high[i] * up, deep[i]))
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
		"wide": PackedFloat32Array(), "deep": PackedFloat32Array(), "high": PackedFloat32Array()}
	for i in places.size():
		var p: Dictionary = places[i]
		s["at"].append(p["at"])
		s["yaw"].append(p.get("yaw", 0.0))
		s["wide"].append(p.get("wide", 1.0))
		s["deep"].append(p.get("deep", p.get("wide", 1.0)))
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
	_add_set(Houses.logs(), logs)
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
	var read: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(VILLAGES))["places"]
	var white: Array = []                           # meshes by length: log houses in thatch and shingle, brick ones in three washes
	for thatched in [true, false]:
		white.append(HOUSE_LENGTHS.map(func(l: float) -> ArrayMesh: return Houses.log_house(l, HOUSE_WIDTH, thatched)))
	var brick: Array = []
	var town: Array = []
	for wall in [Houses.WHITE, Houses.CREAM, Houses.ROSE]:
		for tiled in [true, false]:
			brick.append(HOUSE_LENGTHS.map(func(l: float) -> ArrayMesh: return Houses.brick_house(l, HOUSE_WIDTH, wall, tiled)))
		town.append(HOUSE_LENGTHS.map(func(l: float) -> ArrayMesh: return Houses.town_house(l, HOUSE_WIDTH, wall)))
	var barns: Array = HOUSE_LENGTHS.map(func(l: float) -> ArrayMesh: return Houses.barn(l, HOUSE_WIDTH))
	var gates: Array = [Houses.gate(Houses.WHITE), Houses.gate(Houses.CREAM), Houses.gate(Houses.ROSE)]
	var granary := Houses.granary()
	var church := Houses.church()
	var belfry := Houses.belfry()
	var far := {"straw": Houses.plain(Houses.WHITE, Houses.STRAW.darkened(0.05), 2.7, 3.9), "grey": Houses.plain(Houses.WHITE, Houses.GREY, 2.7, 3.9),
		"tile": Houses.plain(Houses.CREAM, Houses.TILE, 3.2, 3.7), "shingle": Houses.plain(Houses.CREAM, Houses.GREY, 3.2, 3.7), "barn": Houses.plain(Houses.WOOD, Houses.STRAW.darkened(0.12), 3.3, 4.2),
		"town": Houses.plain(Houses.CREAM, Houses.TILE, 6.6, 3.6)}
	var hedges: Array = []
	var fruit: Array = []
	for place in scenario["places"]:
		var known: Dictionary = read.get(place["name"], {})
		var mid := _km(place["at"])
		var roads := _roads_near(mid, 9.0)
		var homes: Array = _surveyed(known.get("buildings", []), roads)
		if homes.is_empty():
			homes = _scattered(place, mid, roads)
		var near := {}                               # mesh -> places
		var plain := {}                              # name of a far mesh -> places
		var put := func(mesh: Mesh, home: Dictionary, nominal: float, as_plain: String) -> void:
			var one := {"at": home["at"], "yaw": home["yaw"], "tint": home["tint"], "high": home["high"],
				"wide": home["long"] / nominal, "deep": home["wide"] / HOUSE_WIDTH}
			near.get_or_add(mesh, []).append(one)
			var small := one.duplicate()
			small["wide"] = home["long"]
			small["deep"] = home["wide"]
			plain.get_or_add(as_plain, []).append(small)
		var built: Array = []
		if known.has("church") or known.has("belfry"):
			var at := _free_ground(mid, homes, roads, 0.20 if known.has("church") else 0.10)
			near[church if known.has("church") else belfry] = [{"at": at, "yaw": rng.randf_range(-0.15, 0.15)}]
			_bare.append([at, 0.14 if known.has("church") else 0.03])
			homes = homes.filter(func(h: Dictionary) -> bool: return h["at"].distance_to(at) > 0.17)
			built.append(_plot({"at": at, "yaw": 0.0, "long": 26.0, "wide": 14.0}, 0.0))
		for home: Dictionary in homes:
			built.append(_plot(home, 0.006))
		village_plans.append({"mid": mid, "plots": built, "edge": _edge(mid, built)})
		for home: Dictionary in homes:
			var size := 0
			for i in HOUSE_LENGTHS.size():
				if absf(HOUSE_LENGTHS[i] - home["long"]) < absf(HOUSE_LENGTHS[size] - home["long"]):
					size = i
			var length: float = HOUSE_LENGTHS[size]
			# Masonry or timber is the survey's; what the building was for is not marked, so barns
			# and granaries are dealt out by chance among the smaller ones.
			var chance := rng.randf()
			var wash := rng.randi_range(0, 2)
			if home["masonry"]:
				if place["kind"] == "fortress" or (place["kind"] == "town" and chance < 0.6):
					put.call(town[wash][size], home, length, "town")
				elif chance < 0.10 and home["long"] < 16.0:
					near.get_or_add(granary, []).append({"at": home["at"], "yaw": home["yaw"], "high": home["high"], "tint": home["tint"]})
					var small := {"at": home["at"], "yaw": home["yaw"], "tint": home["tint"], "wide": 7.6, "deep": 7.6, "high": home["high"] * 1.5}
					plain.get_or_add("grey", []).append(small)
				else:
					var tiled := rng.randf() < 0.55
					put.call(brick[wash * 2 + (0 if tiled else 1)][size], home, length, "tile" if tiled else "shingle")
					if home["long"] >= 14.0 and place["kind"] == "village":
						_yard_gate(home, homes, roads, near, gates[wash])
			elif chance < 0.45:
				put.call(barns[size], home, length, "barn")
			elif chance < 0.80:
				put.call(white[0][size], home, length, "straw")
			else:
				put.call(white[1][size], home, length, "grey")
			_bare.append([home["at"], 0.05])
			for end in [-1.0, 1.0]:
				_bare.append([home["at"] + Vector2(cos(home["yaw"]), -sin(home["yaw"])) * home["long"] * 0.0035 * end, home["wide"] * 0.005 + 0.012])
			if place["kind"] != "fortress":
				_garden(home, homes, roads, hedges, fruit)
		for mesh: Mesh in near:
			_add_set(mesh, near[mesh])
			var node: MultiMeshInstance3D = get_child(-1)
			node.material_override = Houses.material()
			if mesh != church and mesh != belfry:
				node.visibility_range_end = FINE_HOUSES
		for as_plain: String in plain:
			_add_set(far[as_plain], plain[as_plain])
			var node: MultiMeshInstance3D = get_child(-1)
			node.visibility_range_begin = FINE_HOUSES
	_add_set(_hedge_mesh(), hedges, false)
	_add_trees(_broad, fruit)


## The buildings read off the survey, as [{"at", "yaw", "long", "wide" (metres), "masonry", ...}].
## One that the drawing puts on a road is moved off it: road and house were read separately.
func _surveyed(rows: Array, roads: Array) -> Array:
	var homes: Array = []
	var plots: Array = []
	for r in rows:
		var home := _home(_off_road(_km(r), roads, float(r[4]) * 0.005 + 0.01), deg_to_rad(r[2]), r[3], r[4], r[5] == "m", roads)
		var plot := _plot(home, 0.006)
		if plots.all(func(q: PackedVector2Array) -> bool: return Geometry2D.intersect_polygons(q, plot).is_empty()):
			homes.append(home)                       # moved off the road some would stand in a neighbour
			plots.append(plot)
	return homes


## How far a village's outermost house stands from its middle in every direction (EDGE_STEPS of
## them, clockwise from north), for the troops who hold its edge. A house further out than
## EDGE_REACH is a farm by itself; a gap between houses is bridged from its neighbours.
func _edge(mid: Vector2, plots: Array) -> PackedFloat32Array:
	var far := PackedFloat32Array()
	far.resize(EDGE_STEPS)
	for plot: PackedVector2Array in plots:
		for corner in plot:
			var d := corner - mid
			if d.length() <= EDGE_REACH:
				var i := int(round(atan2(d.x, -d.y) / TAU * EDGE_STEPS))
				for j in range(-2, 3):
					var k := posmod(i + j, EDGE_STEPS)
					far[k] = maxf(far[k], d.length())
	var out := PackedFloat32Array()
	for i in EDGE_STEPS:
		if far[i] > 0.0:
			out.append(far[i])
			continue
		var back := 1
		while back < EDGE_STEPS and far[posmod(i - back, EDGE_STEPS)] == 0.0:
			back += 1
		var on := 1
		while on < EDGE_STEPS and far[posmod(i + on, EDGE_STEPS)] == 0.0:
			on += 1
		out.append(maxf(1.0, lerpf(far[posmod(i - back, EDGE_STEPS)], far[posmod(i + on, EDGE_STEPS)], float(back) / (back + on))))
	# a deep notch between the houses is closed at HULL_SHARE of the way out to a line drawn round
	# them all: men do not line the inside of it
	var corners := PackedVector2Array()
	for plot: PackedVector2Array in plots:
		for corner in plot:
			if corner.distance_to(mid) <= EDGE_REACH:
				corners.append(corner)
	var hull := Geometry2D.convex_hull(corners)
	for i in EDGE_STEPS:
		var a := TAU * i / EDGE_STEPS
		var out_to := Vector2(sin(a), -cos(a)) * EDGE_REACH * 1.1
		for j in hull.size() - 1:
			var hit = Geometry2D.segment_intersects_segment(mid, mid + out_to, hull[j], hull[j + 1])
			if hit != null:
				out[i] = maxf(out[i], mid.distance_to(hit) * HULL_SHARE)
	return out


## The ground a house covers, its eaves included.
func _plot(home: Dictionary, eaves: float) -> PackedVector2Array:
	var along: Vector2 = Vector2(cos(home["yaw"]), -sin(home["yaw"])) * (home["long"] * 0.005 + eaves)
	var across: Vector2 = Vector2(sin(home["yaw"]), cos(home["yaw"])) * (home["wide"] * 0.005 + eaves)
	var at: Vector2 = home["at"]
	return PackedVector2Array([at + along + across, at - along + across, at - along - across, at + along - across])


## A stand-in for a place whose plan was not read: houses about its middle, none in another.
func _scattered(place: Dictionary, mid: Vector2, roads: Array) -> Array:
	var size: int = SIZE[place["kind"]]
	var street := rng.randf() * PI
	var homes: Array = []
	var wanted := size * HOUSES_PER_SIZE
	for tries in wanted * 30:
		if homes.size() >= wanted:
			break
		var at := mid + Vector2(rng.randfn(0.0, size * 0.2), rng.randfn(0.0, size * 0.2))
		if homes.all(func(h: Dictionary) -> bool: return h["at"].distance_to(at) > 0.26):
			homes.append(_home(_off_road(at, roads, 0.06), street + (PI * 0.5 if rng.randf() < 0.35 else 0.0) + rng.randf_range(-0.15, 0.15),
				rng.randf_range(12.0, 24.0), rng.randf_range(8.0, 10.0), place["kind"] != "village" or rng.randf() < 0.6, roads))
	return homes


func _home(at: Vector2, yaw: float, long: float, wide: float, masonry: bool, roads: Array) -> Dictionary:
	# the dressed gable (-x) looks to the road, where there is one
	var road := _nearest_road(at, roads)
	if road.x != INF and Vector2(cos(yaw), -sin(yaw)).dot(road - at) > 0.0:
		yaw += PI
	var b := rng.randf_range(0.90, 1.06)
	return {"at": at, "yaw": yaw, "long": long, "wide": wide, "masonry": masonry, "high": rng.randf_range(0.95, 1.12),
		"tint": Color(b, b * rng.randf_range(0.98, 1.0), b * rng.randf_range(0.95, 1.0))}


## What a house may not stand on within `reach` of a place, the roads and the battery banks:
## [from, to, half its width].
func _roads_near(mid: Vector2, reach: float) -> Array:
	var found: Array = []
	for road in scenario["roads"]:
		var line: Array = road["line"]
		for i in line.size() - 1:
			var a := _km(line[i])
			var b := _km(line[i + 1])
			if Geometry2D.get_closest_point_to_segment(mid, a, b).distance_to(mid) < reach:
				found.append([a, b, ROAD_WIDTH.get(road["kind"], 0.06) * 0.5])
	for work in scenario.get("works", []):
		var at := _km(work["at"])
		if at.distance_to(mid) < reach:
			var along := Vector2.from_angle(deg_to_rad(float(work["bearing"]))) * float(work["length_m"]) / 200.0
			found.append([at - along, at + along, 0.09])
	return found


func _nearest_road(at: Vector2, roads: Array) -> Vector2:
	var best := Vector2(INF, INF)
	for r in roads:
		var p := Geometry2D.get_closest_point_to_segment(at, r[0], r[1])
		if best.x == INF or p.distance_squared_to(at) < best.distance_squared_to(at):
			best = p
	return best


func _off_road(at: Vector2, roads: Array, room: float) -> Vector2:
	for r in roads:
		var p := Geometry2D.get_closest_point_to_segment(at, r[0], r[1])
		var gap: float = r[2] + room
		if p.distance_to(at) < gap:
			var away: Vector2 = (at - p).normalized() if p.distance_to(at) > 0.001 else (r[1] - r[0]).orthogonal().normalized()
			at = p + away * gap
	return at


## Open ground nearest a village's middle, clear of its houses and roads by `room`.
func _free_ground(mid: Vector2, homes: Array, roads: Array, room: float) -> Vector2:
	for ring in 12:
		for i in maxi(1, ring * 6):
			var at := mid + Vector2.from_angle(TAU * i / maxi(1, ring * 6)) * ring * 0.08
			if homes.all(func(h: Dictionary) -> bool: return h["at"].distance_to(at) > room) and _off_road(at, roads, room * 0.6) == at:
				return at
	return _off_road(mid, roads, room * 0.6)


func _clear_of(at: Vector2, room: float, but: Dictionary, homes: Array, roads: Array) -> bool:
	for h: Dictionary in homes:
		if h != but and h["at"].distance_to(at) < room + h["long"] * 0.004:
			return false
	return _off_road(at, roads, room * 0.5) == at


## The gate to the yard beside a brick farmhouse, in line with its gable, where there is room.
func _yard_gate(home: Dictionary, homes: Array, roads: Array, near: Dictionary, mesh: Mesh) -> void:
	var along := Vector2(cos(home["yaw"]), -sin(home["yaw"]))
	var beside := Vector2(sin(home["yaw"]), cos(home["yaw"]))           # the side its doors are on
	var at: Vector2 = home["at"] - along * (home["long"] * 0.005 - 0.006) + beside * (home["wide"] * 0.005 + 0.045)
	if _clear_of(at, 0.085, home, homes, roads):
		near.get_or_add(mesh, []).append({"at": at, "yaw": home["yaw"] - PI * 0.5, "tint": home["tint"], "high": home["high"]})


## Behind a house, away from the road: a hedged garden and a fruit tree or two, where there is
## room. Stand-ins for the look of a Bohemian village; the survey colours the ground round the
## houses green but does not mark each garden.
func _garden(home: Dictionary, homes: Array, roads: Array, hedges: Array, fruit: Array) -> void:
	var along := Vector2(cos(home["yaw"]), -sin(home["yaw"]))
	var across := along.orthogonal()
	var deep := rng.randf_range(0.16, 0.26)
	var half := rng.randf_range(0.07, 0.10)
	var from: Vector2 = home["at"] + along * (home["long"] * 0.005 + 0.02)
	if not _clear_of(from + along * deep * 0.5, 0.10, home, homes, roads):
		return
	var high := rng.randf_range(0.010, 0.016)
	for side in [-1.0, 1.0]:
		hedges.append({"at": from + along * deep * 0.5 + across * half * side, "yaw": home["yaw"], "wide": deep, "deep": 0.10, "high": high})
	hedges.append({"at": from + along * deep, "yaw": home["yaw"] + PI * 0.5, "wide": half * 2.0, "deep": 0.10, "high": high})
	for n in rng.randi_range(2, 4):
		fruit.append(_tree(from + along * rng.randf_range(0.03, deep) + across * rng.randf_range(-half, half) * 0.8, 0.38))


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
