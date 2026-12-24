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
const FigureModels := preload("res://scripts/figure_models.gd")
const STEP_MS := 420                # the time of one pace: the figures change step together
const MEN_PER_FIGURE := {"infantry": 15.0, "cavalry": 8.0, "hq": 25.0}
const MAX_FIGURES := 420
const FIGURE_SIZE := 4.0            # times life size
const SEEN_WITHIN := 90.0           # figures further than 9 km from the camera are not drawn
const SMOKE_COLOUR := Color(0.93, 0.93, 0.90)
const DUST_COLOUR := Color(0.74, 0.66, 0.50)
const DUST_BELOW := 0.35          # no dust once the ground is this wet (a guess)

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
## How a garrison is posted. At Problus 8 companies of 13 held the edge, 1 stood in support and 4
## in reserve behind the two ends (Saxon staff history p. 230). Along the edge the garrison counts
## two men to a pace, which is also the rules' figure (research/how-troops-stood-1866.md).
const ON_THE_EDGE := 8.0 / 13.0
const IN_SUPPORT := 1.0 / 13.0
const IN_RESERVE := 4.0 / 13.0
const COMPANY := {"austria": 165.0}  # men in a company at a post; 250 for the others
const EDGE_ARC := 240.0             # the most of a village's outline that is lined: front and flanks (a guess)
const POST_CLEAR := 0.10            # posts stand 10 m clear of the houses (the manuals ask 40 yards, against shell splinters)
const HEDGE := Color(0.30, 0.34, 0.19)
const RECHECK_AFTER := 1.0          # look again at what the unit is doing every 100 m it moves

static var combat = null            # the umpire (combat.gd), for villages, woods, works and the enemy
static var counters: Array = []     # every counter on the field
static var plans: Array = []        # where the houses stand (scenery.village_plans), in combat.villages' order
static var _meshes := {}
static var _materials := {}
static var _puff: Texture2D
static var _smoke_mat: StandardMaterial3D
## The air the smoke drifts on, in world units a second, and how heavily it hangs (0 a dry
## day, 1 the thick wet air of the morning of 3 July). Set by main from the weather. The
## direction of the wind is a guess: the accounts read say the smoke hung, not where it went.
static var wind := Vector3(0.016, 0.0, 0.006)
static var hang := 0.0
static var _flash_mat: StandardMaterial3D

var unit = null                     # the counter this stands for
var terrain: Terrain
var figures: MultiMeshInstance3D
var flag: MeshInstance3D
var smoke: GPUParticles3D
var bank: GPUParticles3D          # the smoke that has left the muzzles and lies along the front
var flash: GPUParticles3D
var dust: GPUParticles3D          # raised by feet, hooves and wheels on dry ground
var _layout_key := ""
var _posture := ""
var _checked_at := Vector2.INF
var _village := -1                # the village it holds, while its posture is "village"
var _boxes: Array = []            # the ground its bodies take up there, for its neighbours to keep off
var _colour_at := Vector2.INF     # where its colour stands then
var _smoke_at := Vector2.INF      # and the middle of the edge it fires from
var _smoke_wide := 0.0
var cover: MultiMeshInstance3D    # the hedges and banks the posts line


func setup(p_unit, p_terrain: Terrain) -> void:
	unit = p_unit
	terrain = p_terrain
	figures = MultiMeshInstance3D.new()
	figures.visibility_range_end = SEEN_WITHIN
	figures.multimesh = MultiMesh.new()
	figures.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	figures.multimesh.use_colors = true
	figures.multimesh.use_custom_data = true
	_wear()
	figures.custom_aabb = AABB(Vector3(-1.5, -1.0, -6.0), Vector3(3.0, 30.0, 12.0))
	add_child(figures)
	flag = MeshInstance3D.new()
	flag.mesh = FigureModels.model("flag", unit.info["side"], "stand")["mesh"]
	var cloth: Color = unit.fill
	cloth.a = 1.0
	flag.material_override = _material(cloth)
	flag.visibility_range_end = SEEN_WITHIN
	flag.custom_aabb = AABB(Vector3(-1, -1, -1), Vector3(2, 30, 2))
	add_child(flag)


