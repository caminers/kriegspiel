extends MeshInstance3D
## Height field terrain with the topo map draped over it.
## World units: 1 unit = 100 m. X = east, Z = south, Y = up.

const M_PER_UNIT := 100.0

var cols := 0
var rows := 0
var cell := 0.5                 # world units between height samples
var mesh_step := 1              # the drawn surface uses every mesh_step-th sample; the rules use them all
var base_m := 0.0
var exaggeration := 5.0         # vertical exaggeration, display only
var heights := PackedFloat32Array()
var size := Vector2.ZERO        # world extent (x, z)


func setup(map: Dictionary, height_path: String, texture: Texture2D) -> void:
	cell = float(map["cell_m"]) / M_PER_UNIT
	base_m = float(map["base_m"])
	size = Vector2(float(map["width_km"]), float(map["height_km"])) * 1000.0 / M_PER_UNIT
	cols = int(round(size.x / cell)) + 1
	rows = int(round(size.y / cell)) + 1
	mesh_step = maxi(1, int(round(float(map.get("mesh_m", map["cell_m"])) / float(map["cell_m"]))))
	if (cols - 1) % mesh_step != 0 or (rows - 1) % mesh_step != 0:
		mesh_step = 1
	heights = FileAccess.get_file_as_bytes(height_path).to_float32_array()
	if heights.size() != cols * rows:
		push_error("height.bin has %d samples, expected %d" % [heights.size(), cols * rows])
		heights.resize(cols * rows)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = texture
	mat.roughness = 1.0
	mat.metallic_specular = 0.0
	material_override = mat
	rebuild()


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


func rebuild() -> void:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	var st := mesh_step
	var mc := (cols - 1) / st + 1
	var mr := (rows - 1) / st + 1
	verts.resize(mc * mr)
	normals.resize(mc * mr)
	uvs.resize(mc * mr)
	var k := exaggeration / M_PER_UNIT
	for r in mr:
		for c in mc:
			var i := r * st * cols + c * st
			var j := r * mc + c
			var h := heights[i]
			verts[j] = Vector3(c * st * cell, (h - base_m) * k, r * st * cell)
			uvs[j] = Vector2(float(c) / (mc - 1), float(r) / (mr - 1))
			var hl := heights[i - st] if c > 0 else h
			var hr := heights[i + st] if c < mc - 1 else h
			var hu := heights[i - st * cols] if r > 0 else h
			var hd := heights[i + st * cols] if r < mr - 1 else h
			normals[j] = Vector3((hl - hr) * k, 2.0 * st * cell, (hu - hd) * k).normalized()
	indices.resize((mr - 1) * (mc - 1) * 6)
	var n := 0
	for r in mr - 1:
		for c in mc - 1:
			var a := r * mc + c
			var b := a + 1
			var d := a + mc
			var e := d + 1
			# clockwise seen from above = front face in Godot
			indices[n] = a
			indices[n + 1] = b
			indices[n + 2] = e
			indices[n + 3] = a
			indices[n + 4] = e
			indices[n + 5] = d
			n += 6
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh = m
