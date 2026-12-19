extends MeshInstance3D
## An elastic NATO-style counter draped on the terrain.
## Its rectangle is the unit's real footprint: frontage (across the facing)
## by depth (along the facing). In elastic mode the footprint area is kept
## constant, so stretching the frontage thins the depth and vice versa.
## Frontage and depth are the TRUE footprint and are what combat uses. A line
## only a few metres deep would be invisible, so the counter is drawn (and
## clicked) at least DRAW_MIN_DEPTH deep: a display floor, not a real size.

const Terrain := preload("res://scripts/terrain.gd")
const Troops := preload("res://scripts/troops.gd")

const LIFT := 0.15
const LINE_W := 0.16
const MIN_FRONTAGE := 0.4
const MIN_DEPTH := 0.2
const DRAW_MIN_DEPTH := 0.25     # 25 m display floor (Chris, 12 Dec 2026)
const MARKER_MIN := 0.45         # combat markers stay readable on small counters
const MARKER_MAX := 1.3
const SMOKE := Color(0.84, 0.84, 0.82, 0.85)
const FLASH := Color(1.0, 0.72, 0.1, 0.95)
const MELEE := Color(0.75, 0.05, 0.05)
const INK := Color(0.08, 0.08, 0.1)
const HANDLE := Color(1.0, 0.85, 0.1)
## Sustained rates on open ground, km/h, from the unit stats workbook (Movement sheet):
## infantry road march, cavalry walk, foot artillery walk.
const SPEED_KMH := {"infantry": 4.0, "cavalry": 6.0, "artillery": 4.8, "hq": 8.0}
## Formed cavalry at the trot: 600 paces in a two-minute move, the gallop 800 (Reisswitz 1824,
## the scale of marches; the pace taken at 0.73 m).
const TROT_KMH := 13.0
const GALLOP_OVER_TROT := 800.0 / 600.0
const TURN_DEG_PER_MIN := 30.0

var terrain: Terrain
var info := {}
var kind := "infantry"
var fill := Color.WHITE
var center := Vector2.ZERO      # world x, z
var bearing := 0.0              # compass degrees, 0 = north
var frontage := 10.0            # world units (x100 m)
var depth := 5.0
var area := 50.0
var selected := false
var in_group := false            # part of the selected formation
var active := true               # false while broken down into sub-units
var path: Array = []             # chain of command above this unit, army first
var formation_key := ""
var parent_counter = null         # the brigade this battalion belongs to, if any
var sub_counters: Array = []
var handle_size := 0.6
var label: Label3D
var has_order := false
# --- fighting state, set up and changed by combat.gd ---
var uid := 0
var rating := {}                 # fire, ranges, melee, morale from the unit stats workbook
var men := 0
var men_start := 0
var guns := 0
var gun_damage := 0.0
var morale_state := 0            # 0 steady, 1 shaken, 2 retreating, 3 routed
var disordered := false
var stance := "advance"          # "advance" halts and fires on meeting the enemy, "attack" assaults
var blocked := false             # halted by an enemy in contact
var fire_run := 0                # pulses it has been in the same standing fire fight
var withdrawing := false         # its order is to get away: in contact it tests to break off
var via = null                   # a point to pass on the way to order_target (breaking off round an enemy)
var speed_mult := 1.0
var quiet := 0                   # pulses since last under fire
var smoke := false               # it fired in the last pulse: its own powder smoke hangs in front of it
var lost_pulse := 0
var routs := 0
var intermixed := false          # its disorder comes from a fight it won or drew, not from being thrown back
var missing := 0
var trot := false                # cavalry drawing off out of fire rides at the trot until it halts
var gave_up := false             # a part of it has laid down its arms since it last broke
var overrun := 0                 # pulses enemy infantry has spent taking prisoners from this unit
var strays := 0                  # stragglers from the present rout, some of whom come back
var prisoners := 0
var firing := false
var fire_at := Vector2.ZERO
var dirty := false
var gun_rating := {}             # fire and ranges of the unit's own guns
var leader := {}                 # the brigade commander: name, traits and any ratings of his own
var lance := 0.0                 # share of the regiments that carry lances
var under_fire := false          # it lost 1% or more to fire in the last pulse
var fatigue := 0.0               # 0 fresh to 100; Tired at 40, Exhausted at 75
var blown := 0                   # pulses until the horses have their wind back after a charge
var rounds := 0.0                # cartridges a man in the pouches
var rounds_full := 0.0
var reserve_rounds := 0.0        # cartridges a man still in the battalion carts
var shells := 0.0                # rounds a gun in the limbers
var shells_full := 0.0
var reserve_shells := 0.0        # rounds a gun still in the wagons
var in_melee := false
var close_mind := {}             # what its commander last decided about storming the enemy in front
var guns_taken := 0
var guns_left := 0               # guns standing in the position with their teams shot down by rifle fire
var limbered := false            # a battery that has limbered up under rifle fire and is driving off
var broken := false              # a brigade that failed its break test
var break_tested := false
var pursued := 0                 # pulses cavalry has spent riding this unit down since it broke
var charge_note := false
var unseen := false              # an enemy the player's side cannot see now (main.gd hides it in the reported view)
const STATE_INK := [Color(0.08, 0.08, 0.1), Color(0.95, 0.55, 0.1), Color(0.85, 0.1, 0.1), Color(0.85, 0.1, 0.1)]
var deploy_ratio := 0.0          # if set, re-form to this frontage:depth ratio on arrival
var order_target := Vector2.ZERO
var _built_at := Vector2.INF
var _built_bearing := 0.0

