extends RefCounted
## The trees of the 3D view: a trunk and a crown of cards painted with leaves or fir branches
## (assets/leaves.png), in two finenesses. Far off the plain solid trees of scenery.gd stand in.
## One unit high and wide, like those. Generic trees, not a record of any wood's.

const SHADER := preload("res://assets/tree.gdshader")
const LEAVES := "res://assets/leaves.png"
const BROAD := Color(0.24, 0.31, 0.10)
const FIR := Color(0.10, 0.165, 0.085)
const BARK := Color(0.21, 0.165, 0.12)

static var _material: ShaderMaterial


static func material(leaves: Texture2D) -> ShaderMaterial:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = SHADER
	var picture := leaves.get_image()
	if picture != null and not picture.has_mipmaps():      # smaller copies for trees further off
		picture.generate_mipmaps()
		leaves = ImageTexture.create_from_image(picture)
	_material.set_shader_parameter("leaves", leaves)
	return _material


## A card: centre, two half-axes, the way its light falls, its shade, and which half of the picture.
static func _card(st: SurfaceTool, c: Vector3, a: Vector3, b: Vector3, n: Vector3, colour: Color, half: float) -> void:
	var p := [c - a + b, c + a + b, c + a - b, c - a - b]
	var uv := [Vector2(half, 0), Vector2(half + 0.5, 0), Vector2(half + 0.5, 1), Vector2(half, 1)]
	for i in [0, 1, 2, 0, 2, 3]:
		st.set_color(colour)
		st.set_normal(n)
		st.set_uv(uv[i])
		st.add_vertex(p[i])


## Bark is marked by a vertex alpha of 0, so that the picture of leaves is not laid on it.
static func _limb(st: SurfaceTool, from: Vector3, to: Vector3, r0: float, r1: float, sides: int) -> void:
	var d := (to - from).normalized()
	var s := d.cross(Vector3(0.3, 0.1, 0.9)).normalized()
	var t := d.cross(s)
	for i in sides:
		var u0 := s * cos(TAU * i / sides) + t * sin(TAU * i / sides)
		var u1 := s * cos(TAU * (i + 1) / sides) + t * sin(TAU * (i + 1) / sides)
		var q := [[from + u0 * r0, u0], [from + u1 * r0, u1], [to + u1 * r1, u1], [to + u0 * r1, u0]]
		for j in [0, 1, 2, 0, 2, 3]:
			st.set_color(Color(BARK.r, BARK.g, BARK.b, 0.0))
			st.set_normal(q[j][1])
			st.set_uv(Vector2.ZERO)
			st.add_vertex(q[j][0])


static func _on_ball(rng: RandomNumberGenerator) -> Vector3:
	var y := rng.randf_range(-0.75, 1.0)
	var a := rng.randf() * TAU
	var r := sqrt(1.0 - y * y)
	return Vector3(cos(a) * r, y, sin(a) * r)


static func broad(seed_value: int, fine: bool) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_limb(st, Vector3(0, -0.2, 0), Vector3(0, 0.45, 0), 0.035, 0.02, 5 if fine else 3)
	# the crown: a middle mass and others about it, so that it has hollows and shade in it
	var masses: Array = [[Vector3(0, 0.52, 0), 0.32, 0.27]]
	for i in 8:
		var a := i * 2.4 + rng.randf_range(-0.4, 0.4)
		var h := rng.randf_range(0.34, 0.84)
		var r := 0.29 * pow(sin(PI * minf(1.0, (h - 0.12) / 0.88)), 0.6)
		masses.append([Vector3(cos(a) * r, h, sin(a) * r), rng.randf_range(0.14, 0.20), rng.randf_range(0.10, 0.14)])
	for m in masses:
		var at: Vector3 = m[0]
		if fine and at.x != 0.0:
			_limb(st, Vector3(0, at.y * 0.55, 0), at, 0.012, 0.004, 3)
		var count := int((46.0 if at.x == 0.0 else 17.0) * (1.0 if fine else 0.36))
		var wide := 0.088 if fine else 0.145
		for i in count:
			var o := _on_ball(rng)
			var p := at + o * Vector3(m[1], m[2], m[1]) * rng.randf_range(0.70, 1.0)
			var face := (o + _on_ball(rng) * 0.9).normalized()
			var side := face.cross(Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1))).normalized()
			var g := rng.randf_range(0.8, 1.2) * wide
			var shade := clampf(0.42 + 0.34 * o.y + 0.50 * p.y, 0.30, 1.12)
			var lit := (o + (p - Vector3(0, 0.45, 0)) * 1.5 + Vector3.UP * 0.25).normalized()
			_card(st, p, side * g, face.cross(side) * g, lit, Color(BROAD.r * shade, BROAD.g * shade, BROAD.b * shade, 1.0), 0.0)
	return st.commit()


static func fir(seed_value: int, fine: bool) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_limb(st, Vector3(0, -0.2, 0), Vector3(0, 0.97, 0), 0.028, 0.003, 4 if fine else 3)
	var tiers := 13 if fine else 7
	for t in tiers:
		var h := lerpf(0.12, 0.95, t / float(tiers - 1))
		var reach := 0.40 * pow(1.04 - h, 0.85)
		var arms := maxi(4, int((9.0 if fine else 6.0) * (1.15 - h)))
		var turn := rng.randf() * TAU
		for i in arms:
			var a := turn + TAU * i / arms + rng.randf_range(-0.2, 0.2)
			var out := (Vector3(cos(a), -0.32, sin(a))).normalized()
			var flat := Vector3(-sin(a), rng.randf_range(-0.25, 0.25), cos(a)).normalized()
			var far := reach * rng.randf_range(0.85, 1.12) * 0.5
			var shade := rng.randf_range(0.62, 0.92) + 0.25 * h
			_card(st, Vector3(0, h, 0) + out * far, flat * far * (0.80 if fine else 1.05), out * far,
				(Vector3(cos(a), 0.9, sin(a))).normalized(), Color(FIR.r * shade, FIR.g * shade, FIR.b * shade, 1.0), 0.5)
	return st.commit()
