extends MultiMeshInstance3D
## Grass and standing corn close to: a square of tufts that follows the point looked at.
## Display only. The crops of 3 July stood high (research/corn-and-smoke-1866.md); which field
## bore corn and which was meadow is read from the ground picture's seeded pattern, so it is
## no more surveyed than that picture is.

const Terrain := preload("res://scripts/terrain.gd")
const SHADER := preload("res://assets/grass.gdshader")
const BLADES := 7

## Two of these are made: the fine one close to (grass and corn), and a coarse one of corn
## alone that carries the standing crop out over whole fields at middle distance.
var side := 150                     # tufts along a side of the square
var shown_below := 6.0              # only when the view is narrower than this
var reach := 1.2                    # side of the square as a share of the view's width
var least := 2.0
var most := 5.0
var tuft := 2.5                     # times life size
var corn_only := false

var terrain: Terrain
var mat: ShaderMaterial


func setup(p_terrain: Terrain, ground: Texture2D) -> void:
	terrain = p_terrain
	mat = ShaderMaterial.new()
	mat.shader = SHADER
	for p in ["height_tex", "map_size", "cell", "base_m"]:
		mat.set_shader_parameter(p, terrain.material.get_shader_parameter(p))
	mat.set_shader_parameter("ground_tex", ground)
	mat.set_shader_parameter("size", tuft)
	mat.set_shader_parameter("corn_only", corn_only)
	material_override = mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-10, -50, -10), Vector3(300, 100, 260))
	var rng := RandomNumberGenerator.new()
	rng.seed = 1866
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _tuft(rng)
	mm.instance_count = side * side
	for i in side:
		for j in side:
			var slot := Vector2(i + rng.randf(), j + rng.randf()) / side
			var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.7, 1.3))
			mm.set_instance_transform(i * side + j, Transform3D(b, Vector3(slot.x, 0.0, slot.y)))
	multimesh = mm
	set_exaggeration()


## A tuft: a few blades leaning out from one root. Vertex alpha runs from 0 at the root to 1
## at the tip, red carries a little difference between blades.
func _tuft(rng: RandomNumberGenerator) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var m := 0.01
	for b in BLADES:
		var a := TAU * b / BLADES + rng.randf_range(-0.3, 0.3)
		var out := Vector3(cos(a), 0.0, sin(a))
		var across := Vector3(-sin(a), 0.0, cos(a))
		var root := out * 0.10
		var tip := out * rng.randf_range(0.25, 0.55) + Vector3.UP * rng.randf_range(0.75, 1.1)
		var shade := rng.randf()
		st.set_color(Color(shade, 0, 0, 0.0))
		st.add_vertex((root - across * 0.16) * m)
		st.add_vertex((root + across * 0.16) * m)
		st.set_color(Color(shade, 0, 0, 1.0))
		st.add_vertex(tip * m)
	return st.commit()


func set_exaggeration() -> void:
	mat.set_shader_parameter("k", terrain.exaggeration / Terrain.M_PER_UNIT)
	mat.set_shader_parameter("tall", terrain.object_scale())


## Called when the view changes: where it looks, how wide it is, whether grass is wanted.
func follow(at: Vector2, view_size: float, wanted: bool, wet: float) -> void:
	visible = wanted and view_size <= shown_below
	if not visible:
		return
	mat.set_shader_parameter("centre", at)
	mat.set_shader_parameter("extent", clampf(view_size * reach, least, most))
	mat.set_shader_parameter("wet", wet)