## The pose the unit's figures are in now: levelled rifles when firing, the two steps of the
## march or the walk in turn while it moves, otherwise standing.
func _pose() -> String:
	var moving: bool = unit.has_order and not unit.blocked
	if unit.kind == "infantry":
		if unit.firing:
			return "fire"
		if moving:
			return "march_a" if (Time.get_ticks_msec() / STEP_MS) % 2 == 0 else "march_b"
	elif unit.kind in ["cavalry", "hq"] and moving:
		return "walk_a" if (Time.get_ticks_msec() / STEP_MS) % 2 == 0 else "walk_b"
	return "stand"


## Gives the unit's figures the model for what they are and what they are doing.
func _wear() -> void:
	var m: Dictionary = FigureModels.model(_figure_kind(), unit.info["side"], _pose())
	if figures.multimesh.mesh != m["mesh"]:
		figures.multimesh.mesh = m["mesh"]
		figures.material_override = _material(Color(0, 0, 0, 0), m["tex"])


func _figure_kind() -> String:
	if unit.kind == "artillery":
		# limbered up and driving: on the march, or drawing off under rifle fire
		return "limbered" if (unit.limbered or (unit.has_order and not unit.blocked and not unit.firing)) else "gun"
	return "horseman" if unit.kind in ["cavalry", "hq"] else "soldier"


# --------------------------------------------------------------- per frame ----

## Puts the body of figures where the unit stands. Cheap: called every time the unit moves.
func place() -> void:
	_wear()
	if unit.center.distance_to(_checked_at) > RECHECK_AFTER:
		_checked_at = unit.center
		if _doing() != _posture:
			_lay_out()
	var yaw := -deg_to_rad(unit.bearing)
	var deep: float = maxf(unit.depth, 0.12)
	figures.transform = Transform3D(Basis(Vector3.UP, yaw).scaled_local(Vector3(unit.frontage, 1.0, deep)),
		Vector3(unit.center.x, 0.0, unit.center.y))
	var holds := _posture == "village" and _colour_at != Vector2.INF
	var head: Vector2 = _colour_at if holds else unit.from_uv(0.0, deep * 0.5 + 0.06)
	flag.transform = Transform3D(Basis(Vector3.UP, yaw), Vector3(head.x, 0.0, head.y))
	_raise_dust(yaw, deep)
	for p in [smoke, bank, flash]:
		if p != null:
			var front: Vector2 = _smoke_at if holds else unit.from_uv(0.0, deep * 0.5 + 0.08)
			p.transform = Transform3D(Basis(Vector3.UP, yaw), terrain.point(front.x, front.y, 0.04 * terrain.object_scale()))


## Called when the unit's state changes: strength, shape, firing.
func refresh() -> void:
	_wear()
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
		var wide: float = _smoke_wide if _posture == "village" and _smoke_wide > 0.0 else unit.frontage
		box.emission_box_extents = Vector3(wide * 0.5, 0.02, 0.04)
		smoke.amount_ratio = clampf(wide / 8.0, 0.15, 1.0) * (1.0 if firing_guns else 0.7)
		box.gravity = wind + Vector3(0.0, lerpf(0.012, 0.003, hang), 0.0)
		bank.emitting = smoke.emitting
		bank.amount_ratio = smoke.amount_ratio * lerpf(0.55, 1.0, hang)
		var lying: ParticleProcessMaterial = bank.process_material
		lying.emission_box_extents = Vector3(wide * 0.5, 0.02, 0.15)
		lying.gravity = wind * 0.7 + Vector3(0.0, lerpf(0.004, 0.0006, hang), 0.0)
		flash.emitting = firing_guns
		(flash.process_material as ParticleProcessMaterial).emission_box_extents = Vector3(unit.frontage * 0.5, 0.01, 0.01)


