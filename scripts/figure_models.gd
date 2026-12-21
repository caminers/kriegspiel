extends RefCounted
## Where the figures on the field come from.
##
## Every figure is a model in one of a few poses: a foot soldier standing, at two steps of the
## march and with his rifle levelled; a horseman standing and at two steps of the walk; a gun
## in action and limbered; a colour. A unit shows one pose at a time and changes pose in step,
## which is how thousands of figures can move without a skeleton each.
##
## A model is looked for as artwork first, in assets/figures/ (docs/figure-art-pipeline.md says
## what a file must be), and only if no file is there is the placeholder built here used. So
## artwork can arrive one file at a time and each file replaces its placeholder.
##
## The placeholders are plain low figures of a dozen boxes. Their dress is a token of the
## army (spiked helmet, shako, cap), not a uniform plate.

const ART_DIR := "res://assets/figures/"
const POSES := {
	"soldier": ["stand", "march_a", "march_b", "fire"],
	"horseman": ["stand", "walk_a", "walk_b"],
	"gun": ["stand"],
	"limbered": ["stand"],
	"flag": ["stand"],
}
const SKIN := Color(0.84, 0.66, 0.54)
const LEATHER := Color(0.22, 0.17, 0.13)
const STEEL := Color(0.62, 0.64, 0.66)
const WOOD := Color(0.36, 0.26, 0.17)
const GUN_WOOD := Color(0.34, 0.36, 0.30)
const BRONZE := Color(0.50, 0.40, 0.22)

static var _models := {}


## The model for a kind of figure of one army in one pose: {"mesh": Mesh, "tex": Texture2D or
## null, "art": true if it came from a file}.
static func model(kind: String, side: String, pose: String) -> Dictionary:
	if not POSES.get(kind, ["stand"]).has(pose):
		pose = "stand"
	var key := "%s|%s|%s" % [kind, side, pose]
	if not _models.has(key):
		var found := _art(kind, side, pose)
		if found.is_empty():
			found = {"mesh": _placeholder(kind, side, pose), "tex": null, "art": false}
		_models[key] = found
	return _models[key]


## Artwork for this figure, if a file is there: first for the army and pose, then the army's
## standing figure (so one file dresses a whole army until its other poses arrive), then a
## figure for any army.
static func _art(kind: String, side: String, pose: String) -> Dictionary:
	for name in ["%s_%s_%s" % [side, kind, pose], "%s_%s_stand" % [side, kind], "%s_%s" % [side, kind], "%s_%s" % [kind, pose], "%s_stand" % kind, kind]:
		for ext in [".glb", ".gltf", ".obj", ".tscn", ".res", ".tres"]:
			var path: String = ART_DIR + name + ext
			if not ResourceLoader.exists(path):
				continue
			var got := _read(load(path))
			if not got.is_empty():
				return got
	return {}


## Takes the first mesh out of a loaded file and brings it to the field's scale. Artwork is
## made in metres with the feet at the origin, looking down -Z.
static func _read(res: Resource) -> Dictionary:
	var mesh: Mesh = null
	var holder: Node = null
	if res is Mesh:
		mesh = res
	elif res is PackedScene:
		holder = (res as PackedScene).instantiate()
		var stack: Array = [holder]
		while not stack.is_empty() and mesh == null:
			var n: Node = stack.pop_back()
			if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
				mesh = (n as MeshInstance3D).mesh
			stack.append_array(n.get_children())
	if mesh == null:
		if holder != null:
			holder.free()
		return {}
	var tex: Texture2D = null
	var out := ArrayMesh.new()
	for s in mesh.get_surface_count():
		var st := SurfaceTool.new()
		st.append_from(mesh, s, Transform3D(Basis.from_scale(Vector3.ONE * 0.01), Vector3.ZERO))
		st.commit(out)
		var mat := mesh.surface_get_material(s)
		if tex == null and mat is BaseMaterial3D:
			tex = (mat as BaseMaterial3D).albedo_texture
	if holder != null:
		holder.free()
	return {"mesh": out, "tex": tex, "art": true}


# ------------------------------------------------------------ placeholders ----

static func _placeholder(kind: String, side: String, pose: String) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	match kind:
		"soldier":
			_soldier(st, Vector3.ZERO, side, pose)
		"horseman":
			_horseman(st, side, pose)
		"gun":
			_gun(st, side)
		"limbered":
			_limbered(st, side)
		"flag":
			_flag(st)
	st.generate_normals()
	return st.commit()


