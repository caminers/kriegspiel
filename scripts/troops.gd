extends Node3D
## A unit shown as figures in formation: battalions of foot, squadrons of horse, guns in line,
## with a colour at the head, powder smoke along a firing front and the flash of the guns.
##
## Display only. One figure stands for MEN_PER_FIGURE men (so a battalion is a few dozen figures,
## not a thousand), and the figures are several times larger than life, as on a wargame table,
## or they could not be seen at the distances a battle is watched from. Uniforms are the side's
## counter colour, not researched dress.

const Terrain := preload("res://scripts/terrain.gd")
const SHADER := preload("res://assets/figure.gdshader")
const MEN_PER_FIGURE := {"infantry": 15.0, "cavalry": 8.0, "hq": 25.0}
const MAX_FIGURES := 420
const FIGURE_SIZE := 4.0            # times life size
const SEEN_WITHIN := 90.0           # figures further than 9 km from the camera are not drawn
const SMOKE_COLOUR := Color(0.93, 0.93, 0.90)

static var _meshes := {}
static var _materials := {}
static var _puff: Texture2D
static var _smoke_mat: StandardMaterial3D
static var _flash_mat: StandardMaterial3D

var unit = null                     # the counter this stands for
var terrain: Terrain
var figures: MultiMeshInstance3D
var flag: MeshInstance3D
var smoke: GPUParticles3D
var flash: GPUParticles3D
var _layout_key := ""


func setup(p_unit, p_terrain: Terrain) -> void:
	unit = p_unit
	terrain = p_terrain
	figures = MultiMeshInstance3D.new()
	figures.material_override = _material(Color(0, 0, 0, 0))
	figures.visibility_range_end = SEEN_WITHIN
	figures.multimesh = MultiMesh.new()
	figures.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	figures.multimesh.use_colors = true
	figures.multimesh.use_custom_data = true
	figures.multimesh.mesh = _mesh(_figure_kind())
	figures.custom_aabb = AABB(Vector3(-0.6, -1.0, -0.6), Vector3(1.2, 30.0, 1.2))
	add_child(figures)
	flag = MeshInstance3D.new()
	flag.mesh = _mesh("flag")
	var cloth: Color = unit.fill
	cloth.a = 1.0
	flag.material_override = _material(cloth)
	flag.visibility_range_end = SEEN_WITHIN
	flag.custom_aabb = AABB(Vector3(-1, -1, -1), Vector3(2, 30, 2))
	add_child(flag)


func _figure_kind() -> String:
	if unit.kind == "artillery":
		return "gun"
	return "horseman" if unit.kind in ["cavalry", "hq"] else "soldier"


# --------------------------------------------------------------- per frame ----

## Puts the body of figures where the unit stands. Cheap: called every time the unit moves.
func place() -> void:
	var yaw := -deg_to_rad(unit.bearing)
	var deep: float = maxf(unit.depth, 0.12)
	figures.transform = Transform3D(Basis(Vector3.UP, yaw).scaled_local(Vector3(unit.frontage, 1.0, deep)),
		Vector3(unit.center.x, 0.0, unit.center.y))
	var head: Vector2 = unit.from_uv(0.0, deep * 0.5 + 0.06)
	flag.transform = Transform3D(Basis(Vector3.UP, yaw), Vector3(head.x, 0.0, head.y))
	for p in [smoke, flash]:
		if p != null:
			var front: Vector2 = unit.from_uv(0.0, deep * 0.5 + 0.08)
			p.transform = Transform3D(Basis(Vector3.UP, yaw), terrain.point(front.x, front.y, 0.04 * terrain.object_scale()))


## Called when the unit's state changes: strength, shape, firing.
func refresh() -> void:
	_lay_out()
	place()
	var firing_small: bool = unit.firing and unit.kind == "infantry" and unit.men > 0
	var firing_guns: bool = unit.firing and unit.guns > 0
	if (firing_small or firing_guns) and smoke == null:
		_make_smoke()
		place()
	if smoke != null:
		smoke.emitting = firing_small or firing_guns
		var box: ParticleProcessMaterial = smoke.process_material
		box.emission_box_extents = Vector3(unit.frontage * 0.5, 0.02, 0.04)
		smoke.amount_ratio = clampf(unit.frontage / 8.0, 0.15, 1.0) * (1.0 if firing_guns else 0.7)
		flash.emitting = firing_guns
		(flash.process_material as ParticleProcessMaterial).emission_box_extents = Vector3(unit.frontage * 0.5, 0.01, 0.01)


