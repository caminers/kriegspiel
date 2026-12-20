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

## Regulation distances in a Prussian brigade deployed to fight, in metres from the skirmish
## chain back (Exerzir-Reglement: 150 paces chain to supports, 100 to the company columns, 150 to
## the main line of half-battalions, 400 in war to the second line). The pace is 0.753 m.
const SUPPORTS_BEHIND := 113.0
const COLUMNS_BEHIND := 188.0
const MAIN_LINE_BEHIND := 301.0
const SECOND_LINE_BEHIND := 602.0
## Infantry shakes out to fight when a formed enemy is this near (map units of 100 m) or it is
## fired on. A guess from one worked example (Boguslawski: the enemy "deploys at from 1,000 to
## 1,200 paces"); see research/how-troops-stood-1866.md.
const DEPLOY_WITHIN := 9.0
const RECHECK_AFTER := 1.0          # look again at what the unit is doing every 100 m it moves

static var combat = null            # the umpire (combat.gd), for villages, woods, works and the enemy
static var counters: Array = []     # every counter on the field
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
var _posture := ""
var _checked_at := Vector2.INF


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
	figures.custom_aabb = AABB(Vector3(-1.5, -1.0, -6.0), Vector3(3.0, 30.0, 12.0))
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
		# limbered up and driving: on the march, or drawing off under rifle fire
		return "limbered" if (unit.limbered or (unit.has_order and not unit.blocked and not unit.firing)) else "gun"
	return "horseman" if unit.kind in ["cavalry", "hq"] else "soldier"


# --------------------------------------------------------------- per frame ----

## Puts the body of figures where the unit stands. Cheap: called every time the unit moves.
func place() -> void:
	if unit.center.distance_to(_checked_at) > RECHECK_AFTER:
		_checked_at = unit.center
		if _doing() != _posture:
			_lay_out()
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
	var model := _mesh(_figure_kind())
	if figures.multimesh.mesh != model:
		figures.multimesh.mesh = model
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
func _lay_out() -> void:
	var mm := figures.multimesh
	var per: float = MEN_PER_FIGURE.get(unit.kind, 15.0)
	var want := 0
	var full := 0
	if unit.kind == "artillery":
		want = clampi(unit.guns, 1, 96)
		full = want
	else:
		want = clampi(int(ceil(unit.men / per)), 1, MAX_FIGURES)
		full = clampi(int(ceil(maxi(unit.men_start, unit.men) / per)), want, MAX_FIGURES)
	if unit.kind == "hq":
		want = mini(want, 6)
		full = want
	var shape := snappedf(log(maxf(unit.frontage, 0.05) / maxf(unit.depth, 0.05)), 0.25)
	var order := 2 if (unit.morale_state >= 2 or unit.broken) else (1 if unit.disordered else 0)
	_posture = _doing()
	_checked_at = unit.center
	var key := "%d|%.2f|%d|%s" % [full, shape, order, _posture]
	if key != _layout_key:
		_layout_key = key
		var spots := _spots(full, order)
		mm.instance_count = spots.size()
		var cloth: Color = unit.fill
		for i in spots.size():
			mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(spots[i].x, 0.0, -spots[i].y)))
			var v := 0.9 + 0.2 * _rand(i, 1)
			mm.set_instance_color(i, Color.WHITE)
			mm.set_instance_custom_data(i, Color(cloth.r * v, cloth.g * v, cloth.b * v, 1.0))
	# the figures are dealt out to the bodies in turn, so losses thin every body alike
	mm.visible_instance_count = mini(want, mm.instance_count)


func _rand(i: int, salt: int) -> float:
	return fposmod(sin(float(i) * 12.9898 + float(unit.uid) * 78.233 + float(salt) * 37.719) * 43758.5453, 1.0)


