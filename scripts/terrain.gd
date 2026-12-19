extends Node3D
## Height field terrain. The graphics card raises a flat grid to the surveyed heights, lights it,
## and colours it either as the landscape (fields, meadows, wood floor) or as the topographic map.
## World units: 1 unit = 100 m. X = east, Z = south, Y = up.

const SHADER := preload("res://assets/terrain.gdshader")
const CHUNK := 80               # grid squares along one side of a piece of the drawn surface
const STYLE_NAMES := ["landscape", "landscape with contours", "map"]
const FINE_WITHIN := 120.0     # pieces nearer the camera than 12 km are drawn from every height sample
const SKIRT_Y := -1.5           # the block of ground is cut off square at this depth

const M_PER_UNIT := 100.0

var cols := 0
var rows := 0
var cell := 0.5                 # world units between height samples
var base_m := 0.0
var exaggeration := 5.0         # vertical exaggeration, display only
var heights := PackedFloat32Array()
var size := Vector2.ZERO        # world extent (x, z)
var style := 0                  # index into STYLE_NAMES
var min_m := 0.0
var max_m := 0.0
var material: ShaderMaterial
var _skirt: MeshInstance3D


func setup(map: Dictionary, height_path: String, ground: Texture2D, topo: Texture2D) -> void:
	cell = float(map["cell_m"]) / M_PER_UNIT
	base_m = float(map["base_m"])
	size = Vector2(float(map["width_km"]), float(map["height_km"])) * 1000.0 / M_PER_UNIT
	cols = int(round(size.x / cell)) + 1
	rows = int(round(size.y / cell)) + 1
	var bytes := FileAccess.get_file_as_bytes(height_path)
	heights = bytes.to_float32_array()
	if heights.size() != cols * rows:
		push_error("height.bin has %d samples, expected %d" % [heights.size(), cols * rows])
		heights.resize(cols * rows)
		bytes = heights.to_byte_array()
	min_m = heights[0]
	max_m = heights[0]
	for h in heights:
		min_m = minf(min_m, h)
		max_m = maxf(max_m, h)
	material = ShaderMaterial.new()
	material.shader = SHADER
	material.set_shader_parameter("height_tex", ImageTexture.create_from_image(
		Image.create_from_data(cols, rows, false, Image.FORMAT_RF, bytes)))
	material.set_shader_parameter("ground_tex", ground)
	material.set_shader_parameter("topo_tex", topo)
	material.set_shader_parameter("map_size", size)
	material.set_shader_parameter("cell", cell)
	material.set_shader_parameter("base_m", base_m)
	_build_surface()
	_skirt = MeshInstance3D.new()
	var edge := StandardMaterial3D.new()
	edge.albedo_color = Color(0.33, 0.27, 0.2)
	edge.roughness = 1.0
	_skirt.material_override = edge
	add_child(_skirt)
	set_style(style)
	rebuild()


## One flat square of grid, drawn once for each piece of the map; the shader lifts it. Pieces
## far from the camera are drawn from every second sample.
func _build_surface() -> void:
	var fine := _grid(CHUNK, cell)
	var coarse := _grid(CHUNK / 2, cell * 2.0)
	var side := CHUNK * cell
	for r in int(ceil(float(rows - 1) / CHUNK)):
		for c in int(ceil(float(cols - 1) / CHUNK)):
			for far in [false, true]:
				var piece := MeshInstance3D.new()
				piece.mesh = coarse if far else fine
				piece.material_override = material
				piece.position = Vector3(c * side, 0.0, r * side)
				if far:
					piece.visibility_range_begin = FINE_WITHIN
				else:
					piece.visibility_range_end = FINE_WITHIN
				add_child(piece)


func _grid(squares: int, spacing: float) -> ArrayMesh:
	var n := squares + 1
	var verts := PackedVector3Array()
	var indices := PackedInt32Array()
	verts.resize(n * n)
	for r in n:
		for c in n:
			verts[r * n + c] = Vector3(c * spacing, 0.0, r * spacing)
	for r in squares:
		for c in squares:
			var a := r * n + c
			# clockwise seen from above = front face in Godot
			indices.append_array([a, a + 1, a + n + 1, a, a + n + 1, a + n])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_INDEX] = indices
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var side := squares * spacing
	# tall enough for the highest ground at the greatest exaggeration, so nothing is culled by mistake
	m.custom_aabb = AABB(Vector3(0.0, SKIRT_Y, 0.0), Vector3(side, (max_m - base_m) / M_PER_UNIT * 10.0 - SKIRT_Y, side))
	return m