## A box from its centre and size, in metres; the model faces -Z. `cloth` takes the unit's
## colour. `lean` tips the top of the box forward (a leg stepping out, a sloped musket).
static func _box(st: SurfaceTool, c: Vector3, s: Vector3, colour: Color, cloth: bool = false, lean: float = 0.0) -> void:
	var m := 0.01                                    # metres to map units
	var col := colour
	col.a = 0.0 if cloth else 1.0
	st.set_color(col)
	st.set_smooth_group(-1)
	var h := s * 0.5
	var corners: Array = []
	for dy in [-1.0, 1.0]:
		for dz in [-1.0, 1.0]:
			for dx in [-1.0, 1.0]:
				corners.append((c + Vector3(dx * h.x, dy * h.y, dz * h.z - lean * (dy * h.y))) * m)
	for f in [[0, 1, 5, 4], [3, 2, 6, 7], [2, 0, 4, 6], [1, 3, 7, 5], [4, 5, 7, 6]]:      # four sides and the top
		for n in [0, 1, 2, 0, 2, 3]:
			st.add_vertex(corners[f[n]])


static func _trousers(side: String) -> Color:
	match side:
		"austria":
			return Color(0.45, 0.60, 0.80)          # light blue
		"saxony":
			return Color(0.50, 0.62, 0.78)
	return Color(0.16, 0.16, 0.20)                  # Prussian dark grey


## Head and headgear: the Prussian spiked helmet, the Austrian shako, the Saxon cap.
static func _head(st: SurfaceTool, at: Vector3, side: String) -> void:
	_box(st, at + Vector3(0, 0.11, 0), Vector3(0.20, 0.22, 0.21), SKIN)
	match side:
		"prussia":
			_box(st, at + Vector3(0, 0.27, 0), Vector3(0.24, 0.14, 0.25), Color(0.08, 0.08, 0.09))
			_box(st, at + Vector3(0, 0.23, -0.15), Vector3(0.22, 0.03, 0.08), Color(0.08, 0.08, 0.09))    # peak
			_box(st, at + Vector3(0, 0.40, 0), Vector3(0.04, 0.12, 0.04), Color(0.80, 0.66, 0.25))        # spike
		"austria":
			_box(st, at + Vector3(0, 0.31, 0), Vector3(0.22, 0.20, 0.22), Color(0.10, 0.10, 0.11))
			_box(st, at + Vector3(0, 0.23, -0.14), Vector3(0.20, 0.03, 0.07), Color(0.10, 0.10, 0.11))
		_:
			_box(st, at + Vector3(0, 0.26, 0), Vector3(0.23, 0.10, 0.24), Color(0.14, 0.20, 0.16))
			_box(st, at + Vector3(0, 0.23, -0.14), Vector3(0.20, 0.03, 0.07), Color(0.08, 0.08, 0.09))


static func _soldier(st: SurfaceTool, at: Vector3, side: String, pose: String) -> void:
	var legs := _trousers(side)
	var step := 0.0
	if pose == "march_a":
		step = 0.32
	elif pose == "march_b":
		step = -0.32
	# legs: one forward, one back when marching
	_box(st, at + Vector3(-0.10, 0.42, 0), Vector3(0.15, 0.84, 0.18), legs, false, -step)
	_box(st, at + Vector3(0.10, 0.42, 0), Vector3(0.15, 0.84, 0.18), legs, false, step)
	_box(st, at + Vector3(-0.10, 0.05, 0.0 + step * 0.42 - 0.03), Vector3(0.15, 0.10, 0.26), LEATHER)     # boots
	_box(st, at + Vector3(0.10, 0.05, 0.0 - step * 0.42 - 0.03), Vector3(0.15, 0.10, 0.26), LEATHER)
	_box(st, at + Vector3(0, 1.14, 0), Vector3(0.44, 0.62, 0.26), Color.WHITE, true)                      # coat
	_box(st, at + Vector3(0, 0.90, 0), Vector3(0.46, 0.07, 0.28), LEATHER)                                # belt
	_box(st, at + Vector3(0, 1.12, 0.20), Vector3(0.32, 0.34, 0.14), Color(0.30, 0.24, 0.17))             # pack
	_box(st, at + Vector3(0, 1.33, 0.20), Vector3(0.40, 0.10, 0.16), Color(0.42, 0.42, 0.40))             # rolled coat
	_head(st, at + Vector3(0, 1.45, 0), side)
	if pose == "fire":
		# the rifle levelled, both arms forward
		_box(st, at + Vector3(-0.20, 1.30, -0.22), Vector3(0.11, 0.12, 0.50), Color.WHITE, true)
		_box(st, at + Vector3(0.20, 1.30, -0.16), Vector3(0.11, 0.12, 0.40), Color.WHITE, true)
		_box(st, at + Vector3(0.10, 1.36, -0.45), Vector3(0.06, 0.07, 1.25), WOOD)
		_box(st, at + Vector3(0.10, 1.36, -1.28), Vector3(0.02, 0.02, 0.42), STEEL)
	else:
		# arms at the side, the rifle at the slope on the right shoulder, bayonet fixed
		_box(st, at + Vector3(-0.28, 1.12, 0.0), Vector3(0.11, 0.56, 0.13), Color.WHITE, true, step * 0.6)
		_box(st, at + Vector3(0.28, 1.16, -0.04), Vector3(0.11, 0.46, 0.13), Color.WHITE, true, 0.25)
		_box(st, at + Vector3(0.27, 1.45, -0.02), Vector3(0.06, 1.30, 0.06), WOOD, false, 0.14)
		_box(st, at + Vector3(0.27, 2.30, -0.20), Vector3(0.02, 0.42, 0.02), STEEL, false, 0.14)