## True while units are shown as figures (the 3D view): the counter is then only an outline on
## the ground under them, hidden by hills like everything else.
static var as_figures := false
var troops: Troops

var _v := PackedVector3Array()
var _c := PackedColorArray()


func setup(p_terrain: Terrain, unit: Dictionary, sides: Dictionary) -> void:
	terrain = p_terrain
	info = unit
	kind = unit["kind"]
	fill = Color.html(str(sides[unit["side"]]["colour"]))
	path = unit["path"]
	formation_key = "%s|%s|%s" % [unit["side"], path[0], path[1]]
	if unit.has("at"):
		center = Vector2(float(unit["at"][0]) * 10.0, terrain.size.y - float(unit["at"][1]) * 10.0)
	bearing = float(unit["bearing"])
	frontage = float(unit["frontage_m"]) / Terrain.M_PER_UNIT
	depth = float(unit["depth_m"]) / Terrain.M_PER_UNIT
	area = frontage * depth
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.no_depth_test = true
	mat.render_priority = 1
	material_override = mat
	label = Label3D.new()
	label.text = ("%s  %s" % [unit["echelon"], unit["name"]]).strip_edges()
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font = preload("res://scripts/look.gd").font(600)
	label.no_depth_test = true
	label.render_priority = 3
	label.outline_render_priority = 2
	label.font_size = 28
	label.outline_size = 8
	label.modulate = Color.WHITE
	label.outline_modulate = Color(0, 0, 0, 0.9)
	label.add_to_group("map_labels")
	add_child(label)
	if terrain.material != null:
		troops = Troops.new()
		add_child(troops)
		troops.setup(self, terrain)
	rebuild()


func forward() -> Vector2:
	var a := deg_to_rad(bearing)
	return Vector2(sin(a), -cos(a))


func right() -> Vector2:
	var a := deg_to_rad(bearing)
	return Vector2(cos(a), sin(a))


## World (x, z) to local (u along frontage, v along facing).
func to_uv(p: Vector2) -> Vector2:
	var d := p - center
	return Vector2(d.dot(right()), d.dot(forward()))


func from_uv(u: float, v: float) -> Vector2:
	return center + right() * u + forward() * v


