extends Node3D
## The standing crop and the grass of the meadows, close to and out over whole fields.
## Display only. The crops of 3 July stood high (research/corn-and-smoke-1866.md); which field
## bore corn and which was meadow is read from the ground picture's seeded pattern, so it is
## no more surveyed than that picture is. Nothing grows on roads, in houses or in woods.
##
## The country round the point looked at is laid with square tiles of tufts. A tile near the eye
## has every tuft; further off it has a quarter of them, then a sixteenth, each broader, so that
## a field stays covered for the same work. Tiles out of sight cost nothing.

const Terrain := preload("res://scripts/terrain.gd")
const SHADER := preload("res://assets/grass.gdshader")
const TILE := 2.0                   # side of a tile, world units
const SIDE := 100                   # tufts along a side of a tile seen close to
const LEVELS := [[1, 7, 1.1], [4, 5, 2.0], [16, 4, 3.6]]    # one tuft in so many, its blades, its breadth
const NEAR := [4.5, 10.0]           # distance from the eye at which the next level takes over
const SHOWN_BELOW := 12.0           # only when the view is narrower than this
const FADES_FROM := 8.5             # and sinking into the ground from here
const REACH := 4.2                  # how far out it grows, as a share of the view's width
const LEAST := 7.0
const MOST := 30.0
const BARE_PX := 0.05               # world units to a texel of the picture of bare ground

var terrain: Terrain
var mat: ShaderMaterial
var _levels: Array = []
var _tiles: Array = []              # MeshInstance3Ds, used again as the view moves
var _laid := Vector4.INF            # what the tiles were last laid for


func setup(p_terrain: Terrain, ground: Texture2D, bare: Texture2D) -> void:
	terrain = p_terrain
	mat = ShaderMaterial.new()
	mat.shader = SHADER
	for p in ["height_tex", "map_size", "cell", "base_m"]:
		mat.set_shader_parameter(p, terrain.material.get_shader_parameter(p))
	mat.set_shader_parameter("ground_tex", ground)
	mat.set_shader_parameter("bare_tex", bare)
	_grow()
	set_exaggeration()


## The tiles. A corner carries its blade's lean from the root (x, z) and height up it (y), the
## root's place in the tile (UV), a chance number for the tuft (UV2.x), and in its colour the
## blade's shade (red) and how far up the blade it is (alpha).
func _grow() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1866
	var count := SIDE * SIDE
	var roots := PackedVector2Array()
	for i in SIDE:
		for j in SIDE:
			roots.append((Vector2(i + rng.randf(), j + rng.randf()) / SIDE - Vector2(0.5, 0.5)) * TILE)
	for i in range(count - 1, 0, -1):                # shuffled, so that any first part covers the tile
		var j := rng.randi_range(0, i)
		var r := roots[i]
		roots[i] = roots[j]
		roots[j] = r
	for level in LEVELS:
		var tufts := count / int(level[0])
		var blades: int = level[1]
		var broad: float = level[2]
		var corners := tufts * blades * 3
		var at := PackedVector3Array()
		var up := PackedVector3Array()
		var col := PackedColorArray()
		var uv := PackedVector2Array()
		var uv2 := PackedVector2Array()
		at.resize(corners)
		up.resize(corners)
		up.fill(Vector3.UP)
		col.resize(corners)
		uv.resize(corners)
		uv2.resize(corners)
		var n := 0
		for t in tufts:
			var chance := Vector2(rng.randf(), 0.0)
			var turn := rng.randf() * TAU
			for b in blades:
				var a := turn + TAU * b / blades + rng.randf_range(-0.4, 0.4)
				var out := Vector3(cos(a), 0.0, sin(a))
				var across := Vector3(-sin(a), 0.0, cos(a)) * 0.0026 * sqrt(broad)
				var root := out * rng.randf_range(0.001, 0.007) * broad
				var tip := out * rng.randf_range(0.004, 0.013) * broad + Vector3.UP * rng.randf_range(0.65, 1.1)
				var shade := rng.randf()
				at[n] = root - across
				at[n + 1] = root + across
				at[n + 2] = tip
				col[n] = Color(shade, 0, 0, 0)
				col[n + 1] = Color(shade, 0, 0, 0)
				col[n + 2] = Color(shade, 0, 0, 1)
				for k in 3:
					uv[n + k] = roots[t]
					uv2[n + k] = chance
				n += 3
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = at
		arrays[Mesh.ARRAY_NORMAL] = up
		arrays[Mesh.ARRAY_COLOR] = col
		arrays[Mesh.ARRAY_TEX_UV] = uv
		arrays[Mesh.ARRAY_TEX_UV2] = uv2
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		_levels.append(mesh)


func set_exaggeration() -> void:
	mat.set_shader_parameter("k", terrain.exaggeration / Terrain.M_PER_UNIT)
	mat.set_shader_parameter("tall", terrain.object_scale())
	_laid = Vector4.INF


## Called when the view changes: where it looks, where the eye is, how wide it is, whether
## crops are wanted, and how wet the day is.
func follow(at: Vector2, eye: Vector3, view_size: float, wanted: bool, wet: float) -> void:
	visible = wanted and view_size <= SHOWN_BELOW
	if not visible:
		return
	var reach := clampf(view_size * REACH, LEAST, MOST)
	mat.set_shader_parameter("centre", at)
	mat.set_shader_parameter("reach", reach)
	mat.set_shader_parameter("stand", 1.0 - smoothstep(FADES_FROM, SHOWN_BELOW, view_size))
	mat.set_shader_parameter("wet", wet)
	var now := Vector4(at.x, at.y, eye.x, eye.z)
	if absf(now.x - _laid.x) + absf(now.y - _laid.y) + absf(now.z - _laid.z) + absf(now.w - _laid.w) < 0.4:
		return
	_laid = now
	_lay(at, eye, reach)


func _lay(at: Vector2, eye: Vector3, reach: float) -> void:
	var used := 0
	var lo := ((at - Vector2.ONE * reach) / TILE).floor()
	var hi := ((at + Vector2.ONE * reach) / TILE).floor()
	for i in range(maxi(0, int(lo.x)), mini(int(terrain.size.x / TILE) - 1, int(hi.x)) + 1):
		for j in range(maxi(0, int(lo.y)), mini(int(terrain.size.y / TILE) - 1, int(hi.y)) + 1):
			var mid := Vector2(i + 0.5, j + 0.5) * TILE
			if mid.distance_to(at) > reach + TILE * 0.7:
				continue
			if used == _tiles.size():
				var fresh := MeshInstance3D.new()
				fresh.material_override = mat
				fresh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				add_child(fresh)
				_tiles.append(fresh)
			var tile: MeshInstance3D = _tiles[used]
			used += 1
			var y := terrain.y_at(mid.x, mid.y)
			var far := eye.distance_to(Vector3(mid.x, y, mid.y)) - TILE * 0.5
			tile.mesh = _levels[0 if far < NEAR[0] else (1 if far < NEAR[1] else 2)]
			# turned a quarter, a half or not, so that neighbours do not repeat one another
			tile.transform = Transform3D(Basis(Vector3.UP, PI * 0.5 * posmod(i * 7 + j * 13 + i * j, 4)), Vector3(mid.x, 0.0, mid.y))
			tile.custom_aabb = AABB(Vector3(-TILE * 0.5, y - 1.5, -TILE * 0.5), Vector3(TILE, 3.0, TILE))
			tile.visible = true
	for n in range(used, _tiles.size()):
		_tiles[n].visible = false