func set_exaggeration() -> void:
	for key in _materials:
		var m: ShaderMaterial = _materials[key]
		m.set_shader_parameter("k", terrain.exaggeration / Terrain.M_PER_UNIT)
		m.set_shader_parameter("tall", terrain.object_scale())
	if cover != null:
		_layout_key = ""                            # the hedges follow the ground
		_lay_out()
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
	var left := _village                            # the village it held until now
	_posture = _doing()
	_checked_at = unit.center
	_village = combat.village_at(unit.center) if _posture == "village" else -1
	var key := "%d|%.2f|%d|%s" % [full, shape, order, _posture]
	if _village >= 0:
		key += "|%s|%s|%.1f|%.2f|%.2f" % [_stretch(), unit.center, unit.bearing, unit.frontage, unit.depth]
	if key != _layout_key:
		_layout_key = key
		if cover != null:
			cover.multimesh.instance_count = 0
		var spots := _spots(full, order)
		var reach := 1.5
		var stretch := Basis.from_scale(Vector3(1.0 / maxf(unit.frontage, 0.01), 1.0, 1.0 / maxf(unit.depth, 0.12)))
		mm.instance_count = spots.size()
		var cloth: Color = unit.fill
		for i in spots.size():
			# a figure turned from the unit's own front (z) is turned before the node stretches it
			var turned := Basis.IDENTITY if spots[i].z == 0.0 else stretch * Basis(Vector3.UP, -spots[i].z)
			mm.set_instance_transform(i, Transform3D(turned, Vector3(spots[i].x, 0.0, -spots[i].y)))
			reach = maxf(reach, maxf(absf(spots[i].x), absf(spots[i].y) * 0.25) + 0.1)
			var v := 0.9 + 0.2 * _rand(i, 1)
			mm.set_instance_color(i, Color.WHITE)
			mm.set_instance_custom_data(i, Color(cloth.r * v, cloth.g * v, cloth.b * v, 1.0))
		figures.custom_aabb = AABB(Vector3(-reach, -1.0, -reach * 4.0), Vector3(reach * 2.0, 30.0, reach * 8.0))
		# the others in a village move along its edge when one comes or goes
		for vi in ([left, _village] if left != _village else [_village]):
			if vi >= 0:
				for c in _garrison(vi):
					if c != unit and c.troops._posture == "village":
						c.troops._lay_out()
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


## Whether the unit stands as a village's garrison, posted by the houses and not in its footprint.
func holds_village() -> bool:
	return _doing() == "village" and unit.morale_state < 2 and not unit.broken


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
		return _posts(places.size())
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


## The formed foot of the unit's side that holds a village with it, itself included.
func _garrison(vi: int) -> Array:
	var mine: String = combat.camp(unit.info["side"])
	return counters.filter(func(c) -> bool: return is_instance_valid(c) and c.active and c.troops != null and c.kind == "infantry" \
		and combat.camp(c.info["side"]) == mine and combat.village_at(c.center) == vi and c.troops._doing() == "village")


## The part of the village's edge that falls to this unit: [middle of the garrison's front as a
## compass bearing, from, to, share of the men the village can hold], from and to in degrees
## either side of that middle. The garrison lines as much of the edge as it has men for, and
## its units stand along it in the order they stand on the ground, left to right.
func _stretch() -> Array:
	var all := _garrison(_village)
	if not all.has(unit):
		all.append(unit)
	var men := 0.0
	var facing := Vector2.ZERO
	for c in all:
		men += maxf(1.0, c.men_start)
		facing += c.forward() * maxf(1.0, c.men_start)
	if facing.length() < 0.01:
		facing = unit.forward()
	var side := facing.normalized().orthogonal() * -1.0
	if side.dot(Vector2(-facing.y, facing.x)) < 0.0:
		side = -side
	all.sort_custom(func(a, b) -> bool:
		var d: float = a.center.dot(side) - b.center.dot(side)
		return d < 0.0 if absf(d) > 0.01 else a.uid < b.uid)
	var holds: float = combat.village_holds(_village)
	var arc := clampf(360.0 * men / holds, 40.0, EDGE_ARC)
	var before := 0.0
	for c in all:
		if c == unit:
			break
		before += maxf(1.0, c.men_start)
	var from := arc * (before / men - 0.5)
	return [snappedf(rad_to_deg(atan2(facing.x, -facing.y)), 0.1), snappedf(from, 0.1),
		snappedf(from + arc * maxf(1.0, unit.men_start) / men, 0.1), snappedf(minf(1.0, holds / men), 0.01)]


static func _box(at: Vector2, facing: float, size: Vector2) -> PackedVector2Array:
	var on := Vector2(sin(facing), -cos(facing)) * size.y * 0.005          # metres to map units, halved
	var by := Vector2(cos(facing), sin(facing)) * size.x * 0.005
	return PackedVector2Array([at - by + on, at + by + on, at + by - on, at - by - on])