func contains(p: Vector2) -> bool:
	var q := to_uv(p)
	return absf(q.x) <= frontage * 0.5 and absf(q.y) <= draw_depth() * 0.5


## Depth as drawn on the map: the true depth, but never thinner than the display floor.
func draw_depth() -> float:
	return maxf(depth, DRAW_MIN_DEPTH)


func handles() -> Dictionary:
	return {
		"frontage": from_uv(frontage * 0.5, 0.0),
		"depth": from_uv(0.0, draw_depth() * 0.5),
		"rotate": from_uv(0.0, draw_depth() * 0.5 + handle_size * 5.0),
	}


func set_frontage(f: float, elastic: bool) -> void:
	frontage = maxf(f, MIN_FRONTAGE)
	if elastic:
		frontage = minf(frontage, area / MIN_DEPTH)
		depth = area / frontage
	else:
		area = frontage * depth
	rebuild()


func set_depth(d: float, elastic: bool) -> void:
	depth = maxf(d, MIN_DEPTH)
	if elastic:
		depth = minf(depth, area / MIN_FRONTAGE)
		frontage = area / depth
	else:
		area = frontage * depth
	rebuild()


## Formation presets keep the footprint area and change its shape.
func set_shape(frontage_to_depth: float) -> void:
	frontage = sqrt(area * frontage_to_depth)
	depth = area / frontage
	rebuild()


func order_march(target: Vector2) -> void:
	has_order = true
	via = null
	order_target = target
	rebuild()


func halt() -> void:
	has_order = false
	trot = false
	rebuild()


func distance_to_go() -> float:
	return center.distance_to(order_target) if has_order else 0.0


## Length of an infantryman's pace in cm on a slope, every 5 degrees from 0 to 30 (Rziha's
## measurements, in Balck, Tactics I; research/height-effects-1866.md). Going down shortens
## the pace more than going up.
const PACE_UP_CM := [77.0, 74.0, 72.0, 70.0, 67.0, 60.0, 50.0]
const PACE_DOWN_CM := [77.0, 70.0, 62.0, 56.0, 50.0, 45.0, 30.0]


## Share of the level march rate kept on a slope, from the rise in metres over the next
## 100 m (negative going down). Infantry keeps the share of its pace length; for cavalry and
## guns there is no measurement and the old rough guess stands.
func slope_factor(rise: float) -> float:
	if kind != "infantry":
		return clampf(1.0 - 4.0 * absf(rise) / Terrain.M_PER_UNIT, 0.4, 1.0)
	var table: Array = PACE_UP_CM if rise >= 0.0 else PACE_DOWN_CM
	var steps: float = minf(rad_to_deg(atan(absf(rise) / Terrain.M_PER_UNIT)) / 5.0, 6.0)
	var i: int = mini(int(steps), 5)
	return lerpf(table[i], table[i + 1], steps - float(i)) / 77.0


## World units per game second. Slower in a deployed line (a rough guess) and on slopes.
## Infantry in columns, a brigade in two lines of battalion columns included, marches at the
## full rate: 200 paces in two minutes in Reisswitz, and 3.4 to 4.4 km/h across country under
## fire on 3 July 1866 (research/march-rates-and-retreat-losses-1866.md).
func march_speed() -> float:
	var kmh: float = SPEED_KMH.get(kind, 4.0)
	var ratio := frontage / depth
	var formation := 1.0
	if ratio >= 4.0:
		formation = 0.5
	elif ratio >= 1.0 and kind != "infantry":
		formation = 0.75
	var ahead := center + forward()
	var rise := terrain.metres_at(ahead.x, ahead.y) - terrain.metres_at(center.x, center.y)
	var slope := slope_factor(rise)
	var weary := 1.0                # tired men march slower; men running for their lives do not
	if speed_mult <= 1.0:
		if fatigue >= 75.0:
			weary = 0.65
		elif fatigue >= 40.0:
			weary = 0.85
	# Cavalry in action does not walk: going in to attack, drawing off out of fire, ordered
	# back or beaten, it trots, and breaks into a gallop when it runs.
	if kind == "cavalry" and (trot or withdrawing or morale_state >= 2 or stance == "attack"):
		return TROT_KMH * 1000.0 / 3600.0 / Terrain.M_PER_UNIT * slope * minf(speed_mult, GALLOP_OVER_TROT) * weary
	return kmh * 1000.0 / 3600.0 / Terrain.M_PER_UNIT * formation * slope * speed_mult * weary