static func _horse(st: SurfaceTool, at: Vector3, pose: String, hide: Color) -> void:
	var step := 0.0
	if pose == "walk_a":
		step = 0.28
	elif pose == "walk_b":
		step = -0.28
	_box(st, at + Vector3(0, 1.22, 0), Vector3(0.52, 0.58, 1.65), hide)                                   # barrel
	for sx in [-1.0, 1.0]:
		# the legs of a walk go in diagonal pairs
		_box(st, at + Vector3(0.17 * sx, 0.47, -0.66), Vector3(0.13, 0.94, 0.15), hide.darkened(0.25), false, step * sx)
		_box(st, at + Vector3(0.17 * sx, 0.47, 0.70), Vector3(0.14, 0.94, 0.17), hide.darkened(0.25), false, -step * sx)
	_box(st, at + Vector3(0, 1.72, -0.92), Vector3(0.26, 0.82, 0.36), hide, false, 0.45)                  # neck
	_box(st, at + Vector3(0, 2.08, -1.38), Vector3(0.22, 0.26, 0.52), hide.darkened(0.1))                 # head
	_box(st, at + Vector3(0, 2.02, -0.98), Vector3(0.06, 0.50, 0.30), Color(0.10, 0.08, 0.07), false, 0.45)   # mane
	_box(st, at + Vector3(0, 1.05, 0.92), Vector3(0.10, 0.70, 0.10), Color(0.10, 0.08, 0.07), false, -0.3)    # tail


static func _rider(st: SurfaceTool, at: Vector3, side: String, armed: bool) -> void:
	var legs := _trousers(side)
	_box(st, at + Vector3(0, 1.42, 0.05), Vector3(0.62, 0.10, 0.60), LEATHER)                             # saddle and cloth
	for sx in [-1.0, 1.0]:
		_box(st, at + Vector3(0.30 * sx, 1.15, 0.0), Vector3(0.13, 0.70, 0.18), legs, false, 0.15)
		_box(st, at + Vector3(0.30 * sx, 0.80, -0.10), Vector3(0.13, 0.12, 0.26), LEATHER)
	_box(st, at + Vector3(0, 1.80, 0.05), Vector3(0.44, 0.62, 0.26), Color.WHITE, true)
	_box(st, at + Vector3(-0.27, 1.80, -0.06), Vector3(0.11, 0.50, 0.13), Color.WHITE, true, 0.3)
	_head(st, at + Vector3(0, 2.11, 0.05), side)
	if armed:
		_box(st, at + Vector3(0.27, 1.84, 0.0), Vector3(0.11, 0.44, 0.13), Color.WHITE, true)
		_box(st, at + Vector3(0.30, 2.35, -0.05), Vector3(0.03, 0.95, 0.05), STEEL, false, 0.08)          # sabre at the carry
	else:
		_box(st, at + Vector3(0.27, 1.80, -0.06), Vector3(0.11, 0.50, 0.13), Color.WHITE, true, 0.3)


static func _horseman(st: SurfaceTool, side: String, pose: String) -> void:
	_horse(st, Vector3.ZERO, pose, Color(0.36, 0.25, 0.17))
	_rider(st, Vector3.ZERO, side, true)