static func _is_clear(box: PackedVector2Array, taken: Array) -> bool:
	return taken.all(func(q: PackedVector2Array) -> bool: return Geometry2D.intersect_polygons(q, box).is_empty())


## The clear ground nearest a point for a body of this size, among the houses and other bodies.
static func _room_near(at: Vector2, facing: float, size: Vector2, taken: Array) -> Vector2:
	for ring in 14:
		for i in maxi(1, ring * 6):
			var p := at + Vector2.from_angle(TAU * i / maxi(1, ring * 6)) * ring * 0.10
			if _is_clear(_box(p, facing, size), taken):
				return p
	return at


## How a unit holds a village. Its companies are posted along the outer houses, each lining a
## hedge or bank of its own and facing out, with the way between them covered from both sides;
## a support stands in the middle and the reserve closed up behind the two ends of the line.
## Battalions the village has no room for wait in column behind it.
func _posts(battalions: int) -> Array:
	var out: Array = []
	var part := _stretch()
	var held: float = part[3]
	var v: Dictionary = combat.villages[_village]
	var plan: Dictionary = plans[_village] if _village < plans.size() else {}
	var mid: Vector2 = plan.get("mid", v["at"])
	var edge: PackedFloat32Array = plan.get("edge", PackedFloat32Array())
	var taken: Array = plan.get("plots", []).duplicate()
	var houses := taken.size()
	for c in counters:
		if is_instance_valid(c) and c != unit and c.active and c.troops != null and c.troops._village == _village:
			taken.append_array(c.troops._boxes)
	var others := taken.size() - houses
	var middle := deg_to_rad(part[0])
	var from := deg_to_rad(part[1])
	var to := deg_to_rad(part[2])
	var reach := func(a: float) -> float:
		return float(v["r"]) if edge.is_empty() else edge[posmod(int(round(a / TAU * edge.size())), edge.size())]
	var men: float = maxf(1.0, maxf(unit.men_start, unit.men))
	var company: float = COMPANY.get(unit.info["side"], 250.0)
	var posts := maxi(2, int(round(men * held * ON_THE_EDGE / company)))
	# even steps along the outline itself, not in angle, so a long side gets more posts
	var walk := PackedVector2Array()                # [angle, distance gone]
	var gone := 0.0
	var last := Vector2.INF
	for i in 61:
		var a := middle + lerpf(from, to, i / 60.0)
		var p: Vector2 = Vector2(sin(a), -cos(a)) * reach.call(a)
		if last != Vector2.INF:
			gone += p.distance_to(last)
		last = p
		walk.append(Vector2(a, gone))
	var figures_here: float = men * held * ON_THE_EDGE / posts / MEN_PER_FIGURE["infantry"]
	var size := Vector2(minf(gone * 100.0 / posts * 0.8, ceilf(figures_here / 2.0) * 4.6), 8.0)
	var banks: Array = []
	for i in posts:
		var want := gone * (i + 0.5) / posts
		var a := middle
		for k in walk.size() - 1:
			if walk[k + 1].y >= want:
				a = lerpf(walk[k].x, walk[k + 1].x, clampf((want - walk[k].y) / maxf(0.001, walk[k + 1].y - walk[k].y), 0.0, 1.0))
				break
		var out_to := Vector2(sin(a), -cos(a))
		# as near the houses as there is room: from inside the outline outward
		var at := Vector2.ZERO
		var d: float = maxf(0.6, reach.call(a) - 0.6)
		while true:
			at = mid + out_to * d
			if _is_clear(_box(at, a, size + Vector2(6.0, 6.0)), taken) and d >= _last_house(mid, a, size.x, plan.get("plots", [])) + POST_CLEAR:
				break
			d += 0.05
			if d > 5.0:
				break
		taken.append(_box(at, a, size + Vector2(4.0, 10.0)))
		out.append({"world": at, "facing": a, "size": size, "share": held * ON_THE_EDGE / posts, "ranks": 2})
		banks.append([at + out_to * 0.075, a, size.x * 0.01 + 0.05])
	_line_hedges(banks)
	var front := Vector2(sin(middle), -cos(middle))
	var heart := middle + (from + to) * 0.5
	var heart_to := Vector2(sin(heart), -cos(heart))
	var column := Vector2(26.0, 16.0)
	_colour_at = _room_near(mid + heart_to * reach.call(heart) * 0.35, heart, column, taken)
	taken.append(_box(_colour_at, heart, column + Vector2(4.0, 4.0)))
	out.append({"world": _colour_at, "facing": heart, "size": Vector2(18.0, 8.0), "share": held * IN_SUPPORT, "ranks": 2})
	for a in [middle + lerpf(from, to, 0.12), middle + lerpf(from, to, 0.88)]:
		var at := _room_near(mid + Vector2(sin(a), -cos(a)) * reach.call(a) * 0.6 - front * 0.4, a, column, taken)
		taken.append(_box(at, a, column + Vector2(4.0, 4.0)))
		out.append({"world": at, "facing": a, "size": column, "share": held * IN_RESERVE * 0.5, "ranks": 4})
	_smoke_at = mid + heart_to * (reach.call(heart) + 0.2)
	_smoke_wide = minf(gone, 5.0)
	if held < 0.95:
		var waiting := maxi(1, int(round(battalions * (1.0 - held))))
		var mass := Vector2(50.0, 32.0)
		var back: float = reach.call(middle + PI) + 0.7
		var across := front.orthogonal()
		for k in waiting:
			var at := _room_near(mid - front * back + across * (k - (waiting - 1) * 0.5) * 0.9, middle, mass, taken)
			taken.append(_box(at, middle, mass + Vector2(10.0, 10.0)))
			out.append({"world": at, "facing": middle, "size": mass, "share": (1.0 - held) / waiting, "ranks": 5})
	_boxes = taken.slice(houses + others)
	# from the map into the unit's own frame
	for b in out:
		var uv: Vector2 = unit.to_uv(b["world"]) * 100.0
		b["at"] = uv
		b["turn"] = wrapf(b["facing"] - deg_to_rad(unit.bearing), -PI, PI)
	return out