## Where the unit is heading this moment.
func march_aim() -> Vector2:
	return via if via != null else order_target


## Carry out the current order for dt game seconds: wheel to face the target, then march.
func advance(dt: float) -> void:
	if not has_order or blocked or dt <= 0.0:
		return
	if via != null and center.distance_to(via) < 0.3:
		via = null
	var to := march_aim() - center
	var dist := to.length()
	if dist < 0.05:
		has_order = false
		if deploy_ratio > 0.0:
			var ratio := deploy_ratio
			deploy_ratio = 0.0
			set_shape(ratio)
		else:
			rebuild()
		return
	var want := fposmod(rad_to_deg(atan2(to.x, -to.y)), 360.0)
	var diff := fposmod(want - bearing + 180.0, 360.0) - 180.0
	# Troops going back face about where they stand; they do not wheel the brigade round.
	# ("Their columns halted and faced about", "halted and fronted": Prussian staff history,
	# Schweinschädel and p. 263; research/losses-of-broken-troops-1866.md.)
	if absf(diff) > 90.0 and (withdrawing or morale_state >= 2):
		bearing = fposmod(bearing + 180.0, 360.0)
		diff = fposmod(want - bearing + 180.0, 360.0) - 180.0
	if absf(diff) > 1.0:
		var max_turn := TURN_DEG_PER_MIN * dt / 60.0
		bearing = fposmod(bearing + clampf(diff, -max_turn, max_turn), 360.0)
	else:
		bearing = want
		center += to / dist * minf(dist, march_speed() * dt)
	if center.distance_to(_built_at) > 0.1 or absf(bearing - _built_bearing) > 1.0:
		rebuild()
	elif troops != null and as_figures:
		troops.place()