## What a body of foot is doing, which decides how it stands: "works" lining a parapet,
## "village" holding one, "wood" halted in one near the enemy, "fight" shaken out in the open,
## "column" closed up on the march or waiting in reserve.
func _doing() -> String:
	if unit.kind != "infantry":
		return ""
	var moving: bool = unit.has_order and not unit.blocked
	var near: bool = unit.firing or unit.under_fire or unit.in_melee or unit.blocked
	if combat != null:
		if not near:
			var e = combat.nearest_enemy(unit, counters, false)
			near = e != null and combat.gap(unit, e) <= DEPLOY_WITHIN
		if not moving:
			if combat.cover_for(unit)["works"]:
				return "works"
			if combat.village_at(unit.center) >= 0:
				return "village"
			if near and combat._in_wood(unit.center):
				return "wood"
	return "fight" if near else "column"


## The bodies a unit stands in, each {"at": centre, "size": width and depth, "share": of the
## unit's men, "open": true for a skirmish chain}, in metres in the unit's frame (x to its
## right, y to its front). Sources and what is assumed: research/how-troops-stood-1866.md.
func _bodies() -> Array:
	var f_m: float = unit.frontage * 100.0
	var d_m: float = maxf(unit.depth, 0.05) * 100.0
	var out: Array = []
	if unit.kind == "artillery":
		# guns in line at their intervals, a wider gap between batteries
		if f_m < d_m * 0.8:                         # on the road: gun behind gun
			return [{"at": Vector2.ZERO, "size": Vector2(4.0, d_m * 0.9), "share": 1.0, "ranks": 999}]
		var per_battery := 8 if unit.info["side"] == "austria" else 6
		var batteries := maxi(1, int(ceil(unit.guns / float(per_battery))))
		var slot := f_m / batteries
		for b in batteries:
			out.append({"at": Vector2((b + 0.5) * slot - f_m * 0.5, 0.0), "size": Vector2(slot * 0.86, 1.0), "share": 1.0, "ranks": 1})
		return out
	if unit.kind == "hq":
		return [{"at": Vector2.ZERO, "size": Vector2(minf(f_m, 40.0), 10.0), "share": 1.0, "ranks": 1}]
	if unit.kind == "cavalry":
		# squadrons side by side, each in two ranks, with intervals; on the march, one behind another
		var squadrons := maxi(1, int(unit.info.get("squadrons", 4)))
		if f_m < d_m * 0.8:
			for q in squadrons:
				out.append({"at": Vector2(0.0, d_m * 0.5 - (q + 0.5) * d_m / squadrons), "size": Vector2(minf(f_m, 12.0), d_m / squadrons * 0.8), "share": 1.0, "ranks": 0})
			return out
		var room := f_m / squadrons
		for q in squadrons:
			out.append({"at": Vector2((q + 0.5) * room - f_m * 0.5, 0.0), "size": Vector2(room * 0.85, 8.0), "share": 1.0, "ranks": 2})
		return out
	# ---- infantry ----
	var layout: Array = unit.info.get("battalion_layout", [])
	var foot: Array = unit.info.get("battalion_footprint_m", [0, 0])
	var places: Array = []                          # [centre, width, depth, role]
	var born_f: float = float(unit.info.get("frontage_m", 0.0))
	var born_d: float = float(unit.info.get("depth_m", 0.0))
	if layout.size() > 1 and born_f > 0.0 and born_d > 0.0 and float(foot[0]) > 0.0:
		var rows: Array = []
		for at in layout:
			if not rows.has(float(at[1])):
				rows.append(float(at[1]))
		rows.sort()
		rows.reverse()                              # front row first
		var count_front := 0
		for at in layout:
			if float(at[1]) == rows[0]:
				count_front += 1
		var has_screen: bool = rows.size() >= 2 and count_front == 1 and layout.size() > 2
		if f_m < d_m * 0.8:
			# column of route: the battalions one behind another on the road
			for i in layout.size():
				places.append([Vector2(0.0, d_m * 0.5 - (i + 0.5) * d_m / layout.size()), minf(f_m, 14.0), d_m / layout.size() * 0.8, "route"])
		else:
			for at in layout:
				var row := rows.find(float(at[1]))
				var role := "first"
				if has_screen:
					role = "screen" if row == 0 else ("first" if row == 1 else "second")
				elif row >= 1:
					role = "second"
				# the brigade may have been stretched or squeezed since it was drawn up
				places.append([Vector2(float(at[0]) * f_m / born_f, float(at[1]) * d_m / born_d),
					float(foot[0]) * f_m / born_f, float(foot[1]) * d_m / born_d, role])
	elif f_m < d_m * 0.8:
		places.append([Vector2.ZERO, minf(f_m, 14.0), d_m * 0.9, "route"])
	else:
		places.append([Vector2.ZERO, f_m, d_m, "first"])
	var austrian: bool = unit.info["side"] == "austria"
	var doing := _posture
	var front1 := -INF                              # where the first line's front edge runs
	for pl in places:
		if pl[3] == "first":
			front1 = maxf(front1, pl[0].y + pl[2] * 0.5)
	if doing == "village" and combat != null:
		# The garrison lines the edge that faces the enemy and keeps supports among the houses
		# (Problus: 8 companies of 13 on the edge). Men the village cannot hold wait behind it.
		var vi: int = combat.village_at(unit.center)
		var v: Dictionary = combat.villages[vi]
		var rel: Vector2 = (Vector2(v["at"]) - unit.center) * 100.0
		var mid := Vector2(rel.dot(unit.right()), rel.dot(unit.forward()))
		var r: float = float(v["r"]) * 100.0
		var held: float = clampf(combat.village_holds(vi) / maxf(1.0, float(unit.men)), 0.1, 1.0)
		out.append({"arc": mid, "r": r * 0.95, "share": held * 8.0 / 13.0, "open": true})
		for k in 3:
			out.append({"at": mid + Vector2((k - 1) * r * 0.5, -r * 0.2), "size": Vector2(20.0, 12.0), "share": held * 5.0 / 39.0, "ranks": 3})
		if held < 0.95:
			var waiting := maxi(1, int(round(places.size() * (1.0 - held))))
			for k in waiting:
				out.append({"at": mid + Vector2((k - (waiting - 1) * 0.5) * 80.0, -r - 60.0), "size": Vector2(50.0, 32.0), "share": (1.0 - held) / waiting, "ranks": 5})
		return out
	for pl in places:
		var c: Vector2 = pl[0]
		var w: float = pl[1]
		var d: float = pl[2]
		var each := 1.0 / places.size()
		var role: String = pl[3]
		var front: float = c.y + d * 0.5
		if role == "route":
			out.append({"at": c, "size": Vector2(w, d), "share": each, "ranks": 0})
		elif doing == "column" or (role != "first" and doing in ["works", "wood"]):
			# closed up, out of the fire: Austrian battalion mass, Prussian column on the centre
			out.append({"at": c, "size": Vector2(50.0, 36.0) if austrian else Vector2(52.0, 30.0), "share": each, "ranks": 6 if austrian else 5})
		elif doing == "works":
			# the parapet manned two deep along the whole front
			out.append({"at": Vector2(c.x, front - 3.0), "size": Vector2(w * 0.95, 5.0), "share": each, "ranks": 2})
		elif doing == "wood":
			# just over half the men on the edge, the rest in supports behind (research/wood-edges-1866.md)
			out.append({"at": Vector2(c.x, front - 4.0), "size": Vector2(w * 0.95, 8.0), "share": each * 0.55, "open": true})
			for side in [-1.0, 1.0]:
				out.append({"at": Vector2(c.x + side * w * 0.25, front - 70.0), "size": Vector2(27.0, 13.0), "share": each * 0.225, "ranks": 3})
		elif austrian:
			match role:
				"first":
					# line of division masses at deploying intervals: three masses of two companies
					for k in 3:
						out.append({"at": c + Vector2((k - 1) * (w - 26.0) * 0.5, 0.0), "size": Vector2(26.0, 20.0), "share": each / 3.0, "ranks": 4})
				"second":
					out.append({"at": c, "size": Vector2(50.0, 36.0), "share": each, "ranks": 6})
				_:
					# the Jäger battalion: a chain across the brigade's front, its supports in small masses behind
					out.append({"at": c + Vector2(0.0, d * 0.5 + 30.0), "size": Vector2(f_m * 0.8, 6.0), "share": each / 3.0, "open": true})
					for k in 3:
						out.append({"at": c + Vector2((k - 1) * f_m * 0.25, -10.0), "size": Vector2(22.0, 12.0), "share": each * 2.0 / 9.0, "ranks": 3})
		elif role == "first":
			# Prussian (and, as an assumption, Saxon) battalion shaken out to fight, at the
			# regulation's distances from the chain back: the flank companies' skirmish sections
			# in a chain with their supports, the two company columns, and the two centre
			# companies as a half-battalion in the main line
			for side in [-1.0, 1.0]:
				out.append({"at": Vector2(c.x + side * w * 0.25, front - 3.0), "size": Vector2(w * 0.46, 6.0), "share": each / 18.0, "open": true})
				out.append({"at": Vector2(c.x + side * w * 0.25, front - SUPPORTS_BEHIND), "size": Vector2(12.0, 5.0), "share": each / 36.0, "ranks": 2})
				out.append({"at": Vector2(c.x + side * (w * 0.5 - 16.0), front - COLUMNS_BEHIND), "size": Vector2(27.0, 13.0), "share": each / 6.0, "ranks": 3})
			out.append({"at": Vector2(c.x, front - MAIN_LINE_BEHIND), "size": Vector2(54.0, 26.0), "share": each / 2.0, "ranks": 5})
		else:
			# second line: column on the centre, the regulation's distance behind the first
			var y: float = c.y if front1 == -INF or role == "screen" else front1 - SECOND_LINE_BEHIND
			out.append({"at": Vector2(c.x, y), "size": Vector2(52.0, 30.0), "share": each, "ranks": 5})
	return out