## How far out the last house stands on the strip a post would cover, looking out along `a`.
static func _last_house(mid: Vector2, a: float, wide: float, plots: Array) -> float:
	var on := Vector2(sin(a), -cos(a))
	var by := Vector2(cos(a), sin(a))
	var far := 0.0
	for plot: PackedVector2Array in plots:
		for corner in plot:
			var d := corner - mid
			if absf(d.dot(by)) < wide * 0.005 and d.dot(on) < 3.6:
				far = maxf(far, d.dot(on))
	return far


## The hedge or bank in front of each post: [middle, facing, length]. A stand-in: what stood at
## the edge of each village is not known.
func _line_hedges(banks: Array) -> void:
	if cover == null:
		cover = MultiMeshInstance3D.new()
		cover.multimesh = MultiMesh.new()
		cover.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		cover.multimesh.mesh = _hedge_mesh()
		cover.visibility_range_end = SEEN_WITHIN
		add_child(cover)
	var pieces: Array = []
	for b in banks:                                 # in short lengths, so that they follow the ground
		var n := maxi(1, int(round(float(b[2]) / 0.08)))
		for i in n:
			var along := Vector2(cos(b[1]), sin(b[1])) * float(b[2]) * ((i + 0.5) / n - 0.5)
			pieces.append([b[0] + along, b[1], float(b[2]) / n * 1.08])
	cover.multimesh.instance_count = pieces.size()
	for i in pieces.size():
		var at: Vector2 = pieces[i][0]
		cover.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, -float(pieces[i][1]))
			* Basis.from_scale(Vector3(pieces[i][2], terrain.object_scale() * (0.9 + 0.25 * _rand(i, 5)), 1.0)), terrain.point(at.x, at.y)))