func rebuild() -> void:
	_v = PackedVector3Array()
	_c = PackedColorArray()
	_built_at = center
	_built_bearing = bearing
	var hf := frontage * 0.5
	var hd := draw_depth() * 0.5
	if has_order:
		var t := to_uv(order_target)
		var route := fill.darkened(0.45)
		route.a = 0.9
		_line(0.0, 0.0, t.x, t.y, 0.02 if as_figures else 0.08, route)
		_disc(t.x, t.y, 0.1 if as_figures else 0.25, route)
	var mat: StandardMaterial3D = material_override
	mat.no_depth_test = not as_figures
	var body := fill
	body.a = 0.22 if as_figures else 0.88
	_patch(-hf, -hd, hf, hd, body, 0.0)
	# Lines thin out on small counters so the symbol stays readable.
	var lw := clampf(minf(frontage, draw_depth()) * 0.07, 0.025, LINE_W)
	if as_figures:
		lw = minf(lw, 0.015)                        # under figures only a fine outline is wanted
	if firing:
		var aim := to_uv(fire_at)
		_line(0.0, 0.0, aim.x, aim.y, 0.012 if as_figures else 0.05, Color(1.0, 0.25, 0.1, 0.3 if as_figures else 0.55))
	var ink: Color = HANDLE if (selected or in_group) else STATE_INK[morale_state]
	var w := lw * (1.6 if selected else 1.0)
	_line(-hf, -hd, hf, -hd, w, ink)
	_line(hf, -hd, hf, hd, w, ink)
	_line(hf, hd, -hf, hd, w * 2.2, ink)          # heavier front edge shows the facing
	_line(-hf, hd, -hf, -hd, w, ink)
	match kind if not as_figures else "":
		"infantry":
			_line(-hf, -hd, hf, hd, lw, INK)
			_line(-hf, hd, hf, -hd, lw, INK)
		"cavalry":
			_line(-hf, -hd, hf, hd, lw, INK)
		"artillery":
			_disc(0.0, 0.0, minf(hf, hd) * 0.45, INK)
	_combat_markers(hf, hd)
	if troops != null:
		troops.visible = as_figures
		if as_figures:
			troops.refresh()
	if men_start > 0 and kind != "hq":
		# Strength bar behind the rear edge: full width at full strength.
		var left := float(men) / float(men_start) * frontage
		_line(-hf, -hd - lw * 2.0, -hf + left, -hd - lw * 2.0, lw * 1.5, Color(0.1, 0.75, 0.2))
		if left < frontage:
			_line(-hf + left, -hd - lw * 2.0, hf, -hd - lw * 2.0, lw * 1.5, Color(0.75, 0.1, 0.1))
	match kind:
		"hq":
			_line(-hf, -hd, -hf, -hd * 4.0, lw, INK)          # headquarters staff
	if selected:
		var hs := handle_size
		_patch(hf - hs, -hs, hf + hs, hs, HANDLE, 0.02)
		_patch(-hs, hd - hs, hs, hd + hs, HANDLE, 0.02)
		_line(0.0, hd, 0.0, hd + hs * 5.0, lw, HANDLE)
		_disc(0.0, hd + hs * 5.0, hs * 1.2, HANDLE)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _v
	arrays[Mesh.ARRAY_COLOR] = _c
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh = m
	var top := terrain.point(center.x, center.y, 0.0)
	label.position = top + Vector3(0.0, maxf(frontage, draw_depth()) * 0.35 + 0.6, 0.0)


## Placeholder signs that the unit is fighting, until there are proper graphics:
## powder smoke along the front of troops firing small arms, a muzzle flash and a
## bigger cloud in front of guns, crossed bayonets over a unit in a mêlée.
func _combat_markers(hf: float, hd: float) -> void:
	var size := clampf(frontage * 0.12, MARKER_MIN, MARKER_MAX)
	if firing and not as_figures:                   # as figures, the smoke is real smoke (troops.gd)
		if kind == "infantry" and men > 0:
			var puffs := clampi(int(round(frontage / (size * 1.6))), 2, 14)
			for i in puffs:
				# Uneven spacing and size so the smoke does not look ruled.
				var wob := sin(float(uid * 7 + i * 13)) * 0.5 + 0.5
				var u := lerpf(-hf, hf, (float(i) + 0.5) / puffs)
				_disc(u, hd + size * (0.45 + 0.35 * wob), size * (0.38 + 0.22 * wob), SMOKE)
		if guns > 0:
			var blasts := 1 if kind != "artillery" else clampi(int(round(frontage / (size * 3.0))), 1, 5)
			for i in blasts:
				var u := 0.0 if blasts == 1 else lerpf(-hf, hf, (float(i) + 0.5) / blasts)
				var v := hd + size * 0.2
				_flash(u, v, size)
				_disc(u - size * 0.35, v + size * 1.9, size * 0.6, SMOKE)
				_disc(u + size * 0.3, v + size * 2.2, size * 0.75, SMOKE)
	if in_melee:
		var s := clampf(maxf(frontage, draw_depth()) * 0.22, MARKER_MIN * 2.0, MARKER_MAX * 1.6)
		_disc(0.0, 0.0, s * 1.05, Color(1.0, 1.0, 1.0, 0.92), 0.09)
		_line(-s * 0.7, -s * 0.7, s * 0.7, s * 0.7, s * 0.14, MELEE, 0.1)
		_line(-s * 0.7, s * 0.7, s * 0.7, -s * 0.7, s * 0.14, MELEE, 0.1)
		# Hilts: a short cross-piece near the lower end of each blade.
		_line(-s * 0.62, -s * 0.28, -s * 0.28, -s * 0.62, s * 0.11, MELEE, 0.1)
		_line(s * 0.62, -s * 0.28, s * 0.28, -s * 0.62, s * 0.11, MELEE, 0.1)