func set_exaggeration() -> void:
	for key in _materials:
		var m: ShaderMaterial = _materials[key]
		m.set_shader_parameter("k", terrain.exaggeration / Terrain.M_PER_UNIT)
		m.set_shader_parameter("tall", terrain.object_scale())
	place()


# ------------------------------------------------------------------ layout ----

## Where each figure stands, in the unit's own frame (-0.5..0.5 across the front and in depth).
## A brigade stands as its battalions, where the scenario gives their places.
func _lay_out() -> void:
	var mm := figures.multimesh
	var want := 0
	if unit.kind == "artillery":
		want = clampi(unit.guns, 1, 96)
	else:
		want = clampi(int(ceil(unit.men / float(MEN_PER_FIGURE[unit.kind]))), 1, MAX_FIGURES)
	if unit.kind == "hq":
		want = mini(want, 6)
	var shape := snappedf(log(maxf(unit.frontage, 0.05) / maxf(unit.depth, 0.05)), 0.3)
	var full := clampi(int(ceil(maxi(unit.men_start, unit.men) / float(MEN_PER_FIGURE.get(unit.kind, 20.0)))), want, MAX_FIGURES)
	if unit.kind == "artillery":
		full = want
	var key := "%d|%.1f" % [full, shape]
	if key != _layout_key:
		_layout_key = key
		var spots := _spots(full)
		mm.instance_count = spots.size()
		var cloth: Color = unit.fill
		for i in spots.size():
			mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(spots[i].x, 0.0, -spots[i].y)))
			var v := 0.9 + 0.2 * fposmod(sin(float(i) * 12.9898 + float(unit.uid)) * 43758.5453, 1.0)
			mm.set_instance_color(i, Color.WHITE)
			mm.set_instance_custom_data(i, Color(cloth.r * v, cloth.g * v, cloth.b * v, 1.0))
	# the fallen leave gaps all through the ranks, so every n-th figure goes rather than the rear rank
	mm.visible_instance_count = mini(want, mm.instance_count)


func _spots(count: int) -> PackedVector2Array:
	var blocks: Array = []                          # [centre u, centre v, width, depth] in the unit's frame
	var layout: Array = unit.info.get("battalion_layout", [])
	var foot: Array = unit.info.get("battalion_footprint_m", [0, 0])
	var f_m: float = float(unit.info.get("frontage_m", 0.0))
	var d_m: float = float(unit.info.get("depth_m", 0.0))
	if unit.kind == "infantry" and layout.size() > 1 and f_m > 0.0 and d_m > 0.0 and float(foot[0]) > 0.0:
		for at in layout:
			blocks.append([float(at[0]) / f_m, float(at[1]) / d_m, float(foot[0]) / f_m, float(foot[1]) / d_m])
	else:
		blocks.append([0.0, 0.0, 0.94, 0.9])
	var out := PackedVector2Array()
	var aspect: float = maxf(unit.frontage, 0.05) / maxf(unit.depth, 0.12)
	var index := 0
	for b in blocks.size():
		var share := count / blocks.size() + (1 if b < count % blocks.size() else 0)
		if share == 0:
			continue
		var block: Array = blocks[b]
		var ranks := clampi(int(round(sqrt(share / maxf(aspect * block[2] / maxf(block[3], 0.01), 0.01)))), 1, share)
		if unit.kind == "artillery":
			ranks = 1
		var files := int(ceil(float(share) / ranks))
		# ranks are filled from the front, so a short rear rank is the last one
		for i in share:
			var rank := i / files
			var file := i % files
			var in_rank := mini(files, share - rank * files)
			var u := (float(file) + 0.5) / in_rank - 0.5
			var v := 0.5 - (float(rank) + 0.5) / ranks
			var wob := Vector2(sin(index * 7.3 + unit.uid), cos(index * 5.1 + unit.uid)) * 0.12
			out.append(Vector2(block[0] + (u + wob.x / files) * block[2], block[1] + (v + wob.y / ranks) * block[3]))
			index += 1
	# interleave, so that thinning the count thins every battalion alike
	if blocks.size() > 1:
		var mixed := PackedVector2Array()
		var per := int(ceil(float(out.size()) / blocks.size()))
		for i in per:
			for b in blocks.size():
				var j := b * (count / blocks.size()) + mini(b, count % blocks.size()) + i
				var end := (b + 1) * (count / blocks.size()) + mini(b + 1, count % blocks.size())
				if j < end:
					mixed.append(out[j])
		return mixed
	return out