## A length of thick low hedge on a bank, one unit long.
static func _hedge_mesh() -> Mesh:
	if not _meshes.has("hedge"):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_smooth_group(-1)
		# the outline of a cut through it: [out from the middle, height, shade]
		var cut := [[0.034, -0.02, 0.6], [0.022, 0.018, 0.85], [0.008, 0.028, 1.1], [-0.010, 0.026, 1.05], [-0.020, 0.012, 0.8], [-0.026, -0.02, 0.6]]
		for i in cut.size() - 1:
			var a: Array = cut[i]
			var b: Array = cut[i + 1]
			var quad := [Vector3(-0.5, a[1], -a[0]), Vector3(0.5, a[1], -a[0]), Vector3(0.5, b[1], -b[0]), Vector3(-0.5, b[1], -b[0])]
			for j in [0, 2, 1, 0, 3, 2]:
				st.set_color(HEDGE * float(a[2] if j < 2 else b[2]))
				st.add_vertex(quad[j])
		for end in [-0.5, 0.5]:                     # its two ends
			for i in range(1, cut.size() - 1):
				for c in [cut[0], cut[i], cut[i + 1]]:
					st.set_color(HEDGE * float(c[2]) * 0.8)
					st.add_vertex(Vector3(end, c[1], -c[0]))
		st.generate_normals()
		var mesh := st.commit()
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.roughness = 1.0
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mesh.surface_set_material(0, mat)
		_meshes["hedge"] = mesh
	return _meshes["hedge"]


## Where each figure stands in the unit's frame (x, y) and how far it is turned from the unit's
## front, clockwise (z).
func _spots(count: int, order: int) -> PackedVector3Array:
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
		var list := PackedVector3Array()
		var turn_by: float = b.get("turn", 0.0)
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
			var p := at + Vector2(u * size.x, v * size.y).rotated(-turn_by)
			var loose := 0.0                        # metres out of place
			if b.get("open", false):
				loose = 4.0
			if order == 1:
				loose += 6.0                        # disordered: the ranks ragged
			if order == 2:                          # broken: no formation left, a crowd over its ground
				p = Vector2((_rand(index, 2) - 0.5) * f_m * 0.9, (_rand(index, 3) - 0.5) * maxf(d_m, 60.0))
			else:
				p += Vector2(_rand(index, 2) - 0.5, _rand(index, 3) - 0.5) * loose
			list.append(Vector3(p.x / f_m, p.y / d_m, turn_by))
			index += 1
		lists.append(list)
	# dealt in turn, one from each body, front ranks first
	var out := PackedVector3Array()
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


# -------------------------------------------------------------------- dust ----

## Troops on the move over dry ground trail dust, horse and guns more than foot. On 3 July the
## ground was wet until evening, so this shows late in the day or with the weather turned off.
func _raise_dust(yaw: float, deep: float) -> void:
	var moving: bool = unit.has_order and not unit.blocked and unit.men + unit.guns > 0 and hang < DUST_BELOW
	if dust == null:
		if not moving:
			return
		if _puff == null:
			_make_puff()
		dust = _particles(_smoke_mat, 40, 9.0)
		var dm: ParticleProcessMaterial = dust.process_material
		dm.direction = Vector3.UP
		dm.spread = 50.0
		dm.initial_velocity_min = 0.004
		dm.initial_velocity_max = 0.015
		dm.scale_min = 0.25
		dm.scale_max = 0.6
		var grow := Curve.new()
		grow.add_point(Vector2(0.0, 0.3))
		grow.add_point(Vector2(1.0, 1.0))
		var grow_tex := CurveTexture.new()
		grow_tex.curve = grow
		dm.scale_curve = grow_tex
		var fade := Gradient.new()
		fade.set_color(0, Color(DUST_COLOUR, 0.0))
		fade.add_point(0.15, Color(DUST_COLOUR, 0.22))
		fade.set_color(fade.get_point_count() - 1, Color(DUST_COLOUR, 0.0))
		var fade_tex := GradientTexture1D.new()
		fade_tex.gradient = fade
		dm.color_ramp = fade_tex
	dust.emitting = moving
	if not moving:
		return
	var dm2: ParticleProcessMaterial = dust.process_material
	dm2.emission_box_extents = Vector3(unit.frontage * 0.45, 0.01, deep * 0.45)
	dm2.gravity = wind * 0.6 + Vector3(0.0, 0.003, 0.0)
	dust.amount_ratio = clampf(unit.frontage * deep / 4.0, 0.2, 1.0) * (1.0 if unit.kind != "infantry" else 0.6)
	dust.transform = Transform3D(Basis(Vector3.UP, yaw), terrain.point(unit.center.x, unit.center.y, 0.02 * terrain.object_scale()))


# ------------------------------------------------------------------- smoke ----