func _spots(count: int, order: int) -> PackedVector2Array:
	var bodies := _bodies()
	var f_m: float = unit.frontage * 100.0
	var d_m: float = maxf(unit.depth, 0.12) * 100.0
	# deal the figures out by share, largest remainders first
	var total := 0.0
	for b in bodies:
		total += float(b["share"])
	var given := 0
	for b in bodies:
		b["n"] = int(floor(count * float(b["share"]) / total))
		given += int(b["n"])
	var j := 0
	while given < count:
		bodies[j % bodies.size()]["n"] += 1
		given += 1
		j += 1
	var lists: Array = []
	var index := 0
	for b in bodies:
		var n: int = b["n"]
		var size: Vector2 = b.get("size", Vector2.ZERO)
		var at: Vector2 = b.get("at", Vector2.ZERO)
		var list := PackedVector2Array()
		var ranks: int = b.get("ranks", 1)
		if b.get("open", false) or n <= 1:
			ranks = 1
		elif ranks == 0:                            # a column of route: four or so abreast
			ranks = maxi(1, int(ceil(n / 3.0)))
		ranks = clampi(ranks, 1, maxi(1, n))
		var files := int(ceil(float(n) / ranks))
		for i in n:
			var rank := i / files
			var file := i % files
			var in_rank := mini(files, n - rank * files)
			var u := (float(file) + 0.5) / in_rank - 0.5
			var v := 0.5 - (float(rank) + 0.5) / ranks
			var p := at + Vector2(u * size.x, v * size.y)
			if b.has("arc"):                        # round the edge of a village, the middle to the front
				var turn_to := u * deg_to_rad(240.0)
				p = Vector2(b["arc"]) + Vector2(sin(turn_to), cos(turn_to)) * float(b["r"])
			var loose := 0.0                        # metres out of place
			if b.get("open", false):
				loose = 4.0
			if order == 1:
				loose += 6.0                        # disordered: the ranks ragged
			if order == 2:                          # broken: no formation left, a crowd over its ground
				p = Vector2((_rand(index, 2) - 0.5) * f_m * 0.9, (_rand(index, 3) - 0.5) * maxf(d_m, 60.0))
			else:
				p += Vector2(_rand(index, 2) - 0.5, _rand(index, 3) - 0.5) * loose
			list.append(Vector2(p.x / f_m, p.y / d_m))
			index += 1
		lists.append(list)
	# dealt in turn, one from each body, front ranks first
	var out := PackedVector2Array()
	var more := true
	var turn := 0
	while more:
		more = false
		for list in lists:
			if turn < list.size():
				out.append(list[turn])
				more = true
		turn += 1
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
			"limbered":
				_limbered(st)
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