# ------------------------------------------------------------------- smoke ----

func _make_smoke() -> void:
	if _puff == null:
		var grad := Gradient.new()
		grad.set_color(0, Color(1, 1, 1, 1))
		grad.set_color(1, Color(1, 1, 1, 0))
		grad.add_point(0.45, Color(1, 1, 1, 0.55))
		var tex := GradientTexture2D.new()
		tex.gradient = grad
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(0.5, 0.5)
		tex.fill_to = Vector2(1.0, 0.5)
		tex.width = 64
		tex.height = 64
		_puff = tex
		_smoke_mat = StandardMaterial3D.new()
		_smoke_mat.albedo_texture = _puff
		_smoke_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_smoke_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_smoke_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		_smoke_mat.vertex_color_use_as_albedo = true
		_smoke_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_flash_mat = _smoke_mat.duplicate()
		_flash_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	smoke = _particles(_smoke_mat, 90, 14.0)
	var pm: ParticleProcessMaterial = smoke.process_material
	pm.direction = Vector3(0.0, 0.25, -1.0)          # thrown forward from the muzzles, then it hangs and drifts
	pm.spread = 20.0
	pm.initial_velocity_min = 0.03
	pm.initial_velocity_max = 0.12
	pm.gravity = Vector3(0.012, 0.012, 0.004)        # a light air carrying it off and up
	pm.damping_min = 0.02
	pm.damping_max = 0.05
	pm.scale_min = 0.15
	pm.scale_max = 0.35
	var grow := Curve.new()
	grow.add_point(Vector2(0.0, 0.35))
	grow.add_point(Vector2(1.0, 1.0))
	var grow_tex := CurveTexture.new()
	grow_tex.curve = grow
	pm.scale_curve = grow_tex
	var fade := Gradient.new()
	fade.set_color(0, Color(SMOKE_COLOUR, 0.0))
	fade.add_point(0.08, Color(SMOKE_COLOUR, 0.32))
	fade.set_color(fade.get_point_count() - 1, Color(SMOKE_COLOUR, 0.0))
	var fade_tex := GradientTexture1D.new()
	fade_tex.gradient = fade
	pm.color_ramp = fade_tex
	flash = _particles(_flash_mat, 6, 0.22, 0.07)
	var fm: ParticleProcessMaterial = flash.process_material
	fm.direction = Vector3(0.0, 0.0, -1.0)
	fm.spread = 4.0
	fm.initial_velocity_min = 0.3
	fm.initial_velocity_max = 0.6
	fm.gravity = Vector3.ZERO
	fm.scale_min = 0.7
	fm.scale_max = 1.3
	fm.color = Color(1.0, 0.72, 0.3, 0.5)
	flash.randomness = 1.0


func _particles(mat: Material, amount: int, life: float, quad_size: float = 1.0) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.emitting = false
	p.local_coords = false
	p.visibility_aabb = AABB(Vector3(-12, -3, -12), Vector3(24, 10, 24))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	p.process_material = pm
	var quad := QuadMesh.new()
	quad.size = Vector2(quad_size, quad_size)
	quad.material = mat
	p.draw_pass_1 = quad
	add_child(p)
	return p


# ------------------------------------------------------------------ meshes ----

func _material(coat: Color) -> ShaderMaterial:
	var key := coat.to_html()
	if not _materials.has(key):
		var m := ShaderMaterial.new()
		m.shader = SHADER
		for p in ["height_tex", "map_size", "cell", "base_m"]:
			m.set_shader_parameter(p, terrain.material.get_shader_parameter(p))
		m.set_shader_parameter("k", terrain.exaggeration / Terrain.M_PER_UNIT)
		m.set_shader_parameter("tall", terrain.object_scale())
		m.set_shader_parameter("size", FIGURE_SIZE)
		m.set_shader_parameter("coat", coat)
		_materials[key] = m
	return _materials[key]


static func _mesh(kind: String) -> ArrayMesh:
	if not _meshes.has(kind):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		match kind:
			"soldier":
				_soldier(st, Vector3.ZERO)
			"horseman":
				_horseman(st)
			"gun":
				_gun(st)
			"flag":
				_flag(st)
		st.generate_normals()
		_meshes[kind] = st.commit()
	return _meshes[kind]