func _make_puff() -> void:
	if true:
		# A puff with body: a soft ball broken up by cloud noise, lighter above than below, so
		# many of them together billow where plain discs only blur.
		var noise := FastNoiseLite.new()
		noise.seed = 1866
		noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		noise.fractal_octaves = 4
		noise.frequency = 0.035
		var n := 96
		var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
		for y in n:
			for x in n:
				var d := Vector2(x + 0.5 - n * 0.5, y + 0.5 - n * 0.5).length() / (n * 0.5)
				var cloud := 0.5 + 0.5 * noise.get_noise_2d(x, y)
				var a := clampf((1.0 - d - cloud * 0.45) * 2.6, 0.0, 1.0)
				var light := clampf(0.80 + 0.20 * (1.0 - float(y) / n) + (cloud - 0.5) * 0.25, 0.0, 1.0)
				img.set_pixel(x, y, Color(light, light, light, a * a * (3.0 - 2.0 * a)))
		var tex := ImageTexture.create_from_image(img)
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


func _make_smoke() -> void:
	if _puff == null:
		_make_puff()
	smoke = _particles(_smoke_mat, 120, 16.0)
	var pm: ParticleProcessMaterial = smoke.process_material
	pm.direction = Vector3(0.0, 0.25, -1.0)          # thrown forward from the muzzles, then it hangs and drifts
	pm.spread = 20.0
	pm.initial_velocity_min = 0.03
	pm.initial_velocity_max = 0.12
	pm.gravity = Vector3(0.012, 0.012, 0.004)        # a light air carrying it off and up
	pm.damping_min = 0.02
	pm.damping_max = 0.05
	pm.scale_min = 0.22
	pm.scale_max = 0.5
	var grow := Curve.new()
	grow.add_point(Vector2(0.0, 0.35))
	grow.add_point(Vector2(1.0, 1.0))
	var grow_tex := CurveTexture.new()
	grow_tex.curve = grow
	pm.scale_curve = grow_tex
	var fade := Gradient.new()
	fade.set_color(0, Color(SMOKE_COLOUR, 0.0))
	fade.add_point(0.06, Color(SMOKE_COLOUR, 0.55))
	fade.add_point(0.5, Color(SMOKE_COLOUR, 0.30))
	fade.set_color(fade.get_point_count() - 1, Color(SMOKE_COLOUR, 0.0))
	var fade_tex := GradientTexture1D.new()
	fade_tex.gradient = fade
	pm.color_ramp = fade_tex
	# What the volleys leave behind: broad, thin, slow puffs that lie along the front for most of
	# a minute and drift off on the air. In wet air they stay low (Hozier: the smoke of the guns
	# "hanging heavily in the misty air").
	bank = _particles(_smoke_mat, 46, 48.0)
	var bm: ParticleProcessMaterial = bank.process_material
	bm.direction = Vector3(0.0, 0.3, -1.0)
	bm.spread = 40.0
	bm.initial_velocity_min = 0.005
	bm.initial_velocity_max = 0.02
	bm.scale_min = 0.9
	bm.scale_max = 1.7
	bm.scale_curve = grow_tex
	var lie := Gradient.new()
	lie.set_color(0, Color(SMOKE_COLOUR, 0.0))
	lie.add_point(0.15, Color(SMOKE_COLOUR, 0.20))
	lie.add_point(0.6, Color(SMOKE_COLOUR, 0.14))
	lie.set_color(lie.get_point_count() - 1, Color(SMOKE_COLOUR, 0.0))
	var lie_tex := GradientTexture1D.new()
	lie_tex.gradient = lie
	bm.color_ramp = lie_tex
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

func _material(coat: Color, art: Texture2D = null) -> ShaderMaterial:
	var key := coat.to_html() + ("" if art == null else str(art.get_rid().get_id()))
	if not _materials.has(key):
		var m := ShaderMaterial.new()
		m.shader = SHADER
		for p in ["height_tex", "map_size", "cell", "base_m"]:
			m.set_shader_parameter(p, terrain.material.get_shader_parameter(p))
		m.set_shader_parameter("k", terrain.exaggeration / Terrain.M_PER_UNIT)
		m.set_shader_parameter("tall", terrain.object_scale())
		m.set_shader_parameter("size", FIGURE_SIZE)
		m.set_shader_parameter("coat", coat)
		if art != null:
			m.set_shader_parameter("art_tex", art)
			m.set_shader_parameter("has_art", true)
		_materials[key] = m
	return _materials[key]