static func _horse(st: SurfaceTool, at: Vector3, ridden: bool) -> void:
	var hide := Color(0.36, 0.25, 0.17)
	_box(st, at + Vector3(0, 1.25, 0), Vector3(0.55, 0.6, 1.7), hide)
	_box(st, at + Vector3(0, 0.48, -0.65), Vector3(0.4, 0.96, 0.22), hide.darkened(0.2))
	_box(st, at + Vector3(0, 0.48, 0.68), Vector3(0.4, 0.96, 0.24), hide.darkened(0.2))
	_box(st, at + Vector3(0, 1.75, -0.95), Vector3(0.3, 0.8, 0.36), hide, false, 0.45)
	_box(st, at + Vector3(0, 2.1, -1.38), Vector3(0.24, 0.26, 0.5), hide.darkened(0.1))
	if ridden:
		_box(st, at + Vector3(0, 1.95, 0.05), Vector3(0.44, 0.75, 0.3), Color.WHITE, true)
		_box(st, at + Vector3(0, 2.44, 0.05), Vector3(0.22, 0.22, 0.22), Color(0.84, 0.66, 0.54))
		_box(st, at + Vector3(0, 2.62, 0.05), Vector3(0.26, 0.16, 0.26), Color(0.12, 0.12, 0.13))