## A box from its centre and size, in metres; the model faces -Z. Alpha 0 = takes the unit's colour.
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
				# lean tips the top of the box forward (a sloped musket, a horse's neck)
				corners.append((c + Vector3(dx * h.x, dy * h.y, dz * h.z - lean * (dy * h.y))) * m)
	for f in [[0, 1, 5, 4], [3, 2, 6, 7], [2, 0, 4, 6], [1, 3, 7, 5], [4, 5, 7, 6]]:      # four sides and the top
		for n in [0, 1, 2, 0, 2, 3]:
			st.add_vertex(corners[f[n]])


static func _soldier(st: SurfaceTool, at: Vector3) -> void:
	_box(st, at + Vector3(0, 0.42, 0), Vector3(0.36, 0.84, 0.26), Color(0.20, 0.20, 0.23))            # legs
	_box(st, at + Vector3(0, 1.14, 0), Vector3(0.46, 0.62, 0.30), Color.WHITE, true)                  # coat
	_box(st, at + Vector3(0, 1.56, 0), Vector3(0.22, 0.22, 0.22), Color(0.84, 0.66, 0.54))            # face
	_box(st, at + Vector3(0, 1.74, 0), Vector3(0.26, 0.16, 0.26), Color(0.12, 0.12, 0.13))            # helmet or shako
	_box(st, at + Vector3(0.27, 1.35, -0.05), Vector3(0.06, 1.5, 0.06), Color(0.30, 0.22, 0.15), false, 0.12)   # musket at the slope
	_box(st, at + Vector3(0, 1.1, 0.2), Vector3(0.34, 0.36, 0.14), Color(0.28, 0.22, 0.16))           # pack


static func _horseman(st: SurfaceTool) -> void:
	var hide := Color(0.36, 0.25, 0.17)
	_box(st, Vector3(0, 1.25, 0), Vector3(0.55, 0.6, 1.7), hide)                                      # body
	_box(st, Vector3(0, 0.48, -0.65), Vector3(0.4, 0.96, 0.22), hide.darkened(0.2))                   # fore legs
	_box(st, Vector3(0, 0.48, 0.68), Vector3(0.4, 0.96, 0.24), hide.darkened(0.2))                    # hind legs
	_box(st, Vector3(0, 1.75, -0.95), Vector3(0.3, 0.8, 0.36), hide, false, 0.45)                     # neck
	_box(st, Vector3(0, 2.1, -1.38), Vector3(0.24, 0.26, 0.5), hide.darkened(0.1))                    # head
	_box(st, Vector3(0, 1.95, 0.05), Vector3(0.44, 0.75, 0.3), Color.WHITE, true)                     # rider's coat
	_box(st, Vector3(0, 2.44, 0.05), Vector3(0.22, 0.22, 0.22), Color(0.84, 0.66, 0.54))
	_box(st, Vector3(0, 2.62, 0.05), Vector3(0.26, 0.16, 0.26), Color(0.12, 0.12, 0.13))


static func _gun(st: SurfaceTool) -> void:
	var wood := Color(0.34, 0.36, 0.30)
	_box(st, Vector3(0, 1.0, -0.5), Vector3(0.22, 0.22, 1.9), Color(0.42, 0.36, 0.22))                # barrel
	_box(st, Vector3(0, 0.55, 0.9), Vector3(0.24, 0.2, 2.2), wood, false, -1.6)                       # trail
	for side in [-1.0, 1.0]:
		_box(st, Vector3(0.78 * side, 0.7, 0), Vector3(0.1, 1.4, 1.0), wood)                           # wheels, as slabs
		_box(st, Vector3(0.78 * side, 0.7, 0), Vector3(0.1, 1.0, 1.4), wood)
	_box(st, Vector3(0, 0.75, 0), Vector3(1.5, 0.12, 0.12), wood)                                     # axle
	_soldier(st, Vector3(-1.5, 0, 0.9))
	_soldier(st, Vector3(1.5, 0, 0.9))
	_soldier(st, Vector3(-0.9, 0, 2.6))


## A colour on its staff, twice the height of a man.
static func _flag(st: SurfaceTool) -> void:
	_box(st, Vector3(0, 2.2, 0), Vector3(0.08, 4.4, 0.08), Color(0.25, 0.2, 0.15))
	_box(st, Vector3(0.75, 3.7, 0), Vector3(1.4, 1.3, 0.05), Color.WHITE, true)
	_box(st, Vector3(0.75, 3.7, 0), Vector3(0.5, 0.5, 0.07), Color(0.08, 0.08, 0.08))                  # the device, as a dark square