func set_style(index: int) -> void:
	style = posmod(index, STYLE_NAMES.size())
	material.set_shader_parameter("map_mix", 1.0 if style == 2 else 0.0)
	material.set_shader_parameter("contours", 1.0 if style == 1 else 0.0)


## The height of things standing on the ground (trees, houses) grows more slowly than the relief
## does, or at 5x they would be needles.
func object_scale() -> float:
	return sqrt(exaggeration)


## Real height in metres above sea level at a world position (bilinear).
func metres_at(x: float, z: float) -> float:
	var fx: float = clampf(x / cell, 0.0, cols - 1.001)
	var fz: float = clampf(z / cell, 0.0, rows - 1.001)
	var ix := int(fx)
	var iz := int(fz)
	var tx := fx - ix
	var tz := fz - iz
	var i := iz * cols + ix
	var top: float = lerpf(heights[i], heights[i + 1], tx)
	var bottom: float = lerpf(heights[i + cols], heights[i + cols + 1], tx)
	return lerpf(top, bottom, tz)


## Display height (world Y) at a world position.
func y_at(x: float, z: float) -> float:
	return (metres_at(x, z) - base_m) / M_PER_UNIT * exaggeration


func point(x: float, z: float, lift: float = 0.0) -> Vector3:
	return Vector3(x, y_at(x, z) + lift, z)


## Where a ray from the camera meets the ground, as world (x, z).
func ray_hit(origin: Vector3, dir: Vector3) -> Vector2:
	var top := (max_m - base_m) / M_PER_UNIT * exaggeration + 0.01
	if dir.y > -0.0005:
		if origin.y > top or dir.y >= 0.0:           # a ray that never comes down: as far as it goes
			var far := origin + dir * 4000.0
			return Vector2(clampf(far.x, 0.0, size.x), clampf(far.z, 0.0, size.y))
	var t := maxf(0.0, (top - origin.y) / dir.y)
	var t_end := (SKIRT_Y - origin.y) / dir.y
	var step := cell * 2.0
	var last := t
	while t < t_end:
		var p := origin + dir * t
		if p.y <= y_at(p.x, p.z):
			break
		last = t
		t += step
	for i in 10:                                    # close in on the crossing
		var mid := (last + t) * 0.5
		var q := origin + dir * mid
		if q.y <= y_at(q.x, q.z):
			t = mid
		else:
			last = mid
	var hit := origin + dir * t
	return Vector2(hit.x, hit.z)


## Called when the exaggeration changes: the shader does the surface, only the cut edge is rebuilt.
func rebuild() -> void:
	material.set_shader_parameter("k", exaggeration / M_PER_UNIT)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var k := exaggeration / M_PER_UNIT
	# the four edges, walked clockwise seen from above, so each wall faces outwards
	var runs := [
		[Vector2i(0, 0), Vector2i(1, 0), cols, Vector3(0, 0, -1)],
		[Vector2i(cols - 1, 0), Vector2i(0, 1), rows, Vector3(1, 0, 0)],
		[Vector2i(cols - 1, rows - 1), Vector2i(-1, 0), cols, Vector3(0, 0, 1)],
		[Vector2i(0, rows - 1), Vector2i(0, -1), rows, Vector3(-1, 0, 0)],
	]
	for run in runs:
		var at: Vector2i = run[0]
		var by: Vector2i = run[1]
		st.set_normal(run[3])
		for i in int(run[2]) - 1:
			var a := at + by * i
			var b := a + by
			var ta := Vector3(a.x * cell, (heights[a.y * cols + a.x] - base_m) * k, a.y * cell)
			var tb := Vector3(b.x * cell, (heights[b.y * cols + b.x] - base_m) * k, b.y * cell)
			var ba := Vector3(ta.x, SKIRT_Y, ta.z)
			var bb := Vector3(tb.x, SKIRT_Y, tb.z)
			for v in [ta, tb, bb, ta, bb, ba]:
				st.add_vertex(v)
	_skirt.mesh = st.commit()