## A gun on the move: three pairs of horses with a driver on each near horse, the limber, and
## the gun hooked on behind with its muzzle to the rear.
static func _limbered(st: SurfaceTool) -> void:
	var wood := Color(0.34, 0.36, 0.30)
	for pair in 3:
		_horse(st, Vector3(-0.45, 0, -7.6 + pair * 2.4), true)
		_horse(st, Vector3(0.45, 0, -7.6 + pair * 2.4), false)
	_box(st, Vector3(0, 0.95, -0.9), Vector3(1.1, 0.5, 0.8), wood)                                    # limber chest
	_box(st, Vector3(0, 0.75, -0.9), Vector3(1.5, 0.12, 0.12), wood)
	_box(st, Vector3(0, 0.8, -2.2), Vector3(0.1, 0.1, 2.0), wood)                                     # pole
	for z in [-0.9, 1.9]:
		for side in [-1.0, 1.0]:
			_box(st, Vector3(0.78 * side, 0.7, z), Vector3(0.1, 1.4, 1.0), wood)
			_box(st, Vector3(0.78 * side, 0.7, z), Vector3(0.1, 1.0, 1.4), wood)
	_box(st, Vector3(0, 0.75, 1.9), Vector3(1.5, 0.12, 0.12), wood)
	_box(st, Vector3(0, 0.85, 0.6), Vector3(0.24, 0.2, 2.2), wood)                                    # trail, up on the limber hook
	_box(st, Vector3(0, 1.0, 2.5), Vector3(0.22, 0.22, 1.9), Color(0.42, 0.36, 0.22))                 # barrel, muzzle to the rear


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