## Muzzle flash: a yellow wedge thrown forward from the gun line with a hot core.
func _flash(u: float, v: float, size: float) -> void:
	_tri(_at(u - size * 0.45, v, 0.08), _at(u + size * 0.45, v, 0.08), _at(u, v + size * 1.8, 0.08), FLASH)
	_tri(_at(u - size * 0.9, v + size * 0.5, 0.08), _at(u, v + size * 0.15, 0.08), _at(u, v + size * 0.75, 0.08), FLASH)
	_tri(_at(u + size * 0.9, v + size * 0.5, 0.08), _at(u, v + size * 0.15, 0.08), _at(u, v + size * 0.75, 0.08), FLASH)
	_disc(u, v + size * 0.35, size * 0.3, Color(1.0, 0.97, 0.8), 0.09)


func _at(u: float, v: float, lift: float) -> Vector3:
	var p := from_uv(u, v)
	return terrain.point(p.x, p.y, (0.04 if as_figures else LIFT) + lift * (0.3 if as_figures else 1.0))


func _tri(a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
	_v.append(a)
	_v.append(b)
	_v.append(c)
	_c.append(col)
	_c.append(col)
	_c.append(col)


func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color) -> void:
	_tri(a, b, c, col)
	_tri(a, c, d, col)


## Filled rectangle in local coordinates, subdivided so it follows the ground.
func _patch(u0: float, v0: float, u1: float, v1: float, col: Color, lift: float) -> void:
	var nu := clampi(int(ceil((u1 - u0) / 1.0)), 1, 40)
	var nv := clampi(int(ceil((v1 - v0) / 1.0)), 1, 40)
	for i in nu:
		for j in nv:
			var ua: float = lerpf(u0, u1, float(i) / nu)
			var ub: float = lerpf(u0, u1, float(i + 1) / nu)
			var va: float = lerpf(v0, v1, float(j) / nv)
			var vb: float = lerpf(v0, v1, float(j + 1) / nv)
			_quad(_at(ua, va, lift), _at(ub, va, lift), _at(ub, vb, lift), _at(ua, vb, lift), col)


## Constant-width line in local coordinates, following the ground.
func _line(u0: float, v0: float, u1: float, v1: float, width: float, col: Color, lift: float = 0.04) -> void:
	var a := Vector2(u0, v0)
	var b := Vector2(u1, v1)
	var length := a.distance_to(b)
	if length < 0.001:
		return
	var dir := (b - a) / length
	a -= dir * width * 0.5
	b += dir * width * 0.5
	var side := Vector2(-dir.y, dir.x) * width * 0.5
	var n := clampi(int(ceil(length / 1.0)), 1, 160)
	for i in n:
		var p: Vector2 = a.lerp(b, float(i) / n)
		var q: Vector2 = a.lerp(b, float(i + 1) / n)
		_quad(
			_at(p.x - side.x, p.y - side.y, lift), _at(p.x + side.x, p.y + side.y, lift),
			_at(q.x + side.x, q.y + side.y, lift), _at(q.x - side.x, q.y - side.y, lift), col)


func _disc(u: float, v: float, radius: float, col: Color, lift: float = 0.05) -> void:
	var mid := _at(u, v, lift)
	var steps := 20
	for i in steps:
		var a0 := TAU * i / steps
		var a1 := TAU * (i + 1) / steps
		_tri(mid, _at(u + cos(a0) * radius, v + sin(a0) * radius, lift),
			_at(u + cos(a1) * radius, v + sin(a1) * radius, lift), col)