## A wheel, as eight spokes' worth of rim: two crossed slabs and a hub.
static func _wheel(st: SurfaceTool, at: Vector3) -> void:
	_box(st, at, Vector3(0.09, 1.40, 0.16), GUN_WOOD)
	_box(st, at, Vector3(0.09, 0.16, 1.40), GUN_WOOD)
	_box(st, at, Vector3(0.08, 1.02, 1.02), GUN_WOOD.darkened(0.15))
	_box(st, at, Vector3(0.16, 0.22, 0.22), STEEL.darkened(0.4))


static func _piece(st: SurfaceTool, at: Vector3, muzzle_back: bool) -> void:
	var dir := 1.0 if muzzle_back else -1.0
	_box(st, at + Vector3(0, 1.0, 0.5 * dir), Vector3(0.20, 0.20, 1.9), BRONZE)                          # barrel
	_box(st, at + Vector3(0, 1.0, 1.5 * dir), Vector3(0.24, 0.24, 0.14), BRONZE.darkened(0.2))            # muzzle swell
	for sx in [-1.0, 1.0]:
		_wheel(st, at + Vector3(0.78 * sx, 0.70, 0))
	_box(st, at + Vector3(0, 0.75, 0), Vector3(1.5, 0.12, 0.12), GUN_WOOD)                                # axle


static func _gun(st: SurfaceTool, side: String) -> void:
	_piece(st, Vector3.ZERO, false)
	_box(st, Vector3(0, 0.55, 0.9), Vector3(0.24, 0.2, 2.2), GUN_WOOD, false, -1.6)                       # trail on the ground
	# the detachment: two at the wheels, one with the rammer, one at the trail, one behind
	_soldier(st, Vector3(-1.45, 0, 0.6), side, "stand")
	_soldier(st, Vector3(1.45, 0, 0.6), side, "stand")
	_soldier(st, Vector3(-1.2, 0, -0.9), side, "march_a")
	_box(st, Vector3(-0.95, 1.2, -1.3), Vector3(0.05, 0.05, 2.0), WOOD)                                   # rammer
	_soldier(st, Vector3(0.9, 0, 2.6), side, "stand")
	_box(st, Vector3(-1.6, 0.35, 3.2), Vector3(0.7, 0.7, 0.9), GUN_WOOD.darkened(0.1))                    # ammunition chest


## A gun on the move: three pairs of horses with a driver on each near horse, the limber, and
## the gun hooked on behind with its muzzle to the rear.
static func _limbered(st: SurfaceTool, side: String) -> void:
	for pair in 3:
		var z := -7.6 + pair * 2.4
		_horse(st, Vector3(-0.45, 0, z), "walk_a" if pair % 2 == 0 else "walk_b", Color(0.36, 0.25, 0.17))
		_rider(st, Vector3(-0.45, 0, z), side, false)
		_horse(st, Vector3(0.45, 0, z), "walk_b" if pair % 2 == 0 else "walk_a", Color(0.28, 0.20, 0.14))
	_box(st, Vector3(0, 0.95, -0.9), Vector3(1.1, 0.5, 0.8), GUN_WOOD)                                    # limber chest
	_box(st, Vector3(0, 0.75, -0.9), Vector3(1.5, 0.12, 0.12), GUN_WOOD)
	_box(st, Vector3(0, 0.8, -2.2), Vector3(0.1, 0.1, 2.0), GUN_WOOD)                                     # pole
	for sx in [-1.0, 1.0]:
		_wheel(st, Vector3(0.78 * sx, 0.70, -0.9))
	_piece(st, Vector3(0, 0, 1.9), true)
	_box(st, Vector3(0, 0.85, 0.6), Vector3(0.24, 0.2, 2.2), GUN_WOOD)                                    # trail, up on the limber hook


static func _flag(st: SurfaceTool) -> void:
	_box(st, Vector3(0, 2.2, 0), Vector3(0.08, 4.4, 0.08), Color(0.25, 0.2, 0.15))
	_box(st, Vector3(0, 4.46, 0), Vector3(0.10, 0.16, 0.10), Color(0.80, 0.66, 0.25))                     # finial
	_box(st, Vector3(0.75, 3.7, 0), Vector3(1.4, 1.3, 0.05), Color.WHITE, true)
	_box(st, Vector3(0.75, 3.7, 0), Vector3(0.5, 0.5, 0.07), Color(0.08, 0.08, 0.08))                     # the device, as a dark square
